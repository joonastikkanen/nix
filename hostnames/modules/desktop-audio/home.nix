{ lib, pkgs, ... }:
let
  profiles = [ "Genelec – Reference" "Genelec – Music" "Genelec – Gaming" "Arctis Pro Wireless" ];
  bands = builtins.listToAttrs (lib.imap0 (i: frequency:
    lib.nameValuePair "band${toString i}" {
      inherit frequency;
      type = "Bell";
      gain = 0;
      q = 1;
    }) [ 125 500 1000 4000 8000 ]);
  preset = name: let
    eq = name == "Genelec – Music" || name == "Arctis Pro Wireless";
  in {
    output = {
      blocklist = [];
      plugins_order = lib.optional eq "equalizer#0";
    } // lib.optionalAttrs eq {
      "equalizer#0" = {
        bypass = false;
        input-gain = 0;
        output-gain = 0;
        mode = "IIR";
        split-channels = false;
        balance = 0;
        pitch-left = 0;
        pitch-right = 0;
        num-bands = builtins.length (builtins.attrNames bands);
        left = bands;
        right = bands;
      };
    };
  };
  tools = [ pkgs.pulseaudio pkgs.jq pkgs.coreutils ];
  setup = pkgs.writeShellApplication {
    name = "arctis-setup";
    runtimeInputs = tools;
    text = ''
      pactl set-card-profile alsa_card.usb-SteelSeries_Arctis_Pro_Wireless-00 \
        output:mono-chat+output:stereo-game+input:mono-chat
      for _ in {1..30}; do
        if mic=$(pactl -f json list sources | jq -er '
          [.[] | select(.properties["api.alsa.card.name"] == "Arctis Pro Wireless"
            and .properties["device.profile.name"] == "mono-chat"
            and (.name | startswith("alsa_input."))) | .name]
          | select(length == 1) | first'); then
          pactl set-default-sink alsa_output.usb-SteelSeries_Arctis_Pro_Wireless-00.stereo-game
          pactl set-default-source "$mic"
          exit 0
        fi
        sleep 0.1
      done
      echo "SteelSeries Microphone puuttuu. Tarkista wpctl status." >&2
      exit 1
    '';
  };
  vinyl = pkgs.writeShellApplication {
    name = "vinyl";
    runtimeInputs = tools ++ [ pkgs.pipewire pkgs.systemd pkgs.util-linux ];
    text = builtins.readFile ./vinyl.sh;
  };
  keys = "org/gnome/settings-daemon/plugins/media-keys";
  shortcuts = (lib.imap1 (i: name: {
    inherit name;
    binding = "<Super><Alt>${toString i}";
    command = "${pkgs.easyeffects}/bin/easyeffects -l '${name}'";
  }) profiles) ++ [{
    name = "Vinyl";
    binding = "<Super><Alt>v";
    command = "${vinyl}/bin/vinyl toggle";
  }];
  paths = lib.imap1 (i: _: "${keys}/custom-keybindings/audio${toString i}") shortcuts;
in {
  home.packages = [ pkgs.pwvucontrol setup vinyl ];
  services.easyeffects.enable = true;
  # 8.2.4 handles preset commands via its secondary instance.
  systemd.user.services.easyeffects.Service.ExecStartPost =
    "${pkgs.writeShellScript "load-reference" ''
      ee=${pkgs.easyeffects}/bin/easyeffects
      for _ in {1..20}; do
        ${pkgs.coreutils}/bin/sleep 0.25
        "$ee" -l 'Genelec – Reference'
        [[ $("$ee" -a output) == 'Genelec – Reference' ]] && exit 0
      done
      echo "Reference preset unavailable" >&2
    ''}";
  xdg.dataFile = builtins.listToAttrs (map (name:
    lib.nameValuePair "easyeffects/output/${name}.json" {
      text = builtins.toJSON (preset name);
    }) profiles);
  dconf.settings = {
    "org/gnome/desktop/sound".allow-volume-above-100-percent = false;
    "${keys}".custom-keybindings = map (path: "/${path}/") paths;
  } // builtins.listToAttrs (lib.zipListsWith lib.nameValuePair paths shortcuts);

  systemd.user.services.vinyl = {
    Unit = {
      Description = "Vinyl Line In to SteelSeries Game";
      PartOf = [ "graphical-session.target" ];
    };
    Service.ExecStart = "${vinyl}/bin/vinyl run";
  };
}
