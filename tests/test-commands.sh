#!/usr/bin/env bash
# Checks that the commands really register in Claude Code and that the docs match them.
# Needs bash, git, tar, GNU timeout and the claude CLI. It uses no login: every probe
# runs with its own empty config directory and stops where a request would need one.
# Usage: bash tests/test-commands.sh
# shellcheck disable=SC2016  # ${CLAUDE_...} and `...` are literal text in the skill files
set -u

root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
cd "$root" || exit 1
work=$(mktemp -d) || exit 1
trap 'rm -rf "$work"' EXIT

export MSYS_NO_PATHCONV=1 # or Git Bash rewrites "/autoresearch" to C:/Program Files/Git/autoresearch
for var in $(compgen -e | grep -E '^(ANTHROPIC_|CLAUDE)' | grep -v '^CLAUDE_CODE_GIT_BASH_PATH$'); do
  unset "$var"
done

check() { # check <description> <command...>
  local what=$1
  shift
  if "$@" >/dev/null 2>&1; then echo "ok   $what"; else echo "FAIL $what"; fi
}

# --- static checks ---

text() { tr -d '\r' <"$1"; } # Windows checkouts have CRLF

same_version() {
  local plugin skill badge
  plugin=$(text .claude-plugin/plugin.json | grep -oE '"version": *"[^"]+"' | grep -oE '[0-9][0-9.]*')
  skill=$(text SKILL.md | sed -n 's/^version: //p' | head -1)
  badge=$(text README.md | grep -oE 'badge/version-[0-9.]+' | grep -oE '[0-9][0-9.]*')
  [ -n "$plugin" ] && [ "$plugin" = "$skill" ] && [ "$plugin" = "$badge" ]
}

may_read_references() {
  text "$1" | grep -qxF 'allowed-tools: Read(${CLAUDE_PLUGIN_ROOT}/references/**)'
}

model_may_invoke() { # the alias starts the command through the Skill tool
  [ -f "$1" ] && ! grep -q 'disable-model-invocation' "$1"
}

ci_template_has() {
  text references/security-workflow.md |
    awk '/^```yaml$/ {on = 1} /^```$/ {on = 0} on' | grep -qF -e "$1"
}

not_in_docs() { # not_in_docs <reason> <extended regex>
  local hits
  if hits=$(git grep -nE -e "$2" -- '*.md'); then
    echo "FAIL docs: $1"
    printf '%s\n' "$hits" | cut -c1-150 | sed 's/^/       /'
  else
    echo "ok   docs: $1"
  fi
}

static_checks() {
  local file name flag
  for file in SKILL.md README.md .claude-plugin/plugin.json skills/security/SKILL.md \
    skills/plan/SKILL.md aliases/autoresearch-security/SKILL.md references/security-workflow.md \
    references/plan-workflow.md tests/test-commands.sh .github/workflows/ci.yml; do
    check "$file exists" test -f "$file"
    check "$file is tracked" git ls-files --error-unmatch "$file"
  done
  check 'plugin.json name is autoresearch' grep -qE '"name": *"autoresearch"' .claude-plugin/plugin.json
  check 'version is equal in plugin.json, SKILL.md and the README badge' same_version
  for name in security plan; do
    check "skills/$name may read the references" may_read_references "skills/$name/SKILL.md"
    check "skills/$name can be started by the model" model_may_invoke "skills/$name/SKILL.md"
  done
  not_in_docs '/loop takes an interval, not a count' '/loop ([0-9]+|N)([^0-9a-z]|$)'
  not_in_docs 'no clone of another repository' 'uditgoenka'
  not_in_docs 'no glob package, github-script does not ship it' "require\\('glob'\\)"
  not_in_docs 'a prompt cannot set the exit code' 'exits non-zero'
  for flag in --plugin-dir --iterations gate-result.txt; do
    check "CI template uses $flag" ci_template_has "$flag"
  done
}

# --- CLI probes ---

native() { if command -v cygpath >/dev/null; then cygpath -m "$1"; else printf '%s\n' "$1"; fi; }

copy_repo() { # copy_repo <directory>
  mkdir -p "$1"
  tar -C "$root" --exclude=./.git -cf - . | tar -C "$1" -xf -
}

run_claude() { # run_claude <probe> <prompt> [claude options...]
  local dir=$work/$1 prompt=$2
  shift 2
  mkdir -p "$dir/cfg" "$dir/cwd"
  # The exit status says nothing here: without a login the request fails, but only after
  # the init event and the expanded prompt have been written.
  (cd "$dir/cwd" && CLAUDE_CONFIG_DIR=$(native "$dir/cfg") timeout 60 claude -p "$prompt" \
    --output-format stream-json --verbose "$@" </dev/null) >"$dir/out" 2>&1
  grep -m1 '"subtype":"init"' "$dir/out" | grep -oE '"slash_commands":\[[^]]*\]' >"$dir/commands"
  # The transcript line with the prompt that the command expanded to, with \\ of Windows paths as /
  cat "$dir"/cfg/projects/*/*.jsonl 2>/dev/null | grep '"type":"user"' |
    grep 'Base directory for this skill' | sed 's/\\\\/\//g' >"$dir/expansion"
}

registered() { # registered <probe> <command...>
  local probe=$1 name
  shift
  if [ ! -s "$work/$probe/commands" ]; then
    echo "FAIL $probe: no init event from claude"
    head -c 500 "$work/$probe/out" | sed 's/^/       /'
    echo
    return
  fi
  for name in "$@"; do
    check "$probe: /$name is registered" grep -qF "\"$name\"" "$work/$probe/commands"
  done
}

expands_to() { # expands_to <probe> <text>
  check "$1: the expanded prompt has $2" grep -qF -e "$2" "$work/$1/expansion"
}

no_placeholder() {
  [ -s "$work/$1/expansion" ] && ! grep -qF '${CLAUDE_PLUGIN_ROOT}' "$work/$1/expansion"
}

probe_A() { # installed as the README says
  copy_repo "$work/A/cfg/skills/autoresearch"
  run_claude A '/autoresearch:security --diff --iterations 3'
  registered A autoresearch autoresearch:security autoresearch:plan
  expands_to A 'Arguments: --diff --iterations 3'
  expands_to A '/skills/autoresearch/references/security-workflow.md'
  check 'A: ${CLAUDE_PLUGIN_ROOT} is replaced' no_placeholder A
}

probe_B() {
  copy_repo "$work/B/cfg/skills/autoresearch"
  run_claude B '/autoresearch:plan x'
  registered B autoresearch autoresearch:security autoresearch:plan
  expands_to B 'Arguments: x'
  expands_to B '/skills/autoresearch/references/plan-workflow.md'
  check 'B: ${CLAUDE_PLUGIN_ROOT} is replaced' no_placeholder B
}

probe_C() { # with the optional alias
  copy_repo "$work/C/cfg/skills/autoresearch"
  cp -R aliases/autoresearch-security "$work/C/cfg/skills/" 2>/dev/null
  run_claude C '/autoresearch-security --diff'
  registered C autoresearch-security autoresearch:security
  expands_to C 'autoresearch:security'
  expands_to C '--diff'
}

probe_D() { # not installed, loaded as the CI template does
  copy_repo "$work/D/plugin"
  run_claude D '/autoresearch:security' --plugin-dir "$(native "$work/D/plugin")"
  registered D autoresearch:security
}

static_checks | tee "$work/static.log"
if command -v claude >/dev/null; then
  echo "claude $(claude --version)"
  for probe in A B C D; do
    "probe_$probe" >"$work/$probe.log" &
  done
  wait
  cat "$work"/[A-D].log
else
  echo 'FAIL: claude CLI not found, registration untested' | tee "$work/cli.log"
fi

failures=$(cat "$work"/*.log | grep -c '^FAIL')
echo "$failures failed"
[ "$failures" -eq 0 ]
