#!/bin/bash
# Used by .github/workflows/benchmark.yml, which installs the runtimes and
# packs bench*.js and smoke*.js. Prints a Markdown table with the median of RUNS runs.
set -euo pipefail

kind=${1:-bench} # or "smoke" for a quick check without 8080EX1.COM
RUNS=${RUNS:-3}
summary=${GITHUB_STEP_SUMMARY:-/dev/null}

# Neither `date +%N` nor lscpu can be relied on in macOS.
now_ms() { perl -MTime::HiRes=time -e 'printf "%d", time * 1000'; }

cpu_model() {
  if [ "$(uname)" = Darwin ]; then
    sysctl -n machdep.cpu.brand_string
  else
    lscpu | sed -n 's/^Model name: *//p'
  fi
}

emit() { echo "$1" | tee -a "$summary"; }

# bench <name> <version> <runs> <success pattern> <command...>
bench() {
  local name=$1 version=$2 runs=$3 pattern=$4
  shift 4
  local times=() start end
  for ((i = 0; i < runs; i++)); do
    start=$(now_ms)
    "$@" > bench.log 2>&1 || { tail -50 bench.log; echo "$name failed"; exit 1; }
    end=$(now_ms)
    grep -qF "$pattern" bench.log ||
      { tail -50 bench.log; echo "$name: no '$pattern' in output"; exit 1; }
    times+=($((end - start)))
  done
  local median
  median=$(printf '%s\n' "${times[@]}" | sort -n | sed -n "$(((runs + 1) / 2))p")
  local seconds=$(((median + 500) / 1000))
  emit "$(printf '%s | %s | %d:%02d | %s' "$name" "$version" \
    $((seconds / 60)) $((seconds % 60)) "${times[*]}")"
}

jsvu_version() { jq -er ".$1" "$HOME/.jsvu/status.json"; }

# Assigned separately, so that a missing runtime stops the script.
v8_version=$(jsvu_version v8)
jsc_version=$(jsvu_version javascriptcore)
js_version=$(jsvu_version spidermonkey)

emit "CPU: $(cpu_model)"
emit ""
emit "Runtime | Version | Median | Runs, ms"
emit "--------|---------|--------|---------"

if [ "$kind" = bench ]; then last=8080EX1.COM; else last=8080PRE.COM; fi
ok="TEST $last succeed"

bench i8080-core "$(git -C "$RUNNER_TEMP/i8080-core" rev-parse --short HEAD)" \
  "$RUNS" 'Tests complete' make -s -C "$RUNNER_TEMP/i8080-core" run
bench node "$(node --version)" "$RUNS" "$ok" node "$kind.js"
bench v8 "$v8_version" "$RUNS" "$ok" v8 "$kind.js"
bench deno "$(deno --version | awk 'NR == 1 { print $2 }')" "$RUNS" "$ok" deno run "$kind.js"
bench bun "$(bun --version)" "$RUNS" "$ok" bun "$kind.js"
bench jsc "$jsc_version" "$RUNS" "$ok" javascriptcore "$kind-jsc.js"
bench js "$js_version" "$RUNS" "$ok" spidermonkey "$kind.js"
# About an hour per run.
bench qjs "$QJS_VERSION" 1 "$ok" "$QJS" --std "$kind-qjs.js"
