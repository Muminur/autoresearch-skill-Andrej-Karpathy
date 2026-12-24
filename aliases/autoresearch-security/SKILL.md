---
name: autoresearch-security
description: Other name for /autoresearch:security. Use only when the user types /autoresearch-security.
argument-hint: "[--iterations N] [--diff] [--fix] [--fail-on critical|high|medium]"
---

# /autoresearch-security

Call the Skill tool with skill `autoresearch:security` and args `$ARGUMENTS`, and do what it says.

If that skill is not available, print this install step and stop. Do not run an audit without it.

```bash
git clone https://github.com/Muminur/autoresearch-skill-Andrej-Karpathy.git ~/.claude/skills/autoresearch
```

Then start a new Claude Code session.
