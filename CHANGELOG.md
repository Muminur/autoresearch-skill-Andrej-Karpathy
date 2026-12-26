# Changelog

The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/). Dates are those on which a version reached the `main` branch.

## [1.0.5] - 2026-12-26

### Added

- `/autoresearch:security` and `/autoresearch:plan` are now registered as commands in Claude Code. Before, only `/autoresearch` was.
- `/autoresearch-security`, an optional alias of the security audit that is copied at install.
- `--iterations N` runs a fixed number of iterations, for `/autoresearch` and for the audit.
- `tests/test-commands.sh` checks the commands, the docs and the CI template. GitHub Actions runs it on every pull request.

### Changed

- The docs use `--iterations N` to limit a run, no longer `/loop`, which takes a time interval and not a count.
- `--fail-on` writes the result of the audit to `gate-result.txt` in the folder of the run. The docs had promised a failing exit code, which a prompt cannot set for `claude -p`.
- The README is restructured, with the install steps and commands first.

### Fixed

- The CI template of the audit installed the skill from another repository. It now loads this one, and fails unless the current run wrote a passing result.

### Security

- In the CI template, a pull request can no longer run its own hooks or MCP servers in the audit step, which holds the API key. That step loads no settings from the checkout and has no shell.
- The template ignores audit results committed by the pull request.

## [1.0.4] - 2026-04-19

Initial release.

- `/autoresearch` turns a goal into a benchmark harness, a baseline and a loop with a regression gate.
- Workflows for planning a run and for a security audit, in `references/`.
- Install recipes for other AI coding assistants in the README.

[1.0.5]: https://github.com/Muminur/autoresearch-skill-Andrej-Karpathy/compare/760eeaa...540f2a0
[1.0.4]: https://github.com/Muminur/autoresearch-skill-Andrej-Karpathy/tree/760eeaa
