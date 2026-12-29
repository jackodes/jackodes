#!/usr/bin/env bash
# Draws assets/contributions.svg: GitHub contributions per month, last 12 months.
# Source: the public contribution calendar. Usage: scripts/contributions.sh <user>
set -euo pipefail
export LC_ALL=C
cd "$(dirname "$0")/.."
user="${1:?usage: contributions.sh <user>}"
out=assets/contributions.svg
font="$(grep -m1 '^@font-face' assets/banner.svg)"

curl -fsS --retry 3 "https://github.com/users/$user/contributions" | tr '\n' ' ' |
  grep -oE '<td[^>]*data-date[^>]*>|<tool-tip[^>]*>[^<]*' |
  awk '
    function attr(name,  s) {
      if (!match($0, " " name "=\"[^\"]*\"")) return ""
      s = substr($0, RSTART, RLENGTH); sub(/^[^"]*"/, "", s); sub(/"$/, "", s); return s
    }
    /^<td/ { date[attr("id")] = attr("data-date"); next }
    { id = attr("for"); if (!(id in date)) next
      text = $0; sub(/^[^>]*>/, "", text); n = text; gsub(/,/, "", n)
      print substr(date[id], 1, 7), (n ~ /^ *[0-9]/ ? n + 0 : 0) }' |
  awk '{ sum[$1] += $2 } END { for (m in sum) print m, sum[m] }' | sort | tail -n 12 > months.tmp

if [ "$(wc -l < months.tmp)" -ne 12 ]; then
  echo "Expected 12 months of data; keeping the old chart." >&2; rm -f months.tmp; exit 1
fi

{
cat <<SVG
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 840 330" role="img" aria-labelledby="t">
<style>
$font
text{font-family:J,"Segoe UI",system-ui,sans-serif;fill:#F3F6F4}
.h{font-size:28px;font-weight:700}
.v{font-size:20px;font-weight:700;text-anchor:middle}
.m{font-size:20px;font-weight:500;fill:#A9BDB9;text-anchor:middle}
</style>
<rect width="840" height="330" rx="14" fill="#0C2A2E"/>
SVG
awk '
  function commas(n) { return n >= 1000 ? sprintf("%d,%03d", int(n/1000), n%1000) : n }
  { m[NR] = substr($1, 6) + 0; v[NR] = $2; total += $2; if ($2 > max) max = $2 }
  END {
    split("Jan Feb Mar Apr May Jun Jul Aug Sep Oct Nov Dec", name, " ")
    t = commas(total) " contributions in the past 12 months"
    printf "<title id=\"t\">%s</title>\n<text class=\"h\" x=\"44\" y=\"54\">%s</text>\n", t, t
    for (i = 1; i <= NR; i++) {
      h = max ? v[i] / max * 160 : 0; if (h < 3) h = 3
      x = 44 + (i - 1) * 63.6
      printf "<rect x=\"%.1f\" y=\"%.1f\" width=\"52\" height=\"%.1f\" rx=\"5\" fill=\"#FFC94D\"/>", x, 276 - h, h
      printf "<text class=\"v\" x=\"%.1f\" y=\"%.1f\">%d</text>", x + 26, 268 - h, v[i]
      printf "<text class=\"m\" x=\"%.1f\" y=\"306\">%s</text>\n", x + 26, name[m[i]]
    }
    print "</svg>"
  }' months.tmp
} > "$out.tmp"
mv "$out.tmp" "$out"; rm -f months.tmp
