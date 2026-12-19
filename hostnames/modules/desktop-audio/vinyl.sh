# ALC892 shares the same stereo source across its analog ports.
source_name=alsa_input.pci-0000_00_1f.3.analog-stereo
game=alsa_output.usb-SteelSeries_Arctis_Pro_Wireless-00.stereo-game
unit=vinyl.service

fail() { echo "$*" >&2; exit 1; }

check_route() {
  pactl -f json list sources | jq -e --arg src "$source_name" '
    any(.[]; .name == $src and .channel_map == "front-left,front-right"
      and .active_port == "analog-input-linein"
      and any(.ports[]; .name == "analog-input-linein" and .availability == "available"))
  ' >/dev/null || fail "Kytke REC OUT ja valitse pavucontrolissa stereo Line In. Mikrofonia ei kuunnella."
  pactl -f json list sinks | jq -e --arg game "$game" 'any(.[]; .name == $game)' \
    >/dev/null || fail "SteelSeries Game puuttuu. Kytke USB uudelleen ja aja arctis-setup."
}

playback_id() {
  pw-dump | jq -er '
    [.[] | select(.type == "PipeWire:Interface:Node"
      and .info.props["node.name"] == "vinyl.playback") | .id]
    | select(length == 1) | first'
}

if [[ ${1:-} == run ]]; then
  exec 8>"$XDG_RUNTIME_DIR/vinyl.lock"
  flock -n 8 || fail "Vinyl on jo käynnissä."
  check_route
  props="node.dont-fallback=true node.dont-reconnect=true node.dont-move=true"
  pw-loopback -C "$source_name" -P "$game" -c 2 -l 50 \
    -i "$props node.name=vinyl.capture" \
    -o "$props node.name=vinyl.playback media.name=\"Vinyl Line In\" channelVolumes=[ 0.125 0.125 ]" &
  pid=$!
  trap 'kill "$pid" 2>/dev/null || true' EXIT
  # A port change on the same codec does not remove its PipeWire node.
  exec 7< <(LC_ALL=C pactl subscribe)
  check_route
  while kill -0 "$pid" 2>/dev/null; do
    if read -r -t 1 event <&7; then
      case "$event" in
        *" on source #"*|*" on sink #"*|*" on card #"*) check_route ;;
      esac
    elif (( $? <= 128 )); then
      fail "Äänipalvelin katkaisi yhteyden."
    fi
  done
  fail "Loopback päättyi. Tarkista USB ja käynnistä vinyl on uudelleen."
fi

exec 9>"$XDG_RUNTIME_DIR/vinyl-command.lock"
flock 9
action=${1:-status}
if [[ $action == toggle ]]; then
  if systemctl --user is-active --quiet "$unit"; then action=off; else action=on; fi
fi
case "$action" in
  on)
    check_route
    systemctl --user start "$unit"
    for _ in {1..20}; do
      if playback_id >/dev/null; then echo on; exit 0; fi
      sleep 0.1
    done
    systemctl --user stop "$unit"
    fail "Loopback ei käynnistynyt. Tarkista journalctl --user -u vinyl."
    ;;
  off) systemctl --user stop "$unit" ;;
  status|volume)
    if systemctl --user is-failed --quiet "$unit"; then
      fail "Vinyl keskeytyi. Tarkista LINE IN ja USB, aja vinyl on."
    fi
    if ! systemctl --user is-active --quiet "$unit"; then
      if [[ $action == status ]]; then echo off; exit 0; fi
      fail "Vinyl ei ole päällä."
    fi
    check_route
    id=$(playback_id) || fail "Vinyl-virta puuttuu. Aja vinyl off ja vinyl on."
    if [[ $action == volume ]]; then
      [[ ${2:-} =~ ^([0-9]|[1-9][0-9]|100)$ ]] || fail "vinyl volume 0–100"
      wpctl set-volume -l 1.0 "$id" "$2%"
    fi
    wpctl get-volume "$id"
    ;;
  *) fail "vinyl on|off|toggle|status|volume 0–100" ;;
esac
