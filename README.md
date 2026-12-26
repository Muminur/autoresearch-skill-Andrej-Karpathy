<div align="center">

<p>
<picture>
  <source media="(prefers-color-scheme: dark)" srcset="./assets/banner-dark.svg">
  <img src="./assets/banner-light.svg" width="860" alt="Autoresearch Skill for Claude Code. Changes that improve the metric are kept and the others discarded, until the goal is met.">
</picture>
</p>

A Claude Code skill that turns a plain-language goal into an autonomous loop of measured, reversible changes.

[![Version](https://img.shields.io/badge/version-1.0.5-blue.svg)](./SKILL.md)
[![License](https://img.shields.io/badge/license-MIT-blue.svg)](./LICENSE)
[![Claude Code](https://img.shields.io/badge/Claude%20Code-tested%20on%202.1.358-blue.svg)](https://docs.claude.com/en/docs/claude-code)
[![CI](https://github.com/Muminur/autoresearch-skill-Andrej-Karpathy/actions/workflows/ci.yml/badge.svg?branch=main)](https://github.com/Muminur/autoresearch-skill-Andrej-Karpathy/actions/workflows/ci.yml)

</div>

## Contents

- [What it does](#what-it-does)
- [Quick start](#quick-start)
- [Commands](#commands)
- [How it works](#how-it-works)
- [Goal parsing](#goal-parsing)
- [Harness protocol](#harness-protocol)
- [Rules](#rules)
- [Case study](#case-study)
- [Use with other AI coding assistants](#use-with-other-ai-coding-assistants)
- [File structure](#file-structure)
- [Contributing and tests](#contributing-and-tests)
- [Credits](#credits)
- [License](#license)

## What it does

You state a goal:

```
/autoresearch reduce API p95 latency to 200ms
```

<p>
<picture>
  <source media="(prefers-color-scheme: dark)" srcset="./assets/overview-dark.svg">
  <img src="./assets/overview-light.svg" width="860" alt="Overview: the goal is read from one sentence, five phases from A to E set up the measurement once, and then the loop makes one change, commits it, measures the metric and runs the existing tests. It keeps the change if the metric improved and no test broke, and discards it otherwise.">
</picture>
</p>

The skill then:

1. Parses the goal into seven slots, such as metric, direction and target
2. Collects real data to measure against, and refuses synthetic data
3. Builds a single-file benchmark harness
4. Records a baseline and the number of passing tests
5. Makes one change at a time and measures it
6. Keeps improvements, discards everything else, and logs both
7. Stops when the target is reached

It extends [Andrej Karpathy's autoresearch](https://github.com/karpathy/autoresearch) from machine learning research to other engineering tasks: latency, test coverage, bundle size, flakiness, lines of code, build time or Lighthouse scores.

- **Mechanical decisions:** each iteration is judged by one number that a command prints, not by opinion.
- **Regression gate:** a change that makes a previously passing test fail is discarded, however good the metric looks.
- **Real data only:** if the data cannot be scraped, exported or read from a real source, the loop does not start. Purely structural metrics, such as lines of code or build time, need no data.
- **Reversible steps:** every change is committed before it is measured, and a failed one is removed with `git reset --hard HEAD~1`.

## Quick start

### Install

Clone the repository into your Claude Code skills directory. The skill is then available in every project.

macOS, Linux or Git Bash:

```bash
# Clone into your Claude Code skills directory
git clone https://github.com/Muminur/autoresearch-skill-Andrej-Karpathy.git \
  ~/.claude/skills/autoresearch

# Add /autoresearch-security, another name for /autoresearch:security
cp -r ~/.claude/skills/autoresearch/aliases/autoresearch-security ~/.claude/skills/
```

Windows PowerShell:

```powershell
git clone https://github.com/Muminur/autoresearch-skill-Andrej-Karpathy.git `
  "$env:USERPROFILE\.claude\skills\autoresearch"

Copy-Item -Recurse -Force "$env:USERPROFILE\.claude\skills\autoresearch\aliases\autoresearch-security" `
  "$env:USERPROFILE\.claude\skills\"
```

Then start a new Claude Code session. It registers `/autoresearch`, `/autoresearch:plan` and `/autoresearch:security`, and `/autoresearch-security` from the copy step.

> **Project-level install:** a clone in `.claude/skills/autoresearch/` of a project loads its subcommands only after you trust the workspace. With `claude -p`, for example in CI, pass `--plugin-dir <path to the clone>` instead.

### Invoke

Commit or stash your own work first, because discarding a change with `git reset --hard` also drops uncommitted edits. Then open Claude Code in any project and type:

```
/autoresearch reduce avg_latency_ms below 500
```

Claude prints the parsed slots, runs the five harness phases and starts the loop. Results are appended to `autoresearch/results.tsv` in your project:

```tsv
commit    metric     avg_latency_ms  status      description
953b71d   1.000000   2008.9          baseline    77-case corpus, 10 signals executed
953b71d   1.000000   646.4           keep        parallelize _place_exits with asyncio.gather
953b71d   1.000000   592.1           keep        add 30s TTL cache on account()
953b71d   1.000000   488.8           keep        prewarm account+connection pool, serialize signals
```

### Update

Run `git pull` in `~/.claude/skills/autoresearch`, repeat the copy step from [Install](#install) and start a new session. Without the copy step, everything except `/autoresearch-security` works. The [changelog](./CHANGELOG.md) lists what changed in each version.

## Commands

| Command | Purpose |
|---------|---------|
| `/autoresearch <goal>` | Default path: parse the goal, build the harness, loop until the goal is met |
| `/autoresearch` | The loop alone, when scope, metric and verify command are already defined |
| `/autoresearch:plan` | Interactive wizard: Goal → Scope → Metric → Verify |
| `/autoresearch:security` | Autonomous security audit (STRIDE, OWASP Top 10, red-team personas) |
| `/autoresearch-security` | The same audit under another name. Needs the copy step from [Install](#install) |

Add `--iterations N` for a bounded run:

```
/autoresearch --iterations 25 reduce bundle size below 200KB
```

The security audit has more flags, for auditing only changed files, fixing findings and gating CI. [`references/security-workflow.md`](./references/security-workflow.md) describes them, with a GitHub Actions template and its limits. The gate is advisory and does not replace review.

## How it works

```mermaid
flowchart TD
    A["/autoresearch [goal]"] --> B[Parse goal → 7 slots]
    B --> C{"corpus<br/>required?"}
    C -- yes --> D[Phase A<br/>Ingest real data]
    C -- no --> E[Phase B<br/>Build harness]
    D --> E
    E --> F[Phase C<br/>Capture baseline]
    F --> G[Phase D<br/>Run regression suite]
    G --> H[Phase E<br/>Read hot path]
    H --> I((LOOP))
    I --> J[Make ONE change]
    J --> K[git commit]
    K --> L[Run harness]
    L --> M[Run regression suite]
    M --> N{metric<br/>improved?}
    N -- yes --> O[keep + log]
    N -- no --> P[discard + reset]
    M -- regressed --> P
    O --> Q{goal<br/>hit?}
    P --> I
    Q -- no --> I
    Q -- yes --> R[Done]

    classDef phase fill:#dbe7f5,stroke:#5b7ba3,color:#1f2328
    classDef good fill:#d9ecdc,stroke:#5a8f66,color:#1f2328
    classDef bad fill:#f3dcdc,stroke:#a86464,color:#1f2328
    class D,E,F,G,H phase
    class O,R good
    class P bad
```

## Goal parsing

Claude extracts seven slots from the text after `/autoresearch`:

| Slot | Example | Fallback |
|------|---------|----------|
| **metric** | `latency`, `reliability`, `coverage`, `flakiness`, `bundle size` | Ask user |
| **direction** | `reduce/lower/minimise` → min · `raise/maximise` → max | Inferred from noun |
| **target** | `500ms`, `95%`, `0%`, `<200KB` | "best achievable" (unbounded) |
| **scope** | Files matching goal domain terms | Whole repo minus deps |
| **corpus_source** | `prod logs`, `fixtures`, `scraped data` | Required for empirical metrics |
| **verify_cmd** | `python benchmark.py` | Constructed during Phase B |
| **regression_cmd** | `pytest -q`, `npm test`, `cargo test`, `go test ./...` | Auto-detected |

Examples:

```
/autoresearch reduce API p95 latency to 200ms
→ metric=p95_latency_ms, direction=minimise, target=200, verify_cmd=python benchmark.py

/autoresearch reduce test flakiness to 0%
→ metric=flaky_test_rate, direction=minimise, target=0, corpus=CI run history

/autoresearch increase signal-parser reliability to 99%
→ metric=reliability, direction=maximise, target=0.99, regression_cmd=pytest -q
```

Typical setups by domain:

| Domain | Metric | Scope | Verify | Corpus Source |
|--------|--------|-------|--------|---------------|
| Backend code | Tests pass + coverage % | `src/**/*.ts` | `npm test` | test fixtures |
| Frontend UI | Lighthouse score | `src/components/**` | `npx lighthouse` | staging URLs |
| ML training | val_bpb / loss | `train.py` | `uv run train.py` | training dataset |
| Blog/content | Word count + readability | `content/*.md` | custom script | source manuscripts |
| Performance | Benchmark time (ms) | target files | `npm run bench` | benchmark inputs |
| Refactoring | Tests pass + LOC reduced | target module | `npm test && wc -l` | existing test suite |
| Security | OWASP + STRIDE coverage | API/auth/middleware | `/autoresearch:security` | codebase |
| Real-traffic perf | p95 latency (ms) | hot-path files | `python benchmark.py` | prod log tail |

## Harness protocol

The default path runs five phases before the loop begins. Phase A is skipped only for purely structural metrics.

```mermaid
sequenceDiagram
    autonumber
    participant User
    participant Claude
    participant Repo
    participant Tests

    User->>Claude: /autoresearch [goal]
    Claude->>Claude: Parse goal → 7 slots
    Claude->>User: Print parsed-slot dump

    Note over Claude,Repo: Phase A — Corpus Ingestion
    Claude->>Repo: Scrape/locate real data
    Claude->>Repo: Write autoresearch/data/*.jsonl
    Claude-->>User: corpus N cases from source

    Note over Claude,Repo: Phase B — Harness Construction
    Claude->>Repo: Write benchmark.py (single file)
    Claude->>Claude: verify stdout has a metric line

    Note over Claude,Repo: Phase C — Baseline Capture
    Claude->>Repo: Run benchmark.py
    Claude->>Repo: Append iteration 0 to results.tsv

    Note over Claude,Tests: Phase D — Regression Gate
    Claude->>Tests: Run pytest -q (or equivalent)
    Claude->>Repo: Record N_pre in .regression-baseline

    Note over Claude,Repo: Phase E — Hot-Path Reading
    Claude->>Repo: Trace entry → handler → I/O
    Claude-->>User: 3-5 candidate ideas

    loop Until goal hit or interrupted
        Claude->>Repo: Make ONE change to source files
        Claude->>Repo: git commit
        Claude->>Repo: Run benchmark.py
        Claude->>Tests: Run regression suite
        alt regression passed && metric improved
            Claude->>Repo: status=keep
        else regression failed OR metric worse
            Claude->>Repo: git reset --hard HEAD~1
            Claude->>Repo: status=discard
        end
    end
```

Full protocol: [`references/benchmark-harness.md`](./references/benchmark-harness.md)

## Rules

1. **Loop until done:** without a count, loop until the goal is met or you interrupt. With `--iterations N`, loop N times, then summarize.
2. **Read before write:** full context before any modification.
3. **One change per iteration:** atomic and attributable.
4. **Mechanical verification only:** no subjective judgments.
5. **Automatic rollback:** failed changes are reverted at once.
6. **Simplicity wins:** an equal result with less code is kept.
7. **Git is memory:** every kept change is a commit, and the agent reads the history.
8. **When stuck, think harder:** re-read, combine near-misses, try a radical change.
9. **Real data only:** synthetic cases are forbidden.
10. **The regression gate is absolute:** a change that breaks a passing test is discarded.
11. **The harness is read-only:** harness edits need a separate `harness:` commit.

## Case study

Measured in another project, a WhatsApp signal trader on the Binance testnet. The goal was an average latency below 500 ms.

<p>
<picture>
  <source media="(prefers-color-scheme: dark)" srcset="./assets/case-study-dark.svg">
  <img src="./assets/case-study-light.svg" width="860" alt="Bar chart of the average latency: 2008.9 ms at the baseline, then 646.4 ms, 592.1 ms and 488.8 ms after iterations 1 to 3. The last bar is below the 500 ms target.">
</picture>
</p>

| Iteration | Change | Average latency | Reliability | Status |
|-----------|--------|----------------:|:-----------:|:------:|
| 0 | baseline | 2008.9 ms | 1.000 | baseline |
| 1 | parallelize exit-order placement with `asyncio.gather` | 646.4 ms | 1.000 | keep |
| 2 | 30s TTL cache on signed `/api/v3/account` | 592.1 ms | 1.000 | keep |
| 3 | prewarm account + TCP pool, serialize signals with Sem(1) | 488.8 ms | 1.000 | keep |

Latency fell from 2008.9 ms to 488.8 ms (76%) in three iterations, with no regressions across 373 existing tests.

## Use with other AI coding assistants

The skill is plain Markdown, so it also works in agents that support custom prompts, rules or instructions. The separate `/autoresearch:plan` and `/autoresearch:security` commands are registered only in Claude Code.

| Tool | Install path | Invocation |
|------|--------------|-----------|
| Claude Code | `~/.claude/skills/autoresearch/` | `/autoresearch <goal>` |
| OpenAI Codex CLI | `~/.codex/prompts/` | `/autoresearch <goal>` |
| GitHub Copilot | `.github/prompts/` · user prompts dir | `/autoresearch <goal>` |
| OpenCode | `~/.config/opencode/command/` | `/autoresearch <goal>` |
| Cursor | `.cursor/rules/*.mdc` | `@autoresearch <goal>` |
| Windsurf | `.windsurf/rules/` | `@autoresearch <goal>` |
| Continue | `~/.continue/commands/` | `/autoresearch <goal>` |
| Cline / Roo Code | `.github/copilot-instructions.md` | natural language |

For best results use a model with strong agentic and long-context capabilities (Claude Opus/Sonnet 4+, GPT-4.1+, Gemini 2.5 Pro).

Clone the repository once to a staging location, then symlink or copy the files into the config path of each tool:

```bash
git clone https://github.com/Muminur/autoresearch-skill-Andrej-Karpathy.git ~/autoresearch-skill
```

On Windows substitute `%USERPROFILE%\autoresearch-skill` for `~/autoresearch-skill` in the commands below.

<details>
<summary>OpenAI Codex CLI</summary>

[Codex CLI](https://github.com/openai/codex) loads custom prompts from `~/.codex/prompts/`.

```bash
mkdir -p ~/.codex/prompts
cp    ~/autoresearch-skill/SKILL.md  ~/.codex/prompts/autoresearch.md
cp -r ~/autoresearch-skill/references ~/.codex/prompts/
```

Invoke in Codex chat: `/autoresearch reduce API p95 to 200ms`.

> **Tip:** add `@file ~/.codex/prompts/autoresearch.md` to `~/.codex/AGENTS.md` to keep the rubric pre-loaded in every session.

</details>

<details>
<summary>GitHub Copilot (VS Code and JetBrains)</summary>

Copilot Chat supports **prompt files** (`*.prompt.md`) and **instructions files** (`*.instructions.md`).

**Project-scoped** (checked into the repo):
```bash
mkdir -p .github/prompts
cp    ~/autoresearch-skill/SKILL.md  .github/prompts/autoresearch.prompt.md
cp -r ~/autoresearch-skill/references .github/prompts/
```

**User-scoped** (available in every project):
| OS | Path |
|----|------|
| Windows | `%APPDATA%\Code\User\prompts\autoresearch.prompt.md` |
| macOS | `~/Library/Application Support/Code/User/prompts/autoresearch.prompt.md` |
| Linux | `~/.config/Code/User/prompts/autoresearch.prompt.md` |

Enable prompt files in VS Code `settings.json`:
```jsonc
{ "chat.promptFiles": true }
```

Invoke: `/autoresearch <goal>` in Copilot Chat.

</details>

<details>
<summary>OpenCode</summary>

[OpenCode](https://github.com/sst/opencode) keeps custom commands at `~/.config/opencode/command/`.

```bash
mkdir -p ~/.config/opencode/command
cp    ~/autoresearch-skill/SKILL.md  ~/.config/opencode/command/autoresearch.md
cp -r ~/autoresearch-skill/references ~/.config/opencode/command/
```

Invoke: `/autoresearch <goal>` in OpenCode.

</details>

<details>
<summary>Cursor</summary>

Cursor loads **rules** from `.cursor/rules/*.mdc`.

```bash
mkdir -p .cursor/rules
cp    ~/autoresearch-skill/SKILL.md  .cursor/rules/autoresearch.mdc
cp -r ~/autoresearch-skill/references .cursor/rules/
```

Prepend this frontmatter to `.cursor/rules/autoresearch.mdc`:

```markdown
---
description: Autonomous goal-directed iteration
globs:
alwaysApply: false
---
```

Invoke: `@autoresearch reduce API p95 to 200ms` in Cursor Chat (the `@rule` syntax attaches the rule to the prompt).

For a **global install** across every project, use Cursor's *Settings → Rules → User Rules* pane and paste the skill content.

</details>

<details>
<summary>Windsurf</summary>

Windsurf loads **rules/workflows** from `.windsurf/rules/`.

```bash
mkdir -p .windsurf/rules
cp    ~/autoresearch-skill/SKILL.md  .windsurf/rules/autoresearch.md
cp -r ~/autoresearch-skill/references .windsurf/rules/
```

Prepend this frontmatter:

```markdown
---
trigger: manual
description: Autonomous goal-directed iteration
---
```

Invoke: `@autoresearch reduce bundle size below 200KB` in Windsurf Chat.

For **global** scope, drop the files in `~/.windsurf/rules/` instead of the project-local path.

</details>

<details>
<summary>VS Code, Continue and other Markdown-aware chats</summary>

Any extension that respects `.github/copilot-instructions.md` (e.g. GitHub Copilot Chat, Cline, Roo Code):

```bash
mkdir -p .github
cat ~/autoresearch-skill/SKILL.md >> .github/copilot-instructions.md
```

For [Continue](https://continue.dev):

```bash
mkdir -p ~/.continue/commands
cp ~/autoresearch-skill/SKILL.md ~/.continue/commands/autoresearch.md
```

Then prompt the assistant: *"Apply the autoresearch skill to reduce p95 to 200ms"* — the full playbook is already in context.

</details>

## File structure

```
autoresearch/
├── SKILL.md                             # Entry point read by Claude Code
├── README.md                            # This file
├── CHANGELOG.md                         # What changed in each version
├── LICENSE                              # MIT
├── assets/                              # Images of this README, light and dark
├── .claude-plugin/plugin.json           # Makes Claude Code register the subcommands
├── skills/
│   ├── plan/SKILL.md                    # /autoresearch:plan command
│   └── security/SKILL.md                # /autoresearch:security command
├── aliases/
│   └── autoresearch-security/SKILL.md   # /autoresearch-security, copied at install
├── tests/test-commands.sh               # Checks that the commands register
├── .github/workflows/ci.yml             # Runs the test on every pull request
└── references/
    ├── core-principles.md               # 7 generalisable Karpathy principles
    ├── autonomous-loop-protocol.md      # Phase-by-phase loop rules
    ├── benchmark-harness.md             # Corpus + harness + regression gate
    ├── results-logging.md               # TSV schema for iteration logs
    ├── plan-workflow.md                 # /autoresearch:plan wizard
    └── security-workflow.md             # /autoresearch:security audit
```

## Contributing and tests

[Report an issue](https://github.com/Muminur/autoresearch-skill-Andrej-Karpathy/issues) or [open a pull request](https://github.com/Muminur/autoresearch-skill-Andrej-Karpathy/pulls). Run the test before you send a change:

```bash
bash tests/test-commands.sh
```

It checks that the commands register in Claude Code, that the docs match them, and that the CI template of the security audit rejects results and settings planted by a pull request. It needs bash, git, GNU timeout and the `claude` CLI, but no login. CI runs it on every pull request.

## Credits

- [Andrej Karpathy's autoresearch](https://github.com/karpathy/autoresearch): the original pattern of a single file, a single metric and iteration
- [Strix](https://github.com/usestrix/strix): AI security testing with proof-of-concept validation, an inspiration for `/autoresearch:security`
- OWASP Top 10: the vulnerability taxonomy used by the audit
- STRIDE: Microsoft's threat-modeling framework

The idea behind the design, from [`references/core-principles.md`](./references/core-principles.md):

> Autonomy scales when you constrain scope, clarify success, mechanize verification, and let agents optimize tactics while humans optimize strategy.

## License

MIT, see [LICENSE](./LICENSE).
