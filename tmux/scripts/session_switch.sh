#!/bin/sh
set -eu # exit on error or unset variable

# Usage, from the bindings in tmux.conf:
#   session_switch.sh tap next|prev CLIENT   switch now if Ctrl is already up, else exit 1
#   session_switch.sh next|prev CLIENT       hold-Ctrl switcher, runs in a popup
#   session_switch.sh pick CLIENT            fuzzy picker, runs in a popup
#
# CLIENT is the terminal that got the key. A popup has no client of its own, so
# without it tmux would act on whichever terminal was used last.
here="${0%/*}"

step() { # plain next/previous switch
  case "$1" in
    next) tmux switch-client -c "$client" -n ;;
    prev) tmux switch-client -c "$client" -p ;;
  esac
}

# ===============================================================
# Quick Tap
# ===============================================================
# Where Ctrl can't be read (Linux, SSH), every press counts as a tap.
if [ "$1" = tap ]; then
  client="$3"
  held="$(osascript -l JavaScript "$here/wait_ctrl_release.js" held 2>/dev/null)" || held=
  [ "$held" = true ] && exit 1
  step "$2" || true
  exit 0
fi

mode="$1"
client="$2"

# ===============================================================
# Session List
# ===============================================================
# The preview takes 65% of the space inside fzf's padding. A row gets the rest,
# minus the divider (2), fzf's pointer column (2) and a right margin (2).
# In a small terminal the preview shrinks so that rows keep 20 columns, and is
# hidden once it would get narrower than 10.
cols="$(stty size </dev/tty | cut -d ' ' -f 2)"
inner=$((cols - 4))
preview=$((inner * 65 / 100))
[ $((inner - preview - 6)) -lt 20 ] && preview=$((inner - 26))
if [ "$preview" -ge 10 ]; then
  row=$((inner - preview - 6))
  preview_window="right,$preview,border-line,noinfo"
else
  row=$((inner - 4))
  preview_window=hidden
fi

# Tab-separated: id, name, row to display (current-session marker, name, and the
# window count aligned right). Names that don't fit are cut short.
tab="$(printf '\t')"
current="$(tmux list-clients -F "#{client_name}${tab}#{session_id}" \
  | CLIENT="$client" awk -F '\t' '$1 == ENVIRON["CLIENT"] { print $2 }')"
sessions="$(tmux list-sessions -F "#{session_id}${tab}#{session_name}${tab}#{session_windows}" \
  | awk -F '\t' -v cur="$current" -v row="$row" '
      {
        mark = ($1 == cur) ? "\033[38;2;83;155;245m*\033[0m" : " "
        count = $3 "w"
        room = row - 4 - length(count) # marker and its space, 2 before the count
        if (room < 4) room = 4
        name = (length($2) > room) ? substr($2, 1, room - 2) ".." : $2
        printf "%s\t%s\t%s %s%*s  \033[38;2;99;110;123m%s\033[0m\n", \
          $1, $2, mark, name, room - length(name), "", count
      }')"

# ===============================================================
# fzf
# ===============================================================
# GitHub Dark Dimmed, same palette as tmux.conf; -1 keeps the popup's background.
colors='dark,fg:#adbac7,bg:-1,hl:#539bf5,fg+:#adbac7,bg+:#2d333b,hl+:#6cb6ff'
colors="$colors,gutter:-1,prompt:#539bf5,pointer:#539bf5,border:#545d68"

run_fzf() {
  printf "%s\n" "$sessions" \
    | fzf --ansi --delimiter='\t' --with-nth=3 --accept-nth=1 \
          --reverse --padding=1,2 --color="$colors" \
          --gutter=' ' --info=hidden --no-separator --no-scrollbar \
          --preview 'tmux capture-pane -ep -t {1}: 2>/dev/null | tail -200' \
          --preview-window="$preview_window" "$@"
}

# ===============================================================
# Hold-Ctrl Switcher
# ===============================================================
# tmux reports key presses but not releases, so wait_ctrl_release.js polls macOS
# for the Ctrl state, and fzf accepts the selected row when it exits.
if [ "$mode" != pick ]; then
  pos="$(printf "%s\n" "$sessions" | awk -F '\t' -v cur="$current" -v mode="$mode" '
    $1 == cur { i = NR }
    END { print (mode == "prev") ? (i > 1 ? i - 1 : NR) : i % NR + 1 }')"
  wait_release="osascript -l JavaScript '$here/wait_ctrl_release.js' >/dev/null 2>&1; echo accept"

  # --sync: the start position is set before any further Tab presses are read.
  code=0
  picked="$(run_fzf --sync --cycle --no-input \
    --bind "start:pos($pos)+bg-transform:$wait_release" \
    --bind 'tab:down,btab:up')" || code=$?

  case "$code" in
    0) tmux switch-client -c "$client" -t "$picked" ;;
    130) ;; # cancelled
    *) step "$mode" ;; # fzf is missing or too old
  esac
  exit 0
fi

# ===============================================================
# Fuzzy Picker
# ===============================================================
# fzf prints the query on line 1 and the picked id on line 2. It exits with 1
# when nothing matches, which means the query is the name of a new session.
# Alt+Enter prints only the query, to create a session even when others match.
code=0
out="$(run_fzf --prompt='session> ' --print-query \
  --bind 'alt-enter:print-query')" || code=$?
case "$code" in
  0 | 1) ;;
  130) exit 0 ;; # cancelled
  *)
    tmux display-message -c "$client" "Session picker: fzf failed (exit $code)"
    exit 0
    ;;
esac

picked="$(printf "%s\n" "$out" | sed -n '2p')"
if [ -z "$picked" ]; then
  name="$(printf "%s\n" "$out" | sed -n '1{s/^[[:space:]]*//;s/[[:space:]]*$//;p;}')"
  [ -z "$name" ] && exit 0 # no name means no action
  # Switch by id: "." or ":" in a name would be read as part of a tmux target.
  if ! picked="$(tmux new-session -d -P -F '#{session_id}' -s "$name" 2>&1)"; then
    tmux display-message -c "$client" "Session picker: $picked"
    exit 0
  fi
fi

tmux switch-client -c "$client" -t "$picked"
