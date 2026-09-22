#!/usr/bin/env bash
# tmux status segment: Claude plan usage cached by claude-statusline.sh,
# drawn as progress bars, e.g. "5h ████░░░░░░ 42% (19:45)  7d ██░░░░░░░░ 18%".
# A window whose reset time has passed is dropped, since its old percentage
# no longer applies.
cache="${XDG_CACHE_HOME:-$HOME/.cache}/claude-usage.json"
width="${CLAUDE_USAGE_BAR_WIDTH:-10}"
[ -r "$cache" ] || exit 0
jq -r --argjson now "$(date +%s)" --argjson w "$width" '
  def epoch: if type == "number" then . else sub("\\.[0-9]+"; "") | sub("\\+00:00$"; "Z") | fromdateiso8601 end;
  def live: select(.used_percentage != null and ((.resets_at // null) == null or (.resets_at | epoch) > $now));
  # Bar of $w whole cells; only █ and ░, which every terminal font has.
  def bar: ([., 0] | max | [., 100] | min) as $p
    | ($p * $w / 100 | round) as $full
    | ("█" * $full // "") + ("░" * ($w - $full) // "");
  def meter($name; $clock):
    "\($name) \(.used_percentage | bar) \(.used_percentage | floor)%"
    + (if $clock and .resets_at then " (" + (.resets_at | epoch | strflocaltime("%H:%M") + ")") else "" end);
  [ (.five_hour | objects | live | meter("5h"; true)),
    (.seven_day | objects | live | meter("7d"; false)) ]
  | join("  ")' "$cache" 2>/dev/null
