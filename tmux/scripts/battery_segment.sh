#!/bin/sh
# Prints "BAT 87%  ", or nothing if there is no battery. Uses pmset on macOS
# and upower on Linux.
#
# A bolt after the percentage means plugged in:
#   green  charging
#   blue   full
#   amber  not charging, e.g. macOS is holding the charge
# On battery, the percentage turns amber at 20% and red at 10%.

fg="#adbac7" dim="#768390"
green="#57ab5a" blue="#539bf5" amber="#c69026" red="#f47067"

pct="" state=""
if command -v pmset >/dev/null 2>&1; then
  # " -InternalBattery-0 (id=1)	52%; discharging; 3:16 remaining present: true"
  line="$(pmset -g batt 2>/dev/null | grep -m1 InternalBattery)"
  pct="$(printf '%s\n' "$line" | sed -n 's/.*[^0-9]\([0-9]*\)%;.*/\1/p')"
  state="$(printf '%s\n' "$line" | sed -n 's/.*%; *\([^;]*\);.*/\1/p')"
  # "AC attached; not charging" is cut to "AC attached" at its semicolon
elif command -v upower >/dev/null 2>&1; then
  dev="$(upower -e 2>/dev/null | grep -m1 battery)"
  [ -z "$dev" ] && exit 0
  info="$(upower -i "$dev" 2>/dev/null)"
  pct="$(printf '%s\n' "$info" | awk '/percentage:/ { print int($2); exit }')"
  state="$(printf '%s\n' "$info" | awk '/state:/ { print $2; exit }')"
fi
[ -z "$pct" ] && exit 0

color="$fg" bolt=""
case "$state" in
  charging|"finishing charge") bolt="$green" ;;
  charged|fully-charged) bolt="$blue" ;;
  "AC attached"|pending-charge) bolt="$amber" ;;
  *)
    if [ "$pct" -le 10 ]; then color="$red"
    elif [ "$pct" -le 20 ]; then color="$amber"
    fi
    ;;
esac

printf '#[fg=%s]BAT #[fg=%s]%s%%' "$dim" "$color" "$pct"
# Nerd Font U+F0E7, written as bytes since editors may not show it
[ -n "$bolt" ] && printf ' #[fg=%s]\357\203\247' "$bolt"
printf '  '
