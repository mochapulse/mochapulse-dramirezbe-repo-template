# Template: stack skill

## Module architecture

The template ships agent instructions and skills. `installation/install.sh` copies them into other
repositories without overwriting anything. Skills are mirrored in `.agents/skills/` and `.claude/skills/`.

## 2026-12-01_14:22 — Add dramirezbe-stack skill
Branch: none yet (no commit requested)
Plan revision: 6
Implementation authorization: approved for revision 6

### Goal and scope

One skill that teaches an agent the preferred layout, entry points, tools, stack and logger.

Out of scope: the CodeAnvil verification kit (golden vectors, telemetry), Rust and Go, a C/C++ logger,
renaming `installation/`, an `--update` mode, changes to CodeAnvil or other repositories.

### Architectural impact

New skill, added to the installer:

```
dramirezbe-stack/
├── SKILL.md              # common rules, which reference to read
├── references/           # python.md, typescript.md, cpp.md, web.md, deploy.md
└── assets/
    ├── python/           # logger.py, runtime.py, pyproject.toml
    ├── typescript/       # logger.ts, runtime.ts, tsconfig.json
    ├── cpp/              # CMakeLists.txt, CMakePresets.json, .clangd
    └── deploy/           # compose.yaml, app.service
```

### Rules the skill will state

Confirmed by the user:

- Tools: uv, pnpm, CMake, clangd.
- Frontend: Vite + React. Backend: FastAPI.
- SQLite for projects with little data. PostgreSQL + TimescaleDB for time series.
- Docker + Compose is only a recommendation, and only for web stacks.
- A project that depends on USB, drivers or peripherals ignores Docker and runs as systemd daemons.
- The logger is CodeAnvil's `logger.py` and `logger.ts`.
- The root `VERSION` file manages the version of the whole repository, as `dramirezbe-git-flow` states.
  Manifests read it where the tool allows; any other declared version must match it:
  - Python: `dynamic = ["version"]` with `[tool.hatch.version]` reading `VERSION`. FastAPI gets it from
    the package metadata.
  - C/C++: CMake reads `VERSION`, reconfigures when it changes and generates the version header.
  - TypeScript: private packages declare no `version`; Vite injects it from `VERSION`.
  - Deploy: Compose image tags receive it from `VERSION`; no literal version in deploy files.
  - No per-subsystem versions.
- Language:
  - Code and code comments are always English: identifiers, comments, docstrings, log and error messages.
  - Documentation (README, docs, ODD plans) is English by default, in Spanish only when the user says so
    explicitly.
  - A user interface in Spanish is exempt: its visible text may be Spanish; its code and comments stay
    English.
  - Stated in `AGENTS.md` and the skill, so installed repositories get it. Existing code in another
    language is not translated unasked.
- Program home: every program keeps all its data (database, config, caches, logs, state) in
  `~/.<program>`, resolved in one place (`config/paths.py` in Python, `config/paths.ts` in TypeScript,
  one module in C/C++) and created on first run, never at import time. Code never writes
  elsewhere unless the user chooses a path. The directory is not migrated or renamed once created.
  Exception, proposed: when a program also keeps a project-local `.<program>/` folder, the global home
  is `~/.<program>-config`, as CodeAnvil does. This does not apply to a Docker deployment, where data
  lives in volumes, nor to systemd daemons, whose home is the service user's.
- Without `v*` tags, a missing `VERSION` starts at `0.0.1`. `dramirezbe-git-flow` changes from `0.1.0`,
  matching `install.sh`.

Taken from existing repositories:

- Subsystems live in `src/<package>/` with `config/`, `hal/`, `lib/` and one folder per layer
  (`hal/` only when there is hardware).
- Entry points: `__main__.py` calling `main.py:main()`; `main.ts` or `main.tsx`; `main.cpp` or `main.c`.
- Python: hatchling and pytest. TypeScript: vitest.

Proposed defaults, not yet confirmed (approving the plan accepts them):

- Rules apply to new code. In an existing repository its conventions win; nothing is migrated unasked.
- Folders: `install/` for installers, `cmd/` for deploy scripts, `daemon/` for systemd units.
- C++23 and C17, lower only when the target requires it. Ninja, presets, `build/<preset>/`,
  exported compile commands, `.clangd` pointing at the debug preset. No formatting style imposed.
- Python: ruff and strict mypy. TypeScript: strict mode, eslint and prettier.
- A mixed web and hardware project counts as hardware: no Docker for any part of it.
- The template's `logger.py` formats a copy of the record so ANSI codes do not leak to other handlers.
  Console output is unchanged.

### Plan

1. Write assets, starting from CodeAnvil's loggers.
2. Write `SKILL.md` and the references.
3. Mirror to `.claude/skills/`, list the skill in `AGENTS.md`, add every file to `install.sh`.
4. Change the initial version in both copies of `dramirezbe-git-flow`.
5. Verify.

### Task checklist

- [x] T1 — Loggers: TypeScript identical to the source. Python prints the same console line, and a second
  handler receives no ANSI codes. Verify by running both and a two-handler check.
- [x] T2 — Assets work: a temporary Python project passes `uv sync` and runs its entry point; TypeScript
  passes `tsc --noEmit`; the C++ assets configure and build with a minimal `main.cpp`;
  `docker compose config` and `systemd-analyze verify` accept the deploy files.
- [x] T3 — Skill states every rule above, and each referenced path exists.
- [x] T4 — `.agents` and `.claude` copies match (`diff -r`).
- [x] T5 — Installer against a temporary repository via `TEMPLATE_BASE_URL=file://…`: every skill file
  arrives; a second run changes nothing.
- [x] T6 — With `VERSION` set to a test value, the Python metadata, the Vite build, the CMake header and
  the resolved Compose image tag all report it; no asset holds a literal project version.
- [x] T7 — Both copies of `dramirezbe-git-flow` start at `0.0.1`, match each other and `install.sh`.
  Installed repositories keep their old copy, since the installer never overwrites.
- [x] T8 — `AGENTS.md` and the skill state the language rules, including the documentation default and
  the interface exemption; a review of every tracked file in the template finds no other language.
- [x] T9 — The skill and the three language references state the program-home rule, with a
  `paths` asset for Python and TypeScript. A temporary program run twice creates `~/.<program>` only
  on first use, leaves existing contents untouched, and honors a temporary `HOME`.

### Evidence and outstanding work

Verified in a scratch directory outside the repository:

- T1: with `FORCE_COLOR=1` the console line is colored; a second handler received no ANSI codes;
  `logger.ts` is byte-identical to CodeAnvil's. `logger.py` differs by the copied record, `UTC` instead
  of `timezone.utc`, and no `type: ignore`, so ruff and strict mypy pass on it.
- T2: `uv run` started the entry point; `tsc --noEmit` passed; CMake built with the `debug` preset using
  Ninja and clangd loaded the compile database with 0 errors; `docker compose config` resolved;
  `systemd-analyze verify` passed apart from the placeholder user `nobody`.
- T6: `VERSION=7.7.7` appeared in the Python metadata, the Vite bundle and the Compose image tag; the
  CMake binary printed 7.7.7, then 8.8.8 after the file changed. No asset holds a literal version.
- T4, T5: `.agents` and `.claude` match; the installer created 43 files in a temporary repository and
  a second run kept all 43 and created `VERSION` as `0.0.1`.
- T3, T7, T8: the skill and `AGENTS.md` state every rule, both `dramirezbe-git-flow` copies start at
  `0.0.1`, and no non-English text remains in the template.

Changes made while verifying: the `tsconfig.json` asset omits `noUncheckedIndexedAccess`, which the
unchanged `logger.ts` does not satisfy; `vite.config.ts` was added as an asset for T6.

Not verified or left out:

- The Compose Dockerfiles in `container/` are not provided, so `docker compose build` was not run.
- Ninja came from a temporary pip install, not the system; install it with the OS package manager.
- C/C++ logger, Rust, Go, `--update`, and the installed `AGENTS.md` block for repositories that already
  have it (they get the new files on a re-run but not the new line).
- T9 (revision 6): `paths.py` passes ruff and strict mypy and `paths.ts` passes `tsc --noEmit`. With a
  temporary `HOME`, importing created nothing, the first run created `~/.demo` with `db`, `cache` and
  `logs`, and a second run left an existing file intact, in both languages. The installer now ships 47
  files, identical on a second run. The C/C++ reference states the rule but has no asset.
- Nothing is committed. `VERSION` is still `0.0.1`; the `docs` or `feat(stack)` commit and pull request
  follow `dramirezbe-git-flow` when you ask for them.
