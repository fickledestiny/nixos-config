#!/usr/bin/env bash
cc() { ccusage claude "$@" --json 2>/dev/null; }

month=$(cc monthly --since "$(date +%Y%m01)")
if [ -z "$month" ]; then
  echo '{"text":"✻ —","tooltip":"No Claude Code usage data yet"}'
  exit 0
fi
today=$(cc daily --since "$(date +%Y%m%d)")
block=$(cc blocks --active)
end=$(jq -r '.blocks[0].endTime // empty' <<<"$block" 2>/dev/null)

jq -cn --argjson m "$month" --argjson d "${today:-null}" --argjson b "${block:-null}" \
  --arg title "$(date +'%B %Y')" --arg blockEnd "$([ -n "$end" ] && date -d "$end" +%H:%M)" '
  def human: if . >= 1e6 then "\(. / 1e5 | round / 10)M"
             elif . >= 1e3 then "\(. / 1e2 | round / 10)K"
             else "\(. | floor)" end;
  def usd: (. * 100 | round + 0) as $c | "$\($c / 100 | floor).\($c % 100 | tostring | if length < 2 then "0" + . else . end)";
  ($m.totals // {}) as $mt | ($d.totals // {}) as $dt | ($b.blocks[0]? // null) as $blk |
  {
    text: "✻ \($mt.totalTokens // 0 | human)",
    tooltip: ([
      "Claude Code — \($title)",
      "Total: \($mt.totalTokens // 0 | human) tokens (\($mt.totalCost // 0 | usd))",
      "Today: \($dt.totalTokens // 0 | human) tokens (\($dt.totalCost // 0 | usd))",
      (if $blk then
        "5h block: \($blk.totalTokens | human) tokens, ends \($blockEnd)"
       else "5h block: none active" end),
      "",
      "Top models:"
    ] + ([$m.monthly[]?.modelBreakdowns[]?]
         | sort_by(-(.inputTokens + .outputTokens + .cacheCreationTokens + .cacheReadTokens))
         | .[:6]
         | map("  \(.modelName)  \(.inputTokens + .outputTokens + .cacheCreationTokens + .cacheReadTokens | human)  \(.cost | usd)"))
      + ["", "Costs are API-price estimates.", "Click for the full report."]
    ) | join("\n")
  }'
