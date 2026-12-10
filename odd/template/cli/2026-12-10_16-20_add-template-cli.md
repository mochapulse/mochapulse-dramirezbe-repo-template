# cli

## Module architecture

A small command line program, `drbe`, that installs and updates this template in a repository.

- `src/drbe/main.py`: command definitions and routing.
- `src/drbe/lib/release.py`: finds the latest GitHub release and downloads its installer.
- `src/drbe/lib/repo.py`: checks the target repository and reads the installed template version.
- `src/drbe/config/`: logger from the stack skill.
- `installation/install.sh`: stays the only code that writes template files. The CLI runs it.

## 2026-12-10_16:20 — Add the template CLI

Branch: feat/template-cli
Plan revision: 1
Implementation authorization: pending

### Goal and scope

| Command | Behavior |
|---|---|
| `drbe init` | In the current folder: run `git init -b main` if it is not a repository, then install the latest release. If the template is already installed, say so and point to `update`. |
| `drbe update`, `drbe upgrade` | Two names for one command. Update the repository's template files to the latest release. Do nothing when it is already current. |
| `drbe --version`, `drbe -v` | Print the CLI version and, inside a repository with the template, the installed template version. |

Out of scope: the CLI updating itself (`uv tool upgrade drbe` does it), publishing to PyPI, choosing
which skills to install, uninstalling, and committing in the target repository.

### Architectural impact

New Python subsystem in this repository, following dramirezbe-stack (uv, Typer, pytest, ruff, strict
mypy, version read from `VERSION`). The installer gains one duty: record the installed template
version in `.agents/dramirezbe-template.version`. The `curl` installation keeps working.

The CLI stores no data of its own, so it creates no `~/.drbe`.

### Plan

1. T1 records the installed version, which T3 needs.
2. T2 creates the package; T3 adds the commands on top of it.
3. T4 documents it. Release as 0.2.0.

Proposed decisions (change them before approving if you disagree):

- Command name: `drbe`.
- Python with Typer, installed with
  `uv tool install git+https://github.com/mochapulse/mochapulse-dramirezbe-repo-template`.
- The CLI runs the release's `install.sh` instead of reimplementing the copy, backup and marked
  block logic, so `curl` and the CLI cannot behave differently. It therefore needs `bash`, `curl`
  and `git`.
- `init` does not commit and does not set the git identity; it warns when the identity is missing.

### Task checklist

- [ ] T1 — The installer writes the template version it installed to
  `.agents/dramirezbe-template.version`.
  Criterion: installing from `TEMPLATE_BASE_URL=file://...` into an empty repository creates the file
  with the content of the template's `VERSION`; the repository's own `VERSION` is not overwritten.
  Depends on: none
  Touches: installation/install.sh
- [ ] T2 — Python package with `--version` and `-v`.
  Criterion: `uv run drbe -v` and `uv run drbe --version` print the version in `VERSION`; `pytest`,
  `ruff check`, `ruff format --check` and `mypy` pass.
  Depends on: none
  Touches: pyproject.toml, uv.lock, src/drbe/, tests/, .gitignore
- [ ] T3 — `init`, `update` and `upgrade`.
  Criterion: tests with a local template (no network) cover: init in an empty folder, init when
  already installed, update from an older version with a backup of a changed file, update when
  current, `upgrade` behaving like `update`, and update outside a repository failing with a clear
  message; the same checks as T2 pass.
  Depends on: T1, T2
  Touches: src/drbe/, tests/
- [ ] T4 — README section for the CLI.
  Criterion: following it on a clean `uv tool install` of the branch, `drbe init` installs the latest
  release into an empty folder.
  Depends on: T3
  Touches: README.md

### Evidence and outstanding work

Not started.
