#!/usr/bin/env bash
echo "== Active 5h block =="
ccusage claude blocks --active

echo
echo "== Per day (this month) =="
ccusage claude daily --since "$(date +%Y%m01)" --breakdown

echo
echo "== Per month (all time) =="
ccusage claude monthly

echo
echo "Press Enter to close."
read -r _
