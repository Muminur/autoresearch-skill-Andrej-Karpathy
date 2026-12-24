---
description: Autonomous security audit with a STRIDE threat model, OWASP Top 10 sweep and red-team personas. Use when the user says "security audit", "threat model", "OWASP", "STRIDE", "find vulnerabilities" or "red-team".
argument-hint: "[--iterations N] [--diff] [--fix] [--fail-on critical|high|medium]"
allowed-tools: Read(${CLAUDE_PLUGIN_ROOT}/references/**), Read(/${CLAUDE_PLUGIN_ROOT}/references/**)
---

# /autoresearch:security

Arguments: $ARGUMENTS

Read `${CLAUDE_PLUGIN_ROOT}/references/security-workflow.md` fully, then follow it with the arguments above.

If that file cannot be read, try `${CLAUDE_SKILL_DIR}/../../references/security-workflow.md`. If neither can be read, stop and report the path and the error. Never improvise an audit without the workflow.
