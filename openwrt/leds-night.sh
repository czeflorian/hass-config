#!/bin/sh
# leds-night — switch device LEDs off at night and restore them in the morning.
#   leds-night off   save each LED's trigger/settings, then turn it off
#   leds-night on    restore exactly what "off" saved
#   leds-night auto  off between 22:00 and 07:00, otherwise on (used at boot)
# Which LEDs: $LEDS (space-separated names under /sys/class/leds), default all.
# Used on the router (cron 22:00/07:00 + rc.local) and the homeserver Pi.
STATE=/tmp/leds-night.state
LEDS="${LEDS:-$(ls /sys/class/leds)}"
mode="$1"

if [ "$mode" = auto ]; then
  h=$(date +%H)
  if [ "$h" -ge 22 ] || [ "$h" -lt 7 ]; then mode=off; else mode=on; fi
fi

case "$mode" in
  off)
    [ -f "$STATE" ] && exit 0                      # already off
    : > "$STATE.tmp"
    for l in $LEDS; do
      d="/sys/class/leds/$l"
      [ -w "$d/brightness" ] || continue
      t=$(sed -n 's/.*\[\(.*\)\].*/\1/p' "$d/trigger")
      b=$(cat "$d/brightness")
      extra=""
      if [ "$t" = netdev ]; then                     # netdev settings are lost on trigger change
        for a in device_name link rx tx interval; do
          [ -r "$d/$a" ] && extra="$extra $a=$(cat "$d/$a")"
        done
      fi
      echo "$l|$t|$b|$extra" >> "$STATE.tmp"
      echo none > "$d/trigger"
      echo 0 > "$d/brightness"
    done
    mv "$STATE.tmp" "$STATE"
    ;;
  on)
    [ -f "$STATE" ] || exit 0                      # nothing to restore
    while IFS='|' read -r l t b extra; do
      d="/sys/class/leds/$l"
      echo "$t" > "$d/trigger" 2>/dev/null
      for kv in $extra; do echo "${kv#*=}" > "$d/${kv%%=*}" 2>/dev/null; done
      [ "$t" = none ] && echo "$b" > "$d/brightness"
    done < "$STATE"
    rm -f "$STATE"
    ;;
  *) echo "usage: $0 off|on|auto" >&2; exit 1 ;;
esac
