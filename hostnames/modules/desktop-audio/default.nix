{ pkgs, ... }:
let
  rule = match: description: priority: {
    matches = [ match ];
    actions.update-props = {
      "node.description" = description;
      "node.nick" = description;
      "priority.session" = priority;
    };
  };
  arctis = class: profile: {
    "api.alsa.card.name" = "Arctis Pro Wireless";
    "media.class" = class;
    "device.profile.name" = profile;
  };
in {
  imports = [ ../sound.nix ];
  environment.systemPackages = with pkgs; [ alsa-utils pulseaudio qpwgraph pavucontrol ];
  services.pipewire = {
    extraConfig.pipewire."50-audio-clock"."context.properties"."default.clock.rate" = 48000;
    wireplumber.extraConfig."60-desktop-audio"."monitor.alsa.rules" = [
      (rule (arctis "Audio/Sink" "stereo-game") "SteelSeries Game / Genelec" 1200)
      (rule (arctis "Audio/Sink" "mono-chat") "SteelSeries Chat" 700)
      (rule (arctis "Audio/Source" "mono-chat") "SteelSeries Microphone" 2500)
      # The codec shares one source between the mic and line ports.
      (rule { "node.name" = "alsa_input.pci-0000_00_1f.3.analog-stereo"; }
        "Vinyl Line In / ALC892 (shared)" 100)
    ];
  };
}
