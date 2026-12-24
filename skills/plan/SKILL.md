---
description: Interactive wizard that turns a goal into a validated autoresearch configuration (Scope, Metric, Direction, Verify). Use when the user says "help me set up autoresearch", "plan an autoresearch run" or "what should my metric be".
argument-hint: "[goal]"
allowed-tools: Read(${CLAUDE_PLUGIN_ROOT}/references/**), Read(/${CLAUDE_PLUGIN_ROOT}/references/**)
---

# /autoresearch:plan

Arguments: $ARGUMENTS

Read `${CLAUDE_PLUGIN_ROOT}/references/plan-workflow.md` fully, then follow it. The arguments above are the goal; if they are empty, start by asking for one.

If that file cannot be read, try `${CLAUDE_SKILL_DIR}/../../references/plan-workflow.md`. If neither can be read, stop and report the path and the error. Never improvise the wizard without the workflow.
