#!/usr/bin/env bash
# Copies shared/k247_client.lua into the example mod and into the other mods' repos next to this one. With --check it
# changes nothing and fails when a copy differs. Dev only, not shipped.
set -euo pipefail
root="$(cd "$(dirname "$0")/.." && pwd)"
from="$root/shared/k247_client.lua"
bad=0
for to in \
	"$root/dev/skessel_k247_example/content/k247_example" \
	"$root/../easy-platform-choices/src/kesso247_easy_platform_choices/content/easy_platform_choices/gui" \
	"$root/../line-manager-expanded/src/kesso247_line_manager_stats/content/line_manager_stats/gui" \
	"$root/../line-name-studio/src/kesso247_line_name_studio/content/line_name_studio" \
	"$root/../warehouse-transfer/src/kesso247_warehouse_transfer/content/warehouse_transfer"
do
	[ -d "$to" ] || { echo "skipped, not here: $to"; continue; }
	if [ "${1:-}" = "--check" ]; then
		cmp -s "$from" "$to/k247_client.lua" || { echo "differs: $to"; bad=1; }
	else
		cp "$from" "$to/"
		echo "copied to $to"
	fi
done
exit $bad
