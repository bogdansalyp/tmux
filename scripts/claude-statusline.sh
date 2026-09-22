#!/usr/bin/env bash
# Claude Code statusLine command (see ~/.claude/settings.json).
# Caches the plan usage (rate_limits) for the tmux status bar, and prints a
# short line for Claude's own status line: model and context usage.
cache="${XDG_CACHE_HOME:-$HOME/.cache}/claude-usage.json"
input=$(cat)
limits=$(printf '%s' "$input" | jq -c '.rate_limits // empty' 2>/dev/null)
if [ -n "$limits" ] && [ "$limits" != "{}" ]; then
  mkdir -p "$(dirname "$cache")"
  printf '%s' "$limits" | jq -c --argjson now "$(date +%s)" '. + {updated_at: $now}' \
    > "$cache.tmp.$$" && mv -f "$cache.tmp.$$" "$cache"
fi
printf '%s' "$input" | jq -r '
  [.model.display_name // empty,
   (.context_window.used_percentage // empty | "ctx \(floor)%")] | join(" · ")'
