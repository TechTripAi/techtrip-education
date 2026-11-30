#!/usr/bin/env bash
# Create or update a study root: writes <dir>/study.config, creates the subjects directory,
# and registers the root by name in the per-user registry.
#
# Usage: write-config.sh <directory> [KEY=VALUE ...] [--force]
#        write-config.sh --register <directory>
#        write-config.sh --unregister <study root name>
#   Keys: STUDY_NAME, SUBJECTS_DIR, LEARNER_NAME, REVIEW_INTERVALS, HEALTH_CHECK_DAYS
# An existing study.config is left alone unless --force is given; with --force, keys that
# are not passed keep their current values. STUDY_FORMAT and AUTO_CHECKPOINT are
# written by the scripts and are not keys to pass.
# --register is for a study root that already exists, such as one copied or synced from
# another machine: it adds the root to this machine's registry and changes no file in it.
# --unregister takes one study root off this machine's registry, by its exact name. It
# changes no file in any study root, whether or not the folder is still there, and
# --register puts the root back.
# A name belongs to one study root on a machine, because the name is how a root is found
# from outside its folder. A new root, a root being registered and a root being renamed are
# refused a name that is registered to a different root; an entry for a folder that is no
# longer there is replaced, and the script says so. Updating the other settings of a root
# that already shares its name with a registered one is not refused: the file is written
# and the registry is left alone.
# Exit 1: bad usage. Exit 2: --register and no study.config in the directory, or
# --unregister and no such name. Exit 3: study.config exists and neither --force nor
# --register was given, or the name is in use by another study root on this machine.
set -eu
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
. "$SCRIPT_DIR/lib/resolve.sh"

dir=""; force=0; register=0; unregister=0
n_name=""; n_subjects=""; n_learner=""; n_intervals=""; n_check=""
for a in "$@"; do
    case "$a" in
        --force) force=1 ;;
        --register) register=1 ;;
        --unregister) unregister=1 ;;
        STUDY_NAME=*) n_name="${a#*=}" ;;
        SUBJECTS_DIR=*) n_subjects="${a#*=}" ;;
        LEARNER_NAME=*) n_learner="${a#*=}" ;;
        REVIEW_INTERVALS=*) n_intervals="${a#*=}" ;;
        HEALTH_CHECK_DAYS=*) n_check="${a#*=}" ;;
        *=*) echo "write-config: unknown key ${a%%=*}" >&2; exit 1 ;;
        -*) echo "write-config: unknown option $a" >&2; exit 1 ;;
        *) [ -z "$dir" ] && dir="$a" || { echo "write-config: one directory only" >&2; exit 1; } ;;
    esac
done
[ -n "$dir" ] || { echo "usage: write-config.sh <directory> [KEY=VALUE ...] [--force] | --register <directory> | --unregister <study root name>" >&2; exit 1; }

# name_holder <name> <config path>: the folder of a different study root that <name> is
# registered to on this machine and that is still there; nothing when the name is free.
# The same root reached by another path is not a different root, and an entry whose folder
# is not there now does not hold the name.
name_holder() {
    nh_at="$(registry_lookup "$1")"
    if [ -z "$nh_at" ] || [ "$nh_at" = "$2" ] || [ ! -f "$nh_at" ]; then return 0; fi
    if [ "$(cd "$(dirname "$nh_at")" && pwd -P)" = "$(cd "$(dirname "$2")" && pwd -P)" ]; then return 0; fi
    dirname "$nh_at"
}
# name_refused <name> <folder that holds it>: the message for a name that cannot be taken
name_refused() {
    echo "write-config: the name '$1' is already used on this machine by the study root at $2. Two study roots on one machine need different names. Give this one another: write-config.sh <directory> STUDY_NAME=<another name>, with --force when the folder already has a study.config. If the other one is no longer used on this machine, write-config.sh --unregister $1 takes it off the list first. Nothing was changed." >&2
}
# register_as <name> <config path>: add or replace the entry, saying so when the entry it
# replaces is for a folder that is not there now, so that is never silent
register_as() {
    ra_at="$(registry_lookup "$1")"
    if [ -n "$ra_at" ] && [ "$ra_at" != "$2" ] && [ ! -f "$ra_at" ]; then
        echo "write-config: '$1' was registered at $(dirname "$ra_at"), which is not there now; that entry is replaced"
    fi
    registry_upsert "$1" "$2"
}

if [ "$unregister" -eq 1 ]; then
    if [ "$register" -eq 1 ] || [ "$force" -eq 1 ] || [ -n "$n_name$n_subjects$n_learner$n_intervals$n_check" ]; then
        echo "write-config: --unregister takes a study root name and nothing else" >&2; exit 1
    fi
    was="$(registry_lookup "$dir")"
    [ -n "$was" ] || { echo "write-config: no study root named '$dir' is registered on this machine. Registered: $(registry_names | tr '\n' ' ')" >&2; exit 2; }
    registry_remove "$dir"
    echo "write-config: took $dir off this machine's list of study roots in $(registry_file). It was at $(dirname "$was"). No file in any study root was changed."
    if [ -f "$was" ]; then echo "write-config: that folder is still there; write-config.sh --register $(dirname "$was") puts it back"; fi
    exit 0
fi
if [ "$register" -eq 1 ]; then
    if [ "$force" -eq 1 ] || [ -n "$n_name$n_subjects$n_learner$n_intervals$n_check" ]; then
        echo "write-config: --register takes a directory and nothing else" >&2; exit 1
    fi
    [ -f "$dir/study.config" ] || { echo "write-config: no study.config in $dir; without --register this script creates a study root there" >&2; exit 2; }
    dir="$(cd "$dir" && pwd)"
    load_config "$dir/study.config"
    held="$(name_holder "$STUDY_NAME" "$dir/study.config")"
    if [ -n "$held" ]; then name_refused "$STUDY_NAME" "$held"; exit 3; fi
    register_as "$STUDY_NAME" "$dir/study.config"
    echo "write-config: registered $STUDY_NAME in $(registry_file)"
    exit 0
fi
made=0; [ -d "$dir" ] || made=1
mkdir -p "$dir"
dir="$(cd "$dir" && pwd)"
cfg="$dir/study.config"

if [ -f "$cfg" ]; then
    if [ "$force" -ne 1 ]; then
        echo "write-config: $cfg exists; pass --force to update it, or --register to add it to this machine's registry unchanged" >&2; exit 3
    fi
    load_config "$cfg"; had_name="$STUDY_NAME"
else
    had_name=""
    SUBJECTS_DIR="subjects"; STUDY_NAME="$(kebab "$(basename "$dir")")"; LEARNER_NAME=""; REVIEW_INTERVALS="1 3 7 14 30"
    STUDY_FORMAT="$STUDY_FORMAT_CURRENT"; AUTO_CHECKPOINT=""; HEALTH_CHECK_DAYS=7
fi
[ -n "$n_name" ] && STUDY_NAME="$(kebab "$n_name")"
[ -n "$n_subjects" ] && SUBJECTS_DIR="$n_subjects"
[ -n "$n_learner" ] && LEARNER_NAME="$n_learner"
[ -n "$n_intervals" ] && REVIEW_INTERVALS="$n_intervals"
[ -n "$n_check" ] && HEALTH_CHECK_DAYS="$n_check"
# Nothing is written until every value is good and the name can be taken; a folder made a
# moment ago for a root that is then refused is taken away again while it is still empty.
# A new root, and a root being given a new name, are refused a name another root holds. A
# root that already has that name keeps its settings open to change: its study.config is
# written, the registry is left as it is, and the script says the root is not registered.
unmake() { if [ "$made" -eq 1 ]; then rmdir "$dir" 2>/dev/null || true; fi; }
case "$REVIEW_INTERVALS" in *[!0-9\ ]*|"") unmake; echo "write-config: REVIEW_INTERVALS must be whole numbers of days separated by spaces" >&2; exit 1 ;; esac
case "$HEALTH_CHECK_DAYS" in *[!0-9]*|"") unmake; echo "write-config: HEALTH_CHECK_DAYS must be a whole number of days; 0 means the health check never runs on its own" >&2; exit 1 ;; esac
held="$(name_holder "$STUDY_NAME" "$cfg")"
if [ -n "$held" ] && [ "$STUDY_NAME" != "$had_name" ]; then unmake; name_refused "$STUDY_NAME" "$held"; exit 3; fi

q() { printf "'%s'" "$(printf '%s' "$1" | sed "s/'/'\\\\''/g")"; }
{
    echo "# study.config: settings for the study-partner skill."
    echo "# KEY=value, sourceable by sh. Paths are relative to this file's directory unless absolute."
    echo "# Never put secrets or credentials here; AI tools read this file."
    echo
    echo "# Name of this study root. Qualifies subject references as <name>:<subject> from any directory."
    echo "STUDY_NAME=$(q "$STUDY_NAME")"
    echo
    echo "# Where subject directories are created."
    echo "SUBJECTS_DIR=$(q "$SUBJECTS_DIR")"
    echo
    echo "# Optional: what the study partner calls you."
    echo "LEARNER_NAME=$(q "$LEARNER_NAME")"
    echo
    echo "# Days until a step is next suggested for review, as it moves up a level after each"
    echo "# review that goes well. After the last level no further review is suggested."
    echo "REVIEW_INTERVALS=$(q "$REVIEW_INTERVALS")"
    echo
    echo "# The health check runs on its own at most once in this many days, and only reports."
    echo "# 0: never on its own. check-root.sh runs it at any time."
    echo "HEALTH_CHECK_DAYS=$(q "$HEALTH_CHECK_DAYS")"
    echo
    echo "# The format of this study root's files. Written by the scripts; leave it alone."
    echo "STUDY_FORMAT=$(q "$STUDY_FORMAT")"
    if [ -n "$AUTO_CHECKPOINT" ]; then
        echo
        echo "# Checkpoints: '1' on, '0' off. Set by checkpoint.sh --enable and --disable."
        echo "AUTO_CHECKPOINT=$(q "$AUTO_CHECKPOINT")"
    fi
} > "$cfg"
case "$SUBJECTS_DIR" in /*) mkdir -p "$SUBJECTS_DIR" ;; *) mkdir -p "$dir/$SUBJECTS_DIR" ;; esac
echo "write-config: wrote $cfg"
if [ -n "$held" ]; then
    echo "write-config: not registered on this machine: the name '$STUDY_NAME' is used by the study root at $held, so this one is found only from inside its folder. To register it, give it another name: write-config.sh $dir STUDY_NAME=<another name> --force" >&2
    exit 0
fi
register_as "$STUDY_NAME" "$cfg"
echo "write-config: registered $STUDY_NAME in $(registry_file)"
