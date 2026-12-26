#!/bin/bash
# Used by .github/workflows/benchmark.yml, which installs the runtimes and
# packs bench*.js. Prints a Markdown table with the median of RUNS runs.
set -euo pipefail

RUNS=${RUNS:-3}
summary=${GITHUB_STEP_SUMMARY:-/dev/null}

emit() { echo "$1" | tee -a "$summary"; }

# bench <name> <version> <runs> <success pattern> <command...>
bench() {
  local name=$1 version=$2 runs=$3 pattern=$4
  shift 4
  local times=() start end
  for ((i = 0; i < runs; i++)); do
    start=$(date +%s%N)
    "$@" > bench.log 2>&1 || { tail -50 bench.log; echo "$name failed"; exit 1; }
    end=$(date +%s%N)
    grep -qF "$pattern" bench.log ||
      { tail -50 bench.log; echo "$name: no '$pattern' in output"; exit 1; }
    times+=($(((end - start) / 1000000)))
  done
  local median
  median=$(printf '%s\n' "${times[@]}" | sort -n | sed -n "$(((runs + 1) / 2))p")
  local seconds=$(((median + 500) / 1000))
  emit "$(printf '%s | %s | %d:%02d | %s' "$name" "$version" \
    $((seconds / 60)) $((seconds % 60)) "${times[*]}")"
}

jsvu_version() { jq -r ".$1" "$HOME/.jsvu/status.json"; }

emit "CPU: $(lscpu | sed -n 's/^Model name: *//p')"
emit ""
emit "Runtime | Version | Median | Runs, ms"
emit "--------|---------|--------|---------"

ok='TEST 8080EX1.COM succeed'

bench i8080-core "$(git -C "$RUNNER_TEMP/i8080-core" rev-parse --short HEAD)" \
  "$RUNS" 'Tests complete' make -s -C "$RUNNER_TEMP/i8080-core" run
bench node "$(node --version)" "$RUNS" "$ok" node bench.js
bench v8 "$(jsvu_version v8)" "$RUNS" "$ok" v8 bench.js
bench deno "$(deno --version | awk 'NR == 1 { print $2 }')" "$RUNS" "$ok" deno run bench.js
bench bun "$(bun --version)" "$RUNS" "$ok" bun bench.js
bench jsc "$(jsvu_version javascriptcore)" "$RUNS" "$ok" javascriptcore bench-jsc.js
bench js "$(jsvu_version spidermonkey)" "$RUNS" "$ok" spidermonkey bench.js
# About an hour per run.
bench qjs "$QJS_VERSION" 1 "$ok" "$QJS" --std bench-qjs.js
