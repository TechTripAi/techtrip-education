# study.config

One file at the top of a study root. Plain `KEY='value'` lines, sourceable by `sh`. Written
by `write-config.sh`; edit it by hand or re-run that script with `--force`. Never put a
secret in it: AI tools read this file.

| Key | Meaning | Default |
|---|---|---|
| `STUDY_NAME` | Name of this study root. Qualifies subject references as `<name>:<subject>` from any directory. Lowercase, hyphens. | the directory's name |
| `SUBJECTS_DIR` | Where active subject directories live. Relative to the study root unless absolute. | `subjects` |
| `LEARNER_NAME` | Optional. What the study partner calls the learner. | empty |
| `REVIEW_INTERVALS` | Days until a step is next suggested for review, as it moves up a level after each review that goes well. After the last level no further review is suggested. | `1 3 7 14 30` |
| `HEALTH_CHECK_DAYS` | The health check runs on its own at most once in this many days for this study root on each machine, and only reports. `0`: never on its own. See "The health check". | `7` |
| `STUDY_FORMAT` | The format of this study root's files, a whole number. Written by the scripts; not a key to set. A file without it is format 1. | `1` |
| `AUTO_CHECKPOINT` | Checkpoints: `1` on, `0` the learner said no, absent never asked. Set by `checkpoint.sh --enable` and `--disable`; see `checkpoints.md`. | absent |

Unknown keys are ignored by the scripts.

## Format and upgrades

`STUDY_FORMAT` goes up only when a release changes a file format so that older scripts
could not read it. The current format is 1, and every release so far reads the files of the
ones before it.

| The study root is | What the scripts say | What to do |
|---|---|---|
| In an older format | A note from `overview.sh`; a `format` WARN row from `check-root.sh` | `check-root.sh --upgrade`. It says what it changes, copies aside any file it rewrites, deletes nothing, and can be run again. |
| In a newer format than this copy of the plugin | The same note and row, saying to update the plugin | Update the plugin on this machine (README, "Updating"). Nothing is refused meanwhile. |

## The registry

`write-config.sh` also records `STUDY_NAME=/absolute/path/study.config` in the per-user
registry `~/.study-roots` (or `$STUDY_ROOTS`). It lets a subject be found from any
directory. It is a convenience only: a script run from inside the study root finds
`study.config` by walking up, and when exactly one root is registered it is used without
being named.

The registry holds absolute paths, so it belongs to one machine and is never synced.
`write-config.sh --register <directory>` adds a study root that already exists to this
machine's registry and changes no file in it. `write-config.sh --unregister <name>` takes
one off, by its exact name. It changes no file in any study root, and `--register` puts the
root back.

A name belongs to one study root on a machine, because the name is how a root is found
from outside its folder. `write-config.sh` exits 3 and changes nothing when a new root, a
root being registered or a root being renamed asks for a name that is registered to a
different study root that is still there. Pass `STUDY_NAME=<another name>`, with `--force`
when the folder already has a `study.config`.

Two study roots that already share a name both keep working. The one the registry does not
point at is found from inside its folder only, `check-root.sh` gives it a `registry` WARN
row, and `write-config.sh <directory> KEY=value --force` still updates its settings without
touching the registry. Giving it another name registers it.

A registered study root whose folder is not where the registry has it is reported and is
never removed by a script. A folder that was moved, a drive that is not connected and a
folder that was deleted look the same from here, so the learner decides:

| The folder | What to do |
|---|---|
| Was moved or renamed | `write-config.sh --register <directory>` on its new place. The entry under the same name is replaced. |
| Is on a drive or a shared folder that is not connected | Connect it. Nothing else is needed. |
| Is gone, or is no longer used on this machine | `write-config.sh --unregister <name>`. |

Where it is reported:

| When | What the scripts say |
|---|---|
| It is the only registered root, or it was named | Exit 2: the root's name, the place the registry has for it, and that its `study.config` is not there now. |
| Several roots are registered, none was named, and the script was run outside a study root | Exit 2: "more than one study root is registered", the names, and which of them are not on this machine now. |
| `check-root.sh`, and the health check on its own | A `registry: <name>` WARN row. |

## The health check

`check-root.sh` checks a study root and this machine's registry and prints one PASS, WARN
or FAIL row per check. It reports and changes nothing. Run it at any time.

It also runs on its own. `overview.sh`, which every session starts with, runs
`check-root.sh --notes` at most once in `HEALTH_CHECK_DAYS` days for a study root on a
machine, and prints what that finds as `overview: note: health check:` lines on stderr:

- every FAIL row: a plan with no steps that parse or with a step number used twice, a
  target date that is not a date, a missing subjects directory, a `REVIEW_INTERVALS` that
  is not a list of days, a missing tool;
- every registry warning: this study root is not registered on this machine, its name is
  registered to another place, or another registered study root is not there now.

A healthy study root gives no line. What `overview.sh` says in every session is not said
again: the signs under "More than one machine", the format, and checkpoints that cannot be
saved. The lines are information. Nothing is refused, changed or removed because of them.

| To | Do |
|---|---|
| Run the check now | `check-root.sh` |
| Change how often it runs on its own | `write-config.sh <directory> HEALTH_CHECK_DAYS=<days> --force` |
| Stop it running on its own | The same, with `HEALTH_CHECK_DAYS=0`. `check-root.sh` still runs when asked. |

The date of the last run is kept in `~/.study-roots.checked` (the registry's path with
`.checked` added), one line per study root. It is about one machine, so it is never
written in the study root and is never synced. Without that file the check runs again.

## More than one machine

A study root can be used from several machines by any tool that presents it as an ordinary
folder of files: a private git repository, a file-sync service, or a network share. A
notebook application that keeps pages inside its own notebook is not a folder and will not
do; an exported packet can be read there. Everything in a study root is plain text with
relative paths, so the folder may sit at a different path on each machine. Keep
`SUBJECTS_DIR` relative; an absolute value is right on one machine only.

| Step | How |
|---|---|
| Once per machine | Sync the folder there, then `write-config.sh --register <directory>`. |
| Before a session | Bring the folder up to date (for git, pull; a sync service or a share does this itself). |
| After a session | Send the changes (for git, commit and push). The scripts never push or pull; with checkpoints on (`checkpoints.md`) they commit. |

Nothing locks a subject, so the rule is one machine at a time per subject. Different
subjects on different machines do not collide: only `overview.md` is shared, and it is
rebuilt by `overview.sh`. When the same subject was changed in two places, the file that
collides is usually `progress.md`.

`overview.sh` and `check-root.sh` report the signs, and stop nothing:

| Sign | Reported as | What to do |
|---|---|---|
| A conflict copy from a sync tool (`*.sync-conflict-*`, `*conflicted copy*`, `<name> 2.md`), outside `materials/` and `packets/` | note, WARN | Compare it with the original, keep what is right, move the copy out of the study root. |
| Merge markers in `brief.md`, `plan.md`, `progress.md`, `sources.md`, `glossary.md` or `overview.md` | note, FAIL | Resolve them. In `progress.md` keep the row with the later `Last worked` date for each step, and keep every session entry. |
| A subject's last session was recorded on a different machine (`Last machine` in its `progress.md`) | note, WARN | Check the folder is up to date here, then carry on. The note goes once a session is recorded on this machine. On a network share this is the only sign there is: two machines writing one file leave no copy behind, and the later save wins. |
| The study root is a git repository with an unfinished merge, changes not committed, or commits not pushed | note, WARN | Finish the merge; commit and push when the session is over. |

Keep a study root in a file-sync folder or give it checkpoints, not both: a history kept
inside a folder that a sync service copies about can be damaged by it, so
`checkpoint.sh --enable` refuses there. On a network share checkpoints work, more slowly.

`overview.md` and `packets/` are generated. A conflict in either is settled by running
`overview.sh` or `export-packet.sh` again.

## Layout of a study root

```
<study root>/
  study.config
  overview.md              rebuilt by overview.sh; see overview-format.md
  subjects/                active subjects
    <subject>/
      brief.md             see brief-format.md
      sources.md           see sources-format.md
      plan.md              see plan-format.md
      lessons/             one file per step; see lesson-format.md
      glossary.md          terms, used the same way in every lesson
      sheets/              cheat sheets
      quizzes/             see quiz-format.md
      materials/           files the learner supplied: a syllabus, an exam guide, slides
      progress.md          working state; see progress-format.md
  packets/<subject>/       the exported packet; see packet-format.md
  .git/, .gitignore        only when checkpoints are on; see checkpoints.md
  archive/                 closed subjects, moved here whole, with index.md
```

All state is plain text under the study root. Nothing needed to resume lives anywhere else.
Each subject is independent: nothing in one subject refers to another.
