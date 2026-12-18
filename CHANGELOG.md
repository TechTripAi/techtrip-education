# Changelog

All notable changes to `techtrip-education` are documented here.
Format loosely follows [Keep a Changelog](https://keepachangelog.com/).

## [0.4.1] - 2026-12-18

### Fixed
- **`study-partner` now loads in GitHub Copilot CLI.**
  Its frontmatter carried `argument-hint`, a Claude Code key that is not part of Agent Skills.
  Copilot CLI 1.0.128 refuses to load a skill with such a key and still reports the plugin
  as installed, so only the tour was usable there. The key is removed; what the skill takes
  as an argument is in its description. Nothing else about the skill changed.

### Changed
- **The README has one short "Install and update" section, linked from the top of the page.**
  It gives the Claude Code commands, a table of install commands for GitHub Copilot CLI,
  Codex, Grok Build and the `npx skills` route for Gemini CLI and other tools, and a link
  to the catalog's install reference for updating and uninstalling. It replaces the
  separate "Install", "Other AI tools" and "Updating" sections. The README
  also says which tools run the two session hooks, and that nothing depends on them.
- **`scripts/check.sh` fails on any frontmatter key outside Agent Skills** (`name`,
  `description`, `license`, `compatibility`, `metadata`, `allowed-tools`), and runs the
  Agent Skills reference validator on the skill files as shipped. It used to strip
  `argument-hint` before validating, which is how the Copilot CLI failure went unseen.
  `docs/conventions.md`, `AGENTS.md` and `CLAUDE.md` state the rule.
- The tour, `study-orientation`, points at the new README section for the other tools.

## [0.4.0] - 2026-11-30

### Added
- **The health check runs on its own.** `overview.sh`, which every session starts with,
  runs `check-root.sh --notes` at most once in `HEALTH_CHECK_DAYS` days for a study root on
  a machine, and prints what it finds as `overview: note: health check:` lines: every FAIL
  row and every registry warning. A healthy study root gives none. It reports and changes
  nothing. `HEALTH_CHECK_DAYS` is a new key in `study.config`: default 7, `0` never on its
  own. The date of the last run is kept beside the registry in `~/.study-roots.checked`,
  never in the study root.
- `check-root.sh` has a `registry` row for every study root registered on the machine, with
  a WARN for one whose folder is not there, and prints those rows when no study root can
  be opened.
- `write-config.sh --unregister <name>` takes one study root off the machine's registry
  and changes no file in any study root. No script does this on its own.
- `study-orientation` has a section on the health check.

### Changed
- A name belongs to one study root on a machine. `write-config.sh` exits 3 and changes
  nothing when a new root, a root being registered or a root being renamed asks for a name
  registered to a different study root that is still there. Before, the second root took
  the first one's registry entry without a word. An entry whose folder is not there is
  replaced, and the script says so. Two roots that already share a name keep working:
  `--force` still updates the settings of either and leaves the registry alone.
- The "more than one study root is registered" message says which of them are not on the
  machine now.
- A study root's name is compared as text in the registry, never as a pattern.

### Updating
- Existing study roots and registries need no change, and `STUDY_FORMAT` stays 1. A
  `study.config` with no `HEALTH_CHECK_DAYS` line uses 7, so the health check starts
  running on its own at the next session; a healthy study root says nothing.
- A study root can be used by this version and an earlier one in turn. An earlier
  `write-config.sh --force` writes `study.config` without `HEALTH_CHECK_DAYS`, which puts
  the interval back to 7.

### Fixed
- A registered study root whose folder was moved, renamed or removed, or is on a drive that
  is not connected, was reported as "more than one study root is registered" when it was
  the only one, and as "no study root named" when it was named. The scripts now name the
  root, give the place the registry still has for it, and say to run
  `write-config.sh --register <directory>` on its new place. The exit code is still 2.

## [0.3.0] - 2026-11-19

### Added
- **Checkpoints.** A history of the study root's files, kept inside it, so an earlier
  version of anything can be looked at or brought back. Off until the learner says yes; the
  study partner asks once, in plain words, and records the answer in `study.config`
  (`AUTO_CHECKPOINT`). Git is the engine and the learner does not need to know it.
  - `checkpoint.sh` turns them on and off, saves one, lists them, prints a file as it was
    on a day, and brings a file, a folder or the whole root back. Bringing back saves the
    present state first and deletes nothing.
  - The study partner saves a checkpoint when it records a session.
  - They are never offered where they cannot be kept: git not installed, a study root
    inside a file-sync folder (iCloud Drive, Dropbox, OneDrive, Google Drive and others,
    recognised by folder name), or inside another git repository.
  - With no git identity set, a save uses the learner's name from `study.config`, so a
    first checkpoint cannot fail on that.
  - Nothing pushes, pulls, fetches or adds a remote.
- Claude Code session hooks (`hooks/hooks.json`). At session start, what the scripts note
  about the study root is passed to the session; at session end a checkpoint is saved if
  they are on. Both act only when the session was started inside a study root.
- `check-root.sh` has a `checkpoints` row; `overview.sh` prints an `overview: offer:` line
  while checkpoints could be kept and have not been offered, and a note when they are on
  and cannot be saved on this machine.
- `references/checkpoints.md`, `tests/checkpoints.sh`, `docs/decisions/ADR-002`.

### Not included
- Session hooks for Copilot CLI. A draft is in `incubator/copilot-hooks/` with what has to
  be confirmed on an installed copy first. Copilot CLI and every other tool save
  checkpoints through the study partner's own step when a session is recorded.

## [0.2.2] - 2026-11-19

### Added
- `record-session.sh` sets the `Last session` date in a subject's `progress.md` and a new
  `Last machine` line beside it. When a subject was last recorded on a different machine,
  `overview.sh` and `check-root.sh` say so. On a network share that is the only sign there
  is, since two machines writing one file leave no conflict copy. Ledgers without the line
  read as before.
- `STUDY_FORMAT` in `study.config`: the format of a study root's files. It is 1, and a root
  with no stamp is format 1. `overview.sh` and `check-root.sh` say when a root is in an
  older format, or in a newer one than this copy of the plugin can write.
- `check-root.sh --upgrade` brings a study root in an older format up to date. No release
  has needed a step yet, so today it only records the format.
- README "Updating": the update command for each way of installing, Copilot CLI included.
- The tour says to start a new chat for each sitting and to say "pause here" before leaving.

### Changed
- Notes about a git study root are worded for a learner who does not know git: changes not
  yet saved to the root's history, checkpoints not yet sent to other machines, files changed
  in two places and only half combined. The git term follows in brackets.
- `init-progress.sh` brings the description of an existing checkpoint into line with the
  plan when the plan rewords it. The checkpoint's status and every step row stay as they are.
- "More than one machine" says what works: anything that presents the study root as an
  ordinary folder, a network share included. A notebook application does not.

## [0.2.1] - 2026-11-18

### Fixed
- `init-progress.sh` failed on macOS (`awk: newline in string`) when a changed plan added
  more than one step, or more than one checkpoint, to an existing `progress.md`. It left an
  empty `progress.md.tmp.<pid>` beside the ledger and added nothing; the ledger itself was
  not changed. The new rows now reach awk through the environment, so any number can be
  added at once and a backslash in a title is kept as written. If the rewrite fails for
  another reason, the temporary file is removed and the script says the ledger is unchanged.

## [0.2.0] - 2026-11-16

First public release, listed in the TechTrip-AI-plugins catalog. Under test as release
candidate 1 (RC1); the README says so.

### Added
- `write-config.sh --register <directory>` adds a study root that already exists, such as
  one synced from another machine, to this machine's registry and changes no file in it.
- `overview.sh` (as `overview: note:` lines on stderr) and `check-root.sh` (as `sync` rows)
  report signs that a study root was changed in two places or holds work another machine
  cannot see: conflict copies from a sync tool, merge markers in the files the scripts
  read, and, when the study root is a git repository, an unfinished merge, changes not
  committed and commits not pushed. They report and stop nothing.
- "More than one machine" in `references/config-keys.md`.
- A new subject opens with a short bulleted list of what planning will ask for (what the
  plan is built from, the mission, what done means, an optional target date, sources), so
  the learner sees it all before the first question. Only the topic is needed to begin, and
  the list says the skill can look for sources itself.
- README: one-command install for Cursor, Codex, Gemini CLI and other tools
  (`npx skills add`), and Gemini CLI authentication with an API key.
- README opens with the education banner (`img/FellowshipOfTheAgents-Education.png`) and
  gives the catalog install; installing a clone is now under "Developing".

### Changed
- The tour skill is `study-orientation`; it was `brain-dump`. Each TechTrip plugin now names
  its own tour, so that two plugins' tours can sit in one flat skills folder. "Give me the
  study tour" reaches it in plain words.
- `check-root.sh` suggests `write-config.sh --register` for a study root that is not
  registered, in place of `--force`.

## [0.1.0] - 2026-11-12

### Added
- **study-partner**: one skill for studying a certification, a training course or any
  topic over time. Plan first: a brief with the mission and an optional target date, the
  authoritative sources, then a phased study plan of `[Learn]` and `[Apply]` steps. Works
  out the subject and the kind of help from plain language or short menus; acts as
  teacher, partner or assistant through role guidance read on demand; reads one subject's
  directory at a time.
- Everything the skill starts on its own is an offer: quizzes in easy, hard or expert mode
  with a question-by-question review, checkpoints, suggested reviews, plan changes, sources
  it found. No gates: any order, any step skipped, several lessons open, stop at any point.
- A living lesson file per step, a glossary, cheat sheets and quiz files, which together
  with the brief, sources and plan make a Markdown packet. `export-packet.sh` exports or
  refreshes it at any time; `close-subject.sh` makes a final export and archives the
  subject; `--reopen` brings it back.
- Study root layout and formats in `skills/study-partner/references/`.
- Scripts: `write-config.sh`, `new-subject.sh`, `resolve-subject.sh`, `init-progress.sh`,
  `set-step.sh`, `record-review.sh`, `open-lesson.sh`, `reviews.sh`, `overview.sh`,
  `pace.sh`, `export-packet.sh`, `close-subject.sh`, `check-root.sh`, over a shared
  `lib/resolve.sh`.
- **brain-dump**: menu-style tour. Teaches, never does.
- Agent Plugins 1.0.0 root manifest, Claude Code manifest and a development marketplace
  file; `scripts/check.sh`; tests under `tests/`; a three-OS CI matrix.
- ADR-001: the study partner's design.
