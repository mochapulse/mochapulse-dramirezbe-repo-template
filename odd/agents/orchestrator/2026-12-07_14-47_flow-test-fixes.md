# orchestrator

## Module architecture

The subagent flow is made of:

- `.agents/roles/dramirezbe-agents-{explorer,implementer,reviewer}.md`: the single source of each
  subagent's instructions, with a neutral frontmatter (`name`, `description`, `profile`,
  `isolation`).
- `.agents/skills/dramirezbe-agents-orchestrator/` (copied to `.claude/skills/`): `SKILL.md`, the
  flow the main chat follows (steps 0 to 9), and `references/<platform>.md`, how to translate the
  roles and apply the session's models on Claude Code, Codex, OpenCode and pi.
- `.agents/skills/dramirezbe-stack/`, `dramirezbe-git-flow/`, `dramirezbe-ODD-methodology/`: the
  conventions the flow relies on.
- `installation/install.sh` and `installation/gitignore.block`: deploy everything with `curl` into
  an existing repository.

## 2026-12-07_14:47 — Fixes from the first full flow test

Branch: feat/agents-orchestrator
Plan revision: 1
Implementation authorization: approved for revision 1

### Goal and scope

Fix what failed or was unclear when the whole flow ran for real on Claude Code 2.1.332: the
template was installed with `curl` into an empty repository (`/tmp/dramirezbe-flow-demo`) and an
orchestrator session built a FastAPI + SQLModel CRUD through four tasks in three waves (explorer
haiku, implementer haiku, reviewer sonnet). The flow completed: four task reviews and the final
review passed, workstations were cleaned and branches kept. The issues below came from watching it.

Out of scope: the demo application's own defects (ids above 2^63-1 return 500, SQLite id reuse,
the httpx deprecation warning), and platforms other than Claude Code, which still need their own
first run.

#### Already fixed during the test (retrospective)

| Issue | Fix | Commit |
|---|---|---|
| Agent files written mid-session were not registered (`Agent type ... not found`) because `.claude/agents/` did not exist at startup | Installer ships `.claude/agents/.gitkeep`; the skill asks for a restart and never substitutes a generic agent | 1c4d6e9 |
| Existing installs never received updated skill files | Installer updates template files with a timestamped backup and refreshes marked blocks in place | e4e7024 |
| Manual runs required by the plan wrote the real `~/.items_api` | Stack rule: development never writes the real home; `paths` honors `<PACKAGE>_HOME` | 3206bd7 |
| No criterion for when a program is mature | A published GitHub release marks it as mature | 398ba3a |

#### Open issues

| ID | Observed in the test | Where it belongs |
|---|---|---|
| F1 | The dry-run table's "platform-reported" column was filled with the model requested on the spawn call, not with the model the platform showed. | orchestrator SKILL, step 0.5 |
| F2 | Step order was unclear: the plan branch and the T1 workstation were created before the implementation explorer ran. Harmless here, but the skill reads as 4 → 5 → 6 for the whole plan. | orchestrator SKILL, steps 4–7 |
| F3 | Every commit carries `Co-Authored-By: Claude ...` although the repository history has none. The implementer's "match the trailer style" rule loses against the platform's injected attribution, and the orchestrator has no such rule. | claude-code reference; orchestrator SKILL; implementer role |
| F4 | The orchestrator ran `cd` into a skill folder and the shell stayed there; the user's next `ls` failed. The absolute-paths rule only covers subagents. | orchestrator SKILL, rules |
| F5 | The first plan used stdlib `sqlite3`; the user wanted libraries installed with uv (SQLModel + Alembic). The stack does not state that preference. | dramirezbe-stack SKILL and `references/web.md` |
| F6 | The stack contradicts itself: the assets table says to replace `<project>`/`<package>`/`<user>`, the logger rule says to copy the logger unedited. `logger.py` kept `<package>` in two docstrings and the T1 reviewer flagged it. | dramirezbe-stack SKILL |
| F7 | Task criteria named `ruff check` but not `ruff format --check`; reviewers found unformatted files outside the criteria. | orchestrator SKILL, step 2 |
| F8 | T3 returned PARTIAL because T1's `tests/conftest.py` touched the real home; the orchestrator extended T3's `Touches` and committed the plan change (3f69552) without asking. The skill does not say who may change a task's boundary. | orchestrator SKILL, steps 5 and 7 |
| F9 | The T3 reviewer reported a major defect outside the criteria (id overflow → 500) and the verdict was still PASS, so a real bug was integrated with only a note at the end. The skill does not say what to do with major findings on a PASS. | orchestrator SKILL, step 8 |
| F10 | A local MCP server creates an empty `lancedb/` in the repository root at session start (and another tool creates `.atl/`); both showed up as untracked. | `installation/gitignore.block` |
| F11 | `git fetch` has nothing to compare when the repository has no remote; the orchestrator handled it, but the skill and git-flow assume a remote. | orchestrator SKILL, step 6 |
| F12 | Subagents launched from a session opened in another project inherited that project's `CLAUDE.md`/`AGENTS.md` (seen in the first, cross-repository test). | claude-code reference |

### Architectural impact

No new components. Text changes to the orchestrator skill (both copies), its Claude Code
reference, the implementer role, the stack skill (both copies) and the installer's gitignore block.
The flow's steps and interfaces stay the same; two decision points are made explicit (boundary
changes and major findings on a PASS).

### Plan

1. T1–T4 edit separate files and run in parallel.
2. T5 repeats the full flow test from a fresh `curl` install of the branch and checks that none of
   the open issues reappears.

Proposed decisions (change them before approving if you disagree):

- F3: on Claude Code, set the attribution in `.claude/settings.json` so commits follow the
  repository history; the exact setting name is verified against the current docs during T2. The
  orchestrator and the implementer follow the history's trailer style.
- F5: in the web stack, SQLite access goes through SQLModel with Alembic migrations, installed with
  uv; prefer a maintained library installed with uv over hand-written stdlib code when one is the
  usual choice, and ask when the choice matters.
- F6: placeholders are always replaced; no other edits to copied assets.
- F8: the orchestrator may extend a task's `Touches` without asking only when no task in flight
  touches the added paths and scope and criteria do not change; it records the change in the plan
  and tells the user. Anything else goes back to the user.
- F9: the verdict stays the reviewer's. Before integrating a PASS that has major findings, the
  orchestrator shows them to the user, who chooses between a follow-up task now, a task in a later
  revision, or accepting them as known issues recorded in the plan.
- F10: the template's gitignore block also ignores `.atl/` and `lancedb/`.

### Task checklist

- [x] T1 — Orchestrator skill. In both copies of `SKILL.md`: F1 (the platform-reported column is
  filled only from what the platform shows, never from the requested value), F2 (per-wave cycle:
  implementation exploration → workstations → implementers), F3 (the orchestrator's own commits
  follow the history's trailer style), F4 (absolute paths for the orchestrator too), F7 (task
  criteria always include the stack's full standard checks, including the format check), F8 and
  F9 (decisions above), F11 (without a remote, use local `main` and say so).
  Criterion: each of F1, F2, F3, F4, F7, F8, F9 and F11 maps to a specific sentence in the skill;
  the two copies are identical (`diff -r`).
  Depends on: none
  Touches: .agents/skills/dramirezbe-agents-orchestrator/SKILL.md,
  .claude/skills/dramirezbe-agents-orchestrator/SKILL.md
- [x] T2 — Claude Code reference and implementer role. F3: the verified attribution setting as an
  optional prerequisite in `references/claude-code.md`, and the implementer's trailer rule stating
  that repository history wins over platform defaults; F1: where the subagent's model is shown;
  F12: launch the orchestrator from the repository it works on, never from another project.
  Criterion: the setting name and its effect are confirmed against the current Claude Code docs
  (URL and date in the reference); the two reference copies are identical.
  Depends on: none
  Touches: .agents/skills/dramirezbe-agents-orchestrator/references/claude-code.md,
  .claude/skills/dramirezbe-agents-orchestrator/references/claude-code.md,
  .agents/roles/dramirezbe-agents-implementer.md
- [x] T3 — Stack skill. F5 and F6 as decided above.
  Criterion: `SKILL.md` and `references/web.md` state the library preference and the SQLite
  default; the placeholder rule has no contradiction left (search for "unedited" / "unchanged");
  the two copies are identical.
  Depends on: none
  Touches: .agents/skills/dramirezbe-stack/, .claude/skills/dramirezbe-stack/
- [x] T4 — Installer gitignore block. F10.
  Criterion: a fresh install into an empty repository ignores `.atl/` and `lancedb/`
  (`git status --ignored`); re-running the installer reports the block as refreshed once, then kept.
  Depends on: none
  Touches: installation/gitignore.block
- [ ] T5 — Repeat the full flow test. Install the pushed branch with `curl` into a new empty
  repository, run the orchestrator on Claude Code with a small idea of two or three tasks, and
  compare against this table.
  Criterion: agents register without a restart; the dry-run table's model column comes from the
  platform; commits follow the repository's trailer style; no run writes the real program home;
  criteria include the format check; any boundary change or major finding reaches the user before
  integration; F1–F12 do not reappear.
  Depends on: T1, T2, T3, T4
  Touches: none in this repository (a scratch repository under /tmp)

### Evidence and outstanding work

2026-12-10, T1–T4 implemented in the working tree.

| Task | Evidence |
|---|---|
| T1 | F1: step 0.5, "Fill the `Platform-reported` column only with...". F2: diagram, per-wave note, steps 4 and 5 swapped. F3 and F4: two new items under Rules. F7: step 2, "Every code task's criterion includes...". F8: step 7, "Changing a task's boundary". F9: step 8, "Major findings on a `PASS`". F11: step 6.1. `diff -r` of both skill copies: identical. |
| T2 | `attribution` setting and subagent `CLAUDE.md` loading checked against code.claude.com/docs (`settings-reference`, `sub-agents`) on 2026-12-10; URLs and date are in the reference. F1, F3, F12 covered; implementer trailer rule updated. Reference copies identical. |
| T3 | Library preference and SQLModel + Alembic default in `SKILL.md` and `references/web.md`. Search for "unedited" / "unchanged" / "without edits": the only remaining rule excepts placeholders; the `logger.ts` header was fixed too. `diff -r`: identical. |
| T4 | Installer run with `TEMPLATE_BASE_URL=file://` in scratch repositories: fresh install ignores `.atl/` and `lancedb/`; upgrading from the previous version reports the block as refreshed, a second run as kept. |

Added on user request (2026-12-10): on Claude Code the orchestrator suggests removing the commit
attribution and, if the user agrees, writes the setting and asks for a restart (step 0.4 and the
Claude Code reference).

Outstanding: T5. It needs this branch committed and pushed, then an interactive orchestrator session
in a new repository.

Earlier test evidence: `/tmp/dramirezbe-flow-demo` (branch `feat/items-crud`, plan
`odd/items-api/crud/2026-12-07_14-27_items-crud.md` with its evidence table).
