#!/bin/sh
# Evens out every split in a window without moving any pane.
# Usage: even_panes.sh WINDOW_ID
window="$1"

# select-layout -E only evens out one split: the innermost uneven one around the
# given pane. Go over all panes until nothing changes; the limit is a safeguard.
for _ in 1 2 3 4 5 6 7 8 9 10; do
  before="$(tmux display-message -p -t "$window" '#{window_layout}')"
  for pane in $(tmux list-panes -t "$window" -F '#{pane_id}'); do
    tmux select-layout -E -t "$pane"
  done
  after="$(tmux display-message -p -t "$window" '#{window_layout}')"
  [ "$before" = "$after" ] && break
done
exit 0
