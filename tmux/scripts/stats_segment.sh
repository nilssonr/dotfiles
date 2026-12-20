#!/bin/sh
# Prints SSD read/write, network down/up, CPU and RAM (macOS only):
#   SSD R  88K W 300M  NET ↓  13M ↑ 173K  CPU  7%  RAM 31%
# SSD and NET only show up while busy. They come first so that nothing to the
# right of them moves. CPU turns amber at 70% and red at 90%; RAM follows the
# memory pressure level macOS reports.
# Rates are bytes per second, averaged over the 2 seconds this takes to run.
# tmux runs it in the background and shows the previous output meanwhile.

[ "$(uname)" = Darwin ] || exit 0

INTERVAL=2
BUSY=1048576 # bytes per second, in either direction

# First active interface with an IPv4 address. VPN tunnels usually have none
# that ipconfig knows of, so this mostly stays on the Wi-Fi or Ethernet underneath.
iface=""
for i in $(scutil --nwi | sed -n 's/^Network interfaces: //p'); do
  ipconfig getifaddr "$i" >/dev/null 2>&1 && iface="$i" && break
done

# Physical disk behind the system volume, e.g. disk0. Other drives and mounted
# disk images are left out.
disk="$(diskutil info / | sed -n 's/.*APFS Physical Store: *\(disk[0-9]*\).*/\1/p')"

# Prints "bytes_in bytes_out bytes_read bytes_written" since boot
counters() {
  {
    [ -n "$iface" ] && netstat -ibn -I "$iface"
    ioreg -l -rc IOBlockStorageDriver -d 2 -w 0
  } | awk -v disk="$disk" '
    # Counted from the right: tunnels have no Address column
    /<Link#/ { rx = $(NF - 4); tx = $(NF - 1) }
    match($0, /"Bytes \(Read\)"=[0-9]+/) { dr = substr($0, RSTART + 15, RLENGTH - 15) }
    match($0, /"Bytes \(Write\)"=[0-9]+/) { dw = substr($0, RSTART + 16, RLENGTH - 16) }
    # Each driver lists its counters first, then the disk they belong to
    /"BSD Name" = / && $NF == "\"" disk "\"" { r = dr; w = dw }
    END { printf "%.0f %.0f %.0f %.0f\n", rx, tx, r, w }'
}

before="$(counters)"
# Doubles as the wait between samples. Its first line is the average since boot.
idle="$(iostat -C -n 0 -c 2 -w "$INTERVAL" | awk 'END { print $3 }')"
after="$(counters)"

# Same sum as "Memory Used" in Activity Monitor: app + wired + compressed.
# Cached files are left out, since macOS gives those back on demand.
ram="$(vm_stat | awk -v total="$(sysctl -n hw.memsize)" '
  /page size of/ { size = $8 }
  /^Anonymous pages/ { used += $NF }
  /^Pages purgeable/ { used -= $NF }
  /^Pages wired down/ { used += $NF }
  /^Pages occupied by compressor/ { used += $NF }
  END { printf "%.0f", used * size / total * 100 }')"

# 1 normal, 2 warning, 4 critical
pressure="$(sysctl -n kern.memorystatus_vm_pressure_level)"

echo "$before $after" | awk -v secs="$INTERVAL" -v busy="$BUSY" -v idle="$idle" \
  -v ram="$ram" -v pressure="$pressure" '
  # Always 4 characters wide, so the bar does not shift around
  function rate(n) {
    n /= 1024
    if (n < 999.5) return sprintf("%3.0fK", n)
    n /= 1024
    if (n < 9.95) return sprintf("%.1fM", n)
    if (n < 999.5) return sprintf("%3.0fM", n)
    return sprintf("%.1fG", n / 1024)
  }
  function persec(from, to) {
    return to > from ? (to - from) / secs : 0 # lower means counters were reset
  }
  function pair(label, a, x, b, y) {
    if (x < busy && y < busy) return
    printf "%s%s %s %s%s %s%s %s%s  ", dim, label, a, fg, rate(x), dim, b, fg, rate(y)
  }
  function level(amber_if, red_if) {
    return red_if ? "#[fg=#f47067]" : amber_if ? "#[fg=#c69026]" : fg
  }
  {
    dim = "#[fg=#768390]"; fg = "#[fg=#adbac7]"; cpu = 100 - idle
    pair("SSD", "R", persec($3, $7), "W", persec($4, $8))
    pair("NET", "↓", persec($1, $5), "↑", persec($2, $6))
    printf "%sCPU %s%2d%%  ", dim, level(cpu >= 70, cpu >= 90), cpu
    printf "%sRAM %s%2d%%  \n", dim, level(pressure >= 2, pressure >= 4), ram
  }'
