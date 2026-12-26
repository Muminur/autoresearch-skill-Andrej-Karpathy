---
name: autoresearch-security
description: Other name for /autoresearch:security. Use only when the user types /autoresearch-security.
argument-hint: "[--iterations N] [--diff] [--fix] [--fail-on critical|high|medium]"
allowed-tools: Skill(autoresearch:security)
---

# /autoresearch-security

Call the Skill tool with skill `autoresearch:security` and args `$ARGUMENTS`, and do what it says.

If that skill is not available, print these steps and stop. Do not run an audit without it.

```bash
git -C "$HOME/.claude/skills/autoresearch" pull
# Only if that folder does not exist:
git clone https://github.com/Muminur/autoresearch-skill-Andrej-Karpathy.git "$HOME/.claude/skills/autoresearch"
```

Then start a new Claude Code session.
