#!/usr/bin/env bash
# Saves the bot's forecast records (JSON files written by the run) to the
# "forecast-log" branch, so every forecast can be scored later.
# Does nothing if the run produced no records. Usage: save_forecast_records.sh <mode>
set -euo pipefail
shopt -s nullglob
mode="${1:-tournament}"
files=(forecast_reports/*.json)
if [ ${#files[@]} -eq 0 ]; then
  echo "no new forecast records to save"
  exit 0
fi
src="$(pwd)"
work="$(mktemp -d)"
git config user.name "github-actions[bot]"
git config user.email "41898282+github-actions[bot]@users.noreply.github.com"
if git fetch --depth 1 origin forecast-log 2>/dev/null; then
  git worktree add -q -B forecast-log "$work" FETCH_HEAD
else
  git worktree add -q --detach "$work"
  (cd "$work" && git checkout -q --orphan forecast-log && git rm -rfq . && echo "Forecast records, one JSON file per bot run. Written by the workflow, not by hand." > README.md && git add README.md)
fi
mkdir -p "$work/records/$mode"
cp "${files[@]/#/$src/}" "$work/records/$mode/" 2>/dev/null || cp "${files[@]}" "$work/records/$mode/"
cd "$work"
git add records
git commit -qm "Add ${#files[@]} forecast record file(s) from a $mode run"
for attempt in 1 2 3; do
  if git push -q origin forecast-log; then
    echo "saved ${#files[@]} record file(s) to the forecast-log branch"
    exit 0
  fi
  sleep $((attempt * 5))
  git pull -q --rebase origin forecast-log || true
done
echo "could not save forecast records after 3 tries" >&2
exit 1
