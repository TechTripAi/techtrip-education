#!/usr/bin/env bash
# End-to-end test of the study-partner scripts on a scratch study root with two subjects.
# Builds everything under a fresh mktemp directory with its own registry, so the real
# ~/.study-roots is never touched. Deletes nothing; the OS temp cleaner owns the directory.
# Exit 0 when every assertion holds.
set -eu
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
S="$HERE/../skills/study-partner/scripts"
T="$(mktemp -d "${TMPDIR:-/tmp}/tted-test.XXXXXX")"
T="$(cd "$T" && pwd)"
export STUDY_ROOTS="$T/registry" STUDY_TODAY=2026-11-13 STUDY_MACHINE=desk.example.org
unset STUDY_CONFIG 2>/dev/null || true
R="$T/root"
fails=0
pass() { printf 'ok    %s\n' "$1"; }
bad()  { printf 'FAIL  %s\n' "$1"; fails=$((fails + 1)); }
is()   { if [ "$2" = "$3" ]; then pass "$1"; else bad "$1: expected '$3', got '$2'"; fi; }
has()  { if printf '%s' "$2" | grep -qF -- "$3"; then pass "$1"; else bad "$1: '$3' not found"; fi; }
hasnt(){ if printf '%s' "$2" | grep -qF -- "$3"; then bad "$1: '$3' should not appear"; else pass "$1"; fi; }
code() { set +e; "$@" >/dev/null 2>&1; c=$?; set -e; printf '%s' "$c"; }
exists() { if [ -e "$2" ]; then pass "$1"; else bad "$1: $2 missing"; fi; }
absent() { if [ -e "$2" ]; then bad "$1: $2 should not exist"; else pass "$1"; fi; }

cd "$T"

# --- no study root yet
is "overview with no root exits 2" "$(code bash "$S/overview.sh" --stdout)" 2

# --- set up a root and two subjects
bash "$S/write-config.sh" "$R" STUDY_NAME=Me LEARNER_NAME=Learner >/dev/null
exists "study.config written" "$R/study.config"
has "root registered by kebab name" "$(cat "$STUDY_ROOTS")" "me=$R/study.config"
is "write-config refuses to overwrite" "$(code bash "$S/write-config.sh" "$R")" 3
bash "$S/write-config.sh" "$R" REVIEW_INTERVALS="2 5" --force >/dev/null
has "--force keeps other keys" "$(cat "$R/study.config")" "LEARNER_NAME='Learner'"
has "--force updates the given key" "$(cat "$R/study.config")" "REVIEW_INTERVALS='2 5'"
has "a new root records its format" "$(cat "$R/study.config")" "STUDY_FORMAT='1'"
bash "$S/write-config.sh" "$R" REVIEW_INTERVALS="1 3 7 14 30" --force >/dev/null

bash "$S/new-subject.sh" "AWS Solutions Architect" --slug aws-sa --kind certification --target 2027-01-15 >/dev/null
bash "$S/new-subject.sh" "Rust Programming" --slug rust >/dev/null
A="$R/subjects/aws-sa"
for d in brief.md sources.md glossary.md lessons sheets quizzes materials; do exists "new subject has $d" "$A/$d"; done
has "target date recorded" "$(cat "$A/brief.md")" "**Target date:** 2027-01-15"
has "open-ended by default" "$(cat "$R/subjects/rust/brief.md")" "**Target date:** none"
is "new-subject refuses an existing subject" "$(code bash "$S/new-subject.sh" "AWS" --slug aws-sa)" 3
is "new-subject rejects a bad target date" "$(code bash "$S/new-subject.sh" "Bad" --target tomorrow)" 1

# --- resolving a subject
is "resolve by directory name" "$(bash "$S/resolve-subject.sh" aws-sa)" "$A"
is "resolve by title fragment" "$(bash "$S/resolve-subject.sh" architect)" "$A"
is "resolve with root prefix" "$(bash "$S/resolve-subject.sh" me:rust)" "$R/subjects/rust"
is "resolve returns one directory only" "$(bash "$S/resolve-subject.sh" rust | wc -l | tr -d ' ')" 1
is "ambiguous reference exits 4" "$(code bash "$S/resolve-subject.sh" r)" 4
is "unknown subject exits 2" "$(code bash "$S/resolve-subject.sh" basket-weaving)" 2
is "no subject named exits 5" "$(code bash "$S/resolve-subject.sh")" 5

# --- the plan and the ledger
cat > "$A/plan.md" <<'PLAN'
# AWS Solutions Architect: study plan

**Status:** ready (updated 2026-11-13)
**Source:** brief.md

## Phase A: Core services

1. **[Learn] Compute options.** EC2, Lambda, containers. Sources: S1, S3.
   Done when: you can choose between them for a given workload and say why.
2. **[Apply] Launch and size an instance.** Hands-on. Sources: S2.
   Done when: you have launched, resized and terminated an instance.

Checkpoint A: quiz on steps 1 to 2.

## Phase B: Networking. Builds on Phase A.

3. **[Learn] VPC basics.** Subnets and routing. Sources: S1.
   Done when: you can sketch a two-tier VPC.
PLAN
printf '# Rust: study plan\r\n\r\n## Phase A: Basics\r\n\r\n1. **[Learn] Ownership.** Sources: S1.\r\n   Done when: you can explain a move.\r\n' > "$R/subjects/rust/plan.md"

dry="$(bash "$S/init-progress.sh" aws-sa --dry-run 2>/dev/null)"
has "dry run lists a Learn step" "$dry" "| A1 | A | Learn | Compute options | pending | 0 | - | - | |"
has "dry run lists an Apply step" "$dry" "| A2 | A | Apply | Launch and size an instance | pending | 0 | - | - | |"
has "dry run lists a step in phase B" "$dry" "| B3 | B | Learn | VPC basics | pending | 0 | - | - | |"
has "dry run lists the checkpoint" "$dry" "| CP-A | quiz on steps 1 to 2. | pending |"
absent "dry run writes nothing" "$A/progress.md"
bash "$S/init-progress.sh" aws-sa >/dev/null
bash "$S/init-progress.sh" rust >/dev/null
has "CRLF plan parses" "$(cat "$R/subjects/rust/progress.md")" "| A1 | A | Learn | Ownership | pending | 0 | - | - | |"
is "init-progress is idempotent" "$(bash "$S/init-progress.sh" aws-sa | grep -c 'already has every step')" 1

# --- lessons
L="$(bash "$S/open-lesson.sh" aws a1)"
is "lesson file is named for the step" "$L" "$A/lessons/A1-compute-options.md"
lesson="$(cat "$L")"
has "lesson header carries Done when" "$lesson" "**Done when:** you can choose between them for a given workload and say why."
has "lesson header carries sources" "$lesson" "**Sources:** S1, S3"
has "lesson starts unstarted" "$lesson" "**Stopped at:** not started"
has "opening a lesson marks the step in progress" "$(cat "$A/progress.md")" "| A1 | A | Learn | Compute options | in progress | 0 | 2026-11-13 | - |"
printf '\n## My own heading\n\ntext\n' >> "$L"
bash "$S/open-lesson.sh" aws-sa A1 >/dev/null
has "an existing lesson is never changed" "$(cat "$L")" "## My own heading"
bash "$S/open-lesson.sh" aws-sa B3 >/dev/null
is "several lessons can be in progress" "$(grep -c '| in progress |' "$A/progress.md")" 2
is "unknown step exits 1" "$(code bash "$S/open-lesson.sh" aws-sa Z9)" 1

# --- step and checkpoint status
has "a step closes on request" "$(bash "$S/set-step.sh" aws-sa A1 done)" "A1  Compute options: done"
has "a skip records its reason" "$(bash "$S/set-step.sh" aws-sa a2 skipped --note "already do this at work")" "skipped (already do this at work)"
has "a checkpoint can be declined" "$(bash "$S/set-step.sh" aws-sa CP-A skipped)" "CP-A: skipped 2026-11-13"
is "an unknown status is refused" "$(code bash "$S/set-step.sh" aws-sa A1 finished)" 1
is "an unknown step is refused" "$(code bash "$S/set-step.sh" aws-sa Z9 done)" 1

# --- review suggestions
has "pass moves up a level" "$(bash "$S/record-review.sh" aws-sa A1 pass)" "level 1, next suggested review 2026-11-14"
has "second pass uses the next gap" "$(bash "$S/record-review.sh" aws-sa A1 pass)" "level 2, next suggested review 2026-11-16"
has "fail drops to level 1" "$(bash "$S/record-review.sh" aws-sa A1 fail --date 2026-11-10)" "level 1, next suggested review 2026-11-11"
has "a review never changes status" "$(cat "$A/progress.md")" "| A1 | A | Learn | Compute options | done | 1 | 2026-11-10 | 2026-11-11 |"
for i in 1 2 3 4 5; do bash "$S/record-review.sh" rust A1 pass >/dev/null; done
has "after the last level nothing more is suggested" "$(bash "$S/record-review.sh" rust A1 pass)" "level 5, next suggested review -"
has "month rollover" "$(bash "$S/record-review.sh" aws-sa B3 fail --date 2026-12-31)" "next suggested review 2027-01-01"
bash "$S/record-review.sh" aws-sa B3 pass >/dev/null

rev="$(bash "$S/reviews.sh")"
has "reviews lists the suggested step" "$rev" "Compute options"
hasnt "reviews omits a step suggested for later" "$rev" "VPC basics"
has "reviews summarises each subject" "$rev" "aws-sa                 1 suggested, 1 in progress, 1 done of 3 steps"
hasnt "reviews for one subject omits the other" "$(bash "$S/reviews.sh" --subject rust)" "aws-sa"

# --- pace and overview
pace="$(bash "$S/pace.sh" aws-sa)"
has "pace shows the target date" "$pace" "Target date: 2027-01-15."
has "pace counts remaining steps" "$pace" "1 of 3 steps remaining."
has "pace gives a rate" "$pace" "63 days left"
has "no target date is open-ended" "$(bash "$S/pace.sh" rust)" "Target date: none (open-ended)."
late="$(bash "$S/pace.sh" aws-sa --date 2027-03-01)"
has "a passed date is a plain fact" "$late" "Target date: 2027-01-15."
hasnt "a passed date gives no rate" "$late" "days left"
has "pace before a plan exists" "$(bash "$S/pace.sh" --steps 40 --target 2027-01-15)" "about 5 steps a week"

ov="$(bash "$S/overview.sh" --stdout)"
has "overview shows status only for a planned subject" "$ov" "| aws-sa | AWS Solutions Architect | active | 1 of 3 | 1 | 1 | 2027-01-15 | - |"
has "overview shows an open-ended subject" "$ov" "| rust | Rust Programming | active | 0 of 1 | 0 | 0 | none | - |"
absent "--stdout writes nothing" "$R/overview.md"
bash "$S/overview.sh" >/dev/null
exists "overview.md written" "$R/overview.md"

# --- the plan changes
printf '\n4. **[Apply] Build a VPC.** Sources: S1.\n   Done when: you have built one.\n\nCheckpoint B: quiz on steps 3 to 4.\n' >> "$A/plan.md"
bash "$S/init-progress.sh" aws-sa >/dev/null
prog="$(cat "$A/progress.md")"
has "new step added to the ledger" "$prog" "| B4 | B | Apply | Build a VPC | pending | 0 | - | - | |"
has "new checkpoint added" "$prog" "| CP-B | quiz on steps 3 to 4. | pending |"
has "existing rows untouched" "$prog" "| A2 | A | Apply | Launch and size an instance | skipped | 0 | 2026-11-13 | - | already do this at work |"
has "sessions heading survives" "$prog" "## Sessions"
# several new rows at once: BSD awk (macOS) rejects a newline in a -v value
printf '\n## Phase C: Storage\n\n5. **[Learn] Object storage.** Sources: S1.\n   Done when: you can say when to use it.\n6. **[Learn] Block storage \\ volumes.** Sources: S1.\n   Done when: you can size one.\n7. **[Apply] Pick a storage class.** Sources: S1.\n   Done when: you have picked one.\n\nCheckpoint C: quiz on steps 5 to 7.\nCheckpoint D: mixed review.\n' >> "$A/plan.md"
is "several new steps at once are added" "$(code bash "$S/init-progress.sh" aws-sa)" 0
prog="$(cat "$A/progress.md")"
has "first of several new steps" "$prog" "| C5 | C | Learn | Object storage | pending | 0 | - | - | |"
has "a backslash in a title is kept" "$prog" "| C6 | C | Learn | Block storage \\ volumes | pending | 0 | - | - | |"
has "last of several new steps" "$prog" "| C7 | C | Apply | Pick a storage class | pending | 0 | - | - | |"
has "first of several new checkpoints" "$prog" "| CP-C | quiz on steps 5 to 7. | pending |"
has "last of several new checkpoints" "$prog" "| CP-D | mixed review. | pending |"
is "new step rows sit together under Steps" "$(printf '%s\n' "$prog" | awk '/^## Checkpoints/{exit} /^\| *[A-Z]+[0-9]+ *\|/{n++} END{print n+0}')" 7
has "sessions heading still survives" "$prog" "## Sessions"
is "no temporary file is left behind" "$(ls "$A" | grep -c 'progress.md.tmp' || true)" 0

# a checkpoint the plan rewords: its description follows the plan, its status stays
sed 's/^Checkpoint A: .*/Checkpoint A: quiz on steps 1, 2 and 5./' "$A/plan.md" > "$A/plan.md.new" && mv "$A/plan.md.new" "$A/plan.md"
has "dry run names a reworded checkpoint" "$(bash "$S/init-progress.sh" aws-sa --dry-run 2>&1)" "would update the description of: CP-A"
has "a reworded checkpoint is reported" "$(bash "$S/init-progress.sh" aws-sa)" "updated the description of 1 checkpoint(s) to match the plan: CP-A"
prog="$(cat "$A/progress.md")"
has "checkpoint description follows the plan, status kept" "$prog" "| CP-A | quiz on steps 1, 2 and 5. | skipped 2026-11-13 |"
has "other checkpoints are untouched" "$prog" "| CP-B | quiz on steps 3 to 4. | pending |"
has "step rows are untouched by a reworded checkpoint" "$prog" "| A2 | A | Apply | Launch and size an instance | skipped | 0 | 2026-11-13 | - | already do this at work |"
is "init-progress is idempotent after a reword" "$(bash "$S/init-progress.sh" aws-sa | grep -c 'already has every step')" 1

# --- recording a session: the date and the machine it was recorded on
has "record-session reports the date and machine" "$(bash "$S/record-session.sh" aws-sa)" "aws-sa last session 2026-11-13 on desk"
prog="$(cat "$A/progress.md")"
has "Last session is set" "$prog" "**Last session:** 2026-11-13"
has "Last machine is set, domain dropped" "$prog" "**Last machine:** desk"
bash "$S/record-session.sh" aws-sa --date 2026-11-14 >/dev/null
is "Last machine is written once" "$(grep -c '^\*\*Last machine:\*\*' "$A/progress.md")" 1
has "a later session moves the date" "$(cat "$A/progress.md")" "**Last session:** 2026-11-14"
has "session entries survive record-session" "$(cat "$A/progress.md")" "## Sessions"
has "step rows survive record-session" "$(cat "$A/progress.md")" "| A2 | A | Apply | Launch and size an instance | skipped | 0 | 2026-11-13 | - | already do this at work |"
is "record-session refuses a bad date" "$(code bash "$S/record-session.sh" aws-sa --date tomorrow)" 1
is "the same machine gives no note" "$(bash "$S/overview.sh" --stdout 2>&1 >/dev/null | grep -c 'another machine' || true)" 0
note="$(STUDY_MACHINE=laptop bash "$S/overview.sh" --stdout 2>&1 >/dev/null)"
has "another machine is told where the subject was last recorded" "$note" "overview: note: aws-sa was last recorded on another machine (desk) on 2026-11-14"
hasnt "a subject with no recorded machine gives no note" "$note" "rust was last recorded"
has "check-root shows it as a warning" "$(STUDY_MACHINE=laptop bash "$S/check-root.sh" "$R")" "WARN  sync                         aws-sa was last recorded on another machine"
is "another machine is not a failure" "$(STUDY_MACHINE=laptop code bash "$S/check-root.sh" "$R")" 0

# --- the packet: export at any time, refresh, close, reopen
echo "notes" > "$A/sheets/compute-cheat-sheet.md"
P="$(bash "$S/export-packet.sh" aws-sa)"
is "packet goes under packets/" "$P" "$R/packets/aws-sa"
for f in index.md brief.md sources.md plan.md glossary.md lessons/A1-compute-options.md lessons/B3-vpc-basics.md sheets/compute-cheat-sheet.md; do exists "packet has $f" "$P/$f"; done
absent "packet leaves out the working state" "$P/progress.md"
idx="$(cat "$P/index.md")"
has "index links a lesson with its status" "$idx" "| A1 | Learn | Compute options | done | [A1-compute-options.md](lessons/A1-compute-options.md) |"
has "index shows a step with no lesson yet" "$idx" "| B4 | Apply | Build a VPC | pending | - |"
has "index links a cheat sheet" "$idx" "[compute-cheat-sheet.md](sheets/compute-cheat-sheet.md)"
exists "export leaves the subject in place" "$A/progress.md"
echo "more" >> "$A/lessons/A1-compute-options.md"
bash "$S/export-packet.sh" aws-sa >/dev/null
has "exporting again refreshes the packet" "$(cat "$P/lessons/A1-compute-options.md")" "more"
O="$(bash "$S/export-packet.sh" aws-sa --to "$T/elsewhere")"
exists "export to a chosen directory" "$O/index.md"

bash "$S/close-subject.sh" aws-sa >/dev/null
absent "a closed subject leaves the active list" "$A"
exists "a closed subject is archived whole" "$R/archive/aws-sa/progress.md"
has "closing marks the brief" "$(cat "$R/archive/aws-sa/brief.md")" "**Status:** closed 2026-11-13"
has "closing makes a final export" "$(cat "$P/index.md")" "**Status:** closed 2026-11-13"
has "archive index records it" "$(cat "$R/archive/index.md")" "| aws-sa | AWS Solutions Architect | 2026-11-13 | closed |"
hasnt "overview drops a closed subject" "$(bash "$S/overview.sh" --stdout)" "aws-sa"
is "a closed subject does not resolve" "$(code bash "$S/resolve-subject.sh" aws-sa)" 2
bash "$S/close-subject.sh" --reopen aws-sa >/dev/null
exists "reopen brings it back" "$A/plan.md"
has "reopen marks it active" "$(cat "$A/brief.md")" "**Status:** active"

# --- another machine: register a synced copy, and report signs of two writers
C="$T/copy"
cp -R "$R" "$C"
before="$(cat "$C/study.config")"
is "--register needs a study.config" "$(code env STUDY_ROOTS="$T/registry2" bash "$S/write-config.sh" --register "$T")" 2
is "--register takes no keys" "$(code env STUDY_ROOTS="$T/registry2" bash "$S/write-config.sh" --register "$C" STUDY_NAME=x)" 1
STUDY_ROOTS="$T/registry2" bash "$S/write-config.sh" --register "$C" >/dev/null
has "--register adds the copy to that machine's registry" "$(cat "$T/registry2")" "me=$C/study.config"
is "--register changes nothing in the root" "$(cat "$C/study.config")" "$before"
is "the first machine's registry is untouched" "$(cat "$STUDY_ROOTS")" "me=$R/study.config"
is "a registered copy resolves from any directory" "$(cd / && STUDY_ROOTS="$T/registry2" bash "$S/resolve-subject.sh" rust)" "$C/subjects/rust"
has "a clean root has nothing to report" "$(bash "$S/check-root.sh" "$C")" "PASS  sync"
is "a clean root gives no overview note" "$(STUDY_ROOTS="$T/registry2" bash "$S/overview.sh" --stdout 2>&1 >/dev/null | grep -c 'overview: note:' || true)" 0
cp "$C/subjects/rust/progress.md" "$C/subjects/rust/progress 2.md"
echo "x" > "$C/subjects/rust/materials/chapter 2.md"
note="$(STUDY_ROOTS="$T/registry2" bash "$S/overview.sh" --stdout 2>&1 >/dev/null)"
has "overview notes a conflict copy" "$note" "overview: note: subjects/rust/progress 2.md looks like a conflict copy"
hasnt "a learner's own file is not a conflict copy" "$note" "chapter 2.md"
has "the overview is still printed" "$(STUDY_ROOTS="$T/registry2" bash "$S/overview.sh" --stdout 2>/dev/null)" "| rust | Rust Programming |"
is "a conflict copy is a warning, not a failure" "$(code bash "$S/check-root.sh" "$C")" 0
has "check-root shows the conflict copy" "$(bash "$S/check-root.sh" "$C")" "WARN  sync"
if command -v git >/dev/null 2>&1 && git -C "$C" init -q 2>/dev/null; then
    has "a git study root reports uncommitted work" "$(bash "$S/check-root.sh" "$C")" "not committed"
fi
printf '<<<<<<< HEAD\n' >> "$C/subjects/rust/progress.md"
has "check-root names a file with merge markers" "$(bash "$S/check-root.sh" "$C" || true)" "subjects/rust/progress.md holds unresolved merge markers"
is "merge markers in the ledger are a failure" "$(code bash "$S/check-root.sh" "$C")" 1

# --- a registered study root whose folder was moved: say so, and --register puts it right
G="$T/registry3"
STUDY_ROOTS="$G" bash "$S/write-config.sh" "$T/before" STUDY_NAME=Moved >/dev/null
mv "$T/before" "$T/after"
gone="$(STUDY_ROOTS="$G" bash "$S/overview.sh" --stdout 2>&1 || true)"
has "a moved root is reported with the place it was registered at" "$gone" "the study root 'moved' is registered at $T/before"
has "a moved root's message says how to register it again" "$gone" "write-config.sh --register"
hasnt "one moved root is not reported as several roots" "$gone" "more than one study root"
is "a moved root exits 2" "$(code env STUDY_ROOTS="$G" bash "$S/overview.sh" --stdout)" 2
gone="$(STUDY_ROOTS="$G" bash "$S/overview.sh" --root moved --stdout 2>&1 || true)"
has "a moved root is reported the same way when named" "$gone" "the study root 'moved' is registered at $T/before"
hasnt "a moved root that is named is not reported as unknown" "$gone" "no study root named"
STUDY_ROOTS="$G" bash "$S/write-config.sh" --register "$T/after" >/dev/null
is "--register replaces a moved root's entry" "$(cat "$G")" "moved=$T/after/study.config"
has "a root registered again is found from outside it" "$(STUDY_ROOTS="$G" bash "$S/overview.sh" --stdout 2>/dev/null)" "# Study overview: moved"

# --- one name per study root on a machine
G="$T/registry4"
STUDY_ROOTS="$G" bash "$S/write-config.sh" "$T/one/study" >/dev/null
is "a second root with a name in use is refused" "$(code env STUDY_ROOTS="$G" bash "$S/write-config.sh" "$T/two/study")" 3
has "the refusal names the root that has the name" "$(STUDY_ROOTS="$G" bash "$S/write-config.sh" "$T/two/study" 2>&1 || true)" "already used on this machine by the study root at $T/one/study"
is "the first root keeps its entry" "$(cat "$G")" "study=$T/one/study/study.config"
absent "a refused root leaves no folder behind" "$T/two/study"
STUDY_ROOTS="$G" bash "$S/write-config.sh" "$T/two/study" STUDY_NAME=second >/dev/null
has "another name is accepted" "$(cat "$G")" "second=$T/two/study/study.config"
cp -R "$T/one/study" "$T/three"
is "--register refuses a name in use by another root" "$(code env STUDY_ROOTS="$G" bash "$S/write-config.sh" --register "$T/three")" 3
STUDY_ROOTS="$G" bash "$S/write-config.sh" "$T/three" STUDY_NAME=third --force >/dev/null
has "--force with another name registers the root" "$(cat "$G")" "third=$T/three/study.config"
is "renaming to a name in use is refused" "$(code env STUDY_ROOTS="$G" bash "$S/write-config.sh" "$T/three" STUDY_NAME=second --force)" 3
has "a refused rename changes nothing" "$(cat "$T/three/study.config")" "STUDY_NAME='third'"
is "registering the same root again is accepted" "$(code env STUDY_ROOTS="$G" bash "$S/write-config.sh" --register "$T/one/study")" 0
# two roots that already share a name, as an earlier version allowed: settings stay open to change
cp -R "$T/one/study" "$T/twin"
is "settings of a root that shares its name can still be changed" "$(code env STUDY_ROOTS="$G" bash "$S/write-config.sh" "$T/twin" LEARNER_NAME=Twin --force)" 0
has "the change is written" "$(cat "$T/twin/study.config")" "LEARNER_NAME='Twin'"
has "the registered root keeps the name" "$(cat "$G")" "study=$T/one/study/study.config"
has "the root that is not registered is told so" "$(STUDY_ROOTS="$G" bash "$S/write-config.sh" "$T/twin" LEARNER_NAME=Twin --force 2>&1 >/dev/null)" "not registered on this machine: the name 'study' is used by the study root at $T/one/study"
has "check-root says the same, as a warning" "$(STUDY_ROOTS="$G" bash "$S/check-root.sh" "$T/twin")" "WARN  registry                     the name study is registered to another study root"
STUDY_ROOTS="$G" bash "$S/write-config.sh" "$T/twin" STUDY_NAME=twin --force >/dev/null
has "another name registers it" "$(cat "$G")" "twin=$T/twin/study.config"

# --- a root that is not there among several, and taking one off this machine's list
mv "$T/two/study" "$T/two/elsewhere"
gone="$(STUDY_ROOTS="$G" bash "$S/overview.sh" --stdout 2>&1 || true)"
has "several roots still ask which" "$gone" "more than one study root is registered; say which:"
has "the one that is not there is named" "$gone" "not on this machine now: second;"
rows="$(STUDY_ROOTS="$G" bash "$S/check-root.sh" --root study)"
has "check-root lists every registered root" "$rows" "PASS  registry: third"
has "check-root warns about a root that is not there" "$rows" "WARN  registry: second"
is "a root that is not there is a warning, not a failure" "$(code env STUDY_ROOTS="$G" bash "$S/check-root.sh" --root study)" 0
has "with no root to open, check-root still shows the registry" "$(STUDY_ROOTS="$G" bash "$S/check-root.sh" 2>/dev/null || true)" "WARN  registry: second"
is "with no root to open, check-root exits 2" "$(code env STUDY_ROOTS="$G" bash "$S/check-root.sh")" 2
is "--unregister needs a registered name" "$(code env STUDY_ROOTS="$G" bash "$S/write-config.sh" --unregister nobody)" 2
is "--unregister does not read a name as a pattern" "$(code env STUDY_ROOTS="$G" bash "$S/write-config.sh" --unregister '.*')" 2
is "--unregister takes nothing else" "$(code env STUDY_ROOTS="$G" bash "$S/write-config.sh" --unregister second --force)" 1
has "--unregister says where the root was" "$(STUDY_ROOTS="$G" bash "$S/write-config.sh" --unregister second)" "It was at $T/two/study"
hasnt "--unregister removes the entry" "$(cat "$G")" "second="
has "--unregister keeps the other entries" "$(cat "$G")" "third=$T/three/study.config"
exists "--unregister leaves the study files alone" "$T/two/elsewhere/study.config"
STUDY_ROOTS="$G" bash "$S/write-config.sh" --register "$T/two/elsewhere" >/dev/null
has "--register puts a root back" "$(cat "$G")" "second=$T/two/elsewhere/study.config"

# --- the health check on its own: at most once in HEALTH_CHECK_DAYS days, and only what needs attention
H="$T/registry5"; P="$T/hc"
STUDY_ROOTS="$H" bash "$S/write-config.sh" "$P" STUDY_NAME=hc >/dev/null
has "a new root has the default interval" "$(cat "$P/study.config")" "HEALTH_CHECK_DAYS='7'"
hc() { (cd "$P" && STUDY_ROOTS="$H" STUDY_TODAY="$1" bash "$S/overview.sh" --stdout 2>&1 >/dev/null) | grep 'health check:' || true; }
is "a healthy root gives no health check note" "$(hc 2026-11-13)" ""
exists "the date of the check is kept beside the registry" "$H.checked"
is "nothing about the check is written in the study root" "$(ls -A "$P" | tr '\n' ' ')" "study.config subjects "
printf 'ghost=%s\n' "$T/ghost/study.config" >> "$H"
is "within the interval nothing more is said" "$(hc 2026-11-19)" ""
has "after the interval the check runs again" "$(hc 2026-11-20)" "overview: note: health check: registry: ghost: registered at $T/ghost, which is not there now"
is "and then waits again" "$(hc 2026-11-21)" ""
STUDY_ROOTS="$H" STUDY_CONFIG="$P/study.config" bash "$S/new-subject.sh" "Broken Plan" --slug broken >/dev/null
printf '# Broken Plan: study plan\n\nNo steps here.\n' > "$P/subjects/broken/plan.md"
has "a failure is passed on too" "$(hc 2026-12-01)" "overview: note: health check: subject: broken: plan.md has no steps that parse"
STUDY_ROOTS="$H" bash "$S/write-config.sh" "$P" HEALTH_CHECK_DAYS=0 --force >/dev/null
is "0 stops the check running on its own" "$(hc 2027-01-01)" ""
has "check-root still runs when asked" "$(cd "$P" && STUDY_ROOTS="$H" bash "$S/check-root.sh" || true)" "FAIL  subject: broken"
is "HEALTH_CHECK_DAYS must be a whole number" "$(code env STUDY_ROOTS="$H" bash "$S/write-config.sh" "$P" HEALTH_CHECK_DAYS=weekly --force)" 1
STUDY_ROOTS="$H" bash "$S/write-config.sh" "$P" HEALTH_CHECK_DAYS=2 --force >/dev/null
is "a shorter interval: not yet due" "$(hc 2026-12-02)" ""
has "a shorter interval: due" "$(hc 2026-12-03)" "health check: registry: ghost"

# --- a study root and a registry written by the version before the health check ran on its own
V="$T/registry6"; O="$T/before-check"
mkdir -p "$O/subjects"
cat > "$O/study.config" <<'CONFIG'
# study.config: settings for the study-partner skill.
STUDY_NAME='earlier'
SUBJECTS_DIR='subjects'
LEARNER_NAME='Learner'
REVIEW_INTERVALS='1 3 7 14 30'
STUDY_FORMAT='1'
AUTO_CHECKPOINT='0'
CONFIG
printf 'earlier=%s\n' "$O/study.config" > "$V"
earlier="$(cat "$O/study.config")"
is "an earlier root opens from any directory" "$(code env STUDY_ROOTS="$V" bash "$S/overview.sh" --stdout)" 0
is "an earlier healthy root gets no note" "$(STUDY_ROOTS="$V" bash "$S/overview.sh" --stdout 2>&1 >/dev/null)" ""
is "opening an earlier root changes nothing in it" "$(cat "$O/study.config")" "$earlier"
is "an earlier root passes the health check" "$(code env STUDY_ROOTS="$V" bash "$S/check-root.sh")" 0
STUDY_ROOTS="$V" bash "$S/write-config.sh" "$O" LEARNER_NAME=Someone --force >/dev/null
after="$(cat "$O/study.config")"
has "--force on an earlier root keeps its name" "$after" "STUDY_NAME='earlier'"
has "--force on an earlier root keeps the checkpoint answer" "$after" "AUTO_CHECKPOINT='0'"
has "--force on an earlier root gives it the default interval" "$after" "HEALTH_CHECK_DAYS='7'"
is "an earlier registry entry is kept as it was" "$(cat "$V")" "earlier=$O/study.config"

# --- the date of the check cannot be saved: nothing fails and nothing is said about it
if mkdir "$T/locked" && STUDY_ROOTS="$T/locked/registry" bash "$S/write-config.sh" "$T/lockroot" STUDY_NAME=locked >/dev/null && chmod 555 "$T/locked" && ! ( : > "$T/locked/probe" ) 2>/dev/null; then
    is "overview works when the date cannot be saved" "$(code env STUDY_ROOTS="$T/locked/registry" bash "$S/overview.sh" --stdout)" 0
    is "and says nothing about it" "$(STUDY_ROOTS="$T/locked/registry" bash "$S/overview.sh" --stdout 2>&1 >/dev/null | grep -v 'overview: offer:' || true)" ""
    absent "and leaves no temporary file" "$T/locked/registry.checked"
fi
chmod 755 "$T/locked" 2>/dev/null || true

# --- the format of a study root, and the upgrade path
F="$T/old"
mkdir -p "$F/subjects"
printf "STUDY_NAME='old'\nSUBJECTS_DIR='subjects'\n" > "$F/study.config"
has "a root with no stamp is format 1" "$(bash "$S/check-root.sh" "$F")" "PASS  format                       1"
hasnt "the health check alone changes nothing" "$(cat "$F/study.config")" "STUDY_FORMAT"
has "--upgrade records the format" "$(bash "$S/check-root.sh" "$F" --upgrade)" "recorded format 1"
has "the stamp is added and other keys kept" "$(cat "$F/study.config")" "STUDY_NAME='old'"
has "the stamp is in study.config" "$(cat "$F/study.config")" "STUDY_FORMAT='1'"
has "--upgrade twice is harmless" "$(bash "$S/check-root.sh" "$F" --upgrade)" "nothing to upgrade"
is "the stamp is written once" "$(grep -c '^STUDY_FORMAT=' "$F/study.config")" 1
printf "STUDY_NAME='old'\nSUBJECTS_DIR='subjects'\nSTUDY_FORMAT='9'\n" > "$F/study.config"
has "a newer root says to update the plugin" "$(bash "$S/check-root.sh" "$F")" "WARN  format                       this study root was last written by a newer version"
is "a newer root is not a failure" "$(code bash "$S/check-root.sh" "$F")" 0
has "--upgrade leaves a newer root alone" "$(bash "$S/check-root.sh" "$F" --upgrade)" "Nothing was changed"
has "a newer root keeps its stamp" "$(cat "$F/study.config")" "STUDY_FORMAT='9'"
has "overview notes a newer root" "$(STUDY_CONFIG="$F/study.config" bash "$S/overview.sh" --stdout 2>&1 >/dev/null)" "overview: note: this study root was last written by a newer version"

# --- found from anywhere when one root is registered; health check
cd /
is "single registered root is found from any directory" "$(bash "$S/resolve-subject.sh" rust)" "$R/subjects/rust"
cd "$T"
is "check-root passes on a healthy root" "$(code bash "$S/check-root.sh" "$R")" 0
printf '4. **[Learn] Duplicate.**\n' >> "$A/plan.md"
is "duplicate step numbers are an error" "$(code bash "$S/init-progress.sh" aws-sa)" 1
is "check-root fails on a plan that does not parse" "$(code bash "$S/check-root.sh" "$R")" 1

echo
if [ "$fails" -gt 0 ]; then echo "study-root: $fails failure(s)"; exit 1; else echo "study-root: all assertions hold"; fi
