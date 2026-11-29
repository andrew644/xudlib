#!/usr/bin/env bash
# spirv-val every module shaders/build.sh produced.
#
# The gate runs this second, after build.sh; running it on a stale directory
# would validate last week's shader, so an empty or missing spirv/ is an error.
set -euo pipefail

cd "$(dirname "$0")"

OUT=spirv
VAL=${VAL:-spirv-val}

shopt -s nullglob
modules=("$OUT"/*/*.spv)
if [ ${#modules[@]} -eq 0 ]; then
    echo "no SPIR-V in $OUT/ — run shaders/build.sh first" >&2
    exit 1
fi

status=0
for module in "${modules[@]}"; do
    if "$VAL" --target-env vulkan1.2 "$module"; then
        echo "  ok   $module"
    else
        echo "  FAIL $module" >&2
        status=1
    fi
done
exit $status
