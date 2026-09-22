#!/usr/bin/env bash
# Status layout for the inner tmux. Runs after dracula and patches its output.
#
#   (no arg)  build the status rows:
#             row 0      session name (dracula status-left) and status-right
#             rows 1-4   one window per row, so long Claude titles fit;
#                        row 4 also lists any windows with index >= 5
#             Window tabs show the Claude Code session title and status while
#             claude is the foreground command of the window's active pane.
#             Claude sets the pane title itself; @claude_status and
#             @claude_model come from the hooks in ~/.claude/settings.json.
#   rows      set the number of status rows per session to windows + 1
#             (max 5, the tmux limit). Called from window-linked/unlinked hooks.

MAX_ROWS=5
TITLE_WIDTH=60

rows() {
  local s n r
  for s in $(tmux list-sessions -F '#{session_name}'); do
    n=$(tmux list-windows -t "$s" | wc -l)
    r=$((n + 1))
    [ "$r" -gt "$MAX_ROWS" ] && r=$MAX_ROWS
    tmux set -t "$s" status "$r"
  done
}

build() {
  # While claude runs, replace the window name with
  #   <status emoji> [<model letter>] <session name>
  # The session name is Claude's own pane title minus its leading ✳ glyph.
  local title="#{=/$TITLE_WIDTH/…;s/^[✳◐◑] //:pane_title}"
  local claude="#{?#{@claude_status},#{@claude_status} ,}#{?#{@claude_model},[#{@claude_model}] ,}$title"
  local repl="#{?#{==:#{pane_current_command},claude},$claude,#W}"
  local opt cur
  for opt in window-status-format window-status-current-format; do
    cur=$(tmux show -gwv "$opt")
    tmux set -gw "$opt" "$(printf '%s' "$cur" | sed "s|#W|$repl|g")"
  done

  # Row 0: session name on the left, status-right on the right.
  tmux set -g 'status-format[0]' \
    '#[align=left range=left #{status-left-style}]#[push-default]#{T;=/#{status-left-length}:status-left}#[pop-default]#[norange default]#[align=right range=right #{status-right-style}]#[push-default]#{T;=/#{status-right-length}:status-right}#[pop-default]#[norange default]'

  # Rows 1..MAX_ROWS-1: one window each. The last row takes the overflow.
  local normal='#[range=window|#{window_index} #{window-status-style}]#[push-default]#{T:window-status-format}#[pop-default]#[norange default]'
  local current='#[range=window|#{window_index} #{window-status-current-style}]#[push-default]#{T:window-status-current-format}#[pop-default]#[norange default]'
  local i cond
  for ((i = 1; i < MAX_ROWS; i++)); do
    if [ "$i" -eq $((MAX_ROWS - 1)) ]; then
      cond="#{>=:#{window_index},$i}"
    else
      cond="#{==:#{window_index},$i}"
    fi
    tmux set -g "status-format[$i]" \
      "#[align=left]#{W:#{?$cond,$normal,},#{?$cond,$current,}}"
  done

  rows
}

case "${1:-build}" in
  rows) rows ;;
  build) build ;;
  *) echo "usage: $0 [build|rows]" >&2; exit 2 ;;
esac
