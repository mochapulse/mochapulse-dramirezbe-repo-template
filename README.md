# mochapulse-dramirezbe-repo-template

Agent instructions, skills and subagent roles to install into any git repository.

## Install

Run this inside the target repository (`git init` first if the folder is not one yet):

```bash
curl -fsSL https://raw.githubusercontent.com/mochapulse/mochapulse-dramirezbe-repo-template/main/installation/install.sh | bash
```

It installs the latest published release.

Then review the changes with `git status` and `git diff`, and start your agent in that repository.

Run the same command again to update. Updated template files keep their previous version as
`<file>.bak-<timestamp>`. In `AGENTS.md`, `CLAUDE.md` and `.gitignore` only the marked template block
is touched.

To install a specific release, point both the script and its downloads at the tag:

```bash
BASE=https://raw.githubusercontent.com/mochapulse/mochapulse-dramirezbe-repo-template/v0.1.3
curl -fsSL "$BASE/installation/install.sh" | TEMPLATE_BASE_URL="$BASE" bash
```

## What gets installed

| Skill | Use |
|-------|-----|
| `dramirezbe-ODD-methodology` | Plan, implement and verify a change |
| `dramirezbe-git-flow` | Branches, commits, pull requests, versions and releases |
| `dramirezbe-stack` | Preferred layout, tools, stack, logger and deployment |
| `dramirezbe-agents-orchestrator` | Turn an idea into a change with explorer, implementer and reviewer subagents |

Skills go in `.agents/skills/` and `.claude/skills/`, and the subagent roles in `.agents/roles/`. A
`VERSION` file is created if the repository has none.
