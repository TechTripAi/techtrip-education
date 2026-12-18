# techtrip-education

<p align="center">
  <img src="img/FellowshipOfTheAgents-bold-Education.png" alt="techtrip-education: a study partner for certifications, training and any topic, from TechTrip AI" width="100%" />
</p>

**[Install and update](#install-and-update):** [Claude Code](#claude-code) · [GitHub Copilot CLI](#github-copilot-cli) · [Codex](#codex) · [Grok Build](#grok-build) · [Gemini CLI and other tools](#gemini-cli-and-other-tools)

> **Status: currently under test as a first release, RC1 (version 0.4.1).** It works and is
> installable, but expect rough edges and changes while it is being tried on real study
> subjects. Reports of anything that goes wrong are welcome as issues on this repository.

**TechTrip AI's education skills, one plugin for the whole domain.** It starts with a study
partner for certifications, training and any topic you want to learn. It keeps its place in
every subject for as long as you study it, and picks up where you left off days later or
from a different AI tool. It is installed from the
[TechTrip-AI-plugins](https://github.com/TechTripAi/TechTrip-AI-plugins) catalog.

## How it works

A subject is anything you are studying. Each one is a folder of plain files on your disk,
independent of every other subject.

**It plans first.** Give it a spec, a syllabus or an exam guide, or just name a topic. It
settles three things with you before any teaching:

- **your mission:** why you are studying this, and what done means, with an optional target
  date that is open-ended by default
- **the sources:** a list of authoritative sources you approve, and can add to at any time
- **the study plan:** phases of small steps, each marked Learn or Apply

**Then it works the plan with you.** Each step has its own lesson file that builds up over
time. You can take steps in any order, have several lessons open, skip any step, and stop
whenever you like.

**Quizzes are offered, never forced.** Pick easy, hard or expert. The review goes one
question at a time, and anything it turns up is offered back into your plan for you to
accept or decline.

**It builds a packet as you go.** The brief, sources, plan, glossary, lessons, cheat sheets
and quizzes are plain Markdown. Export the packet at any time; closing a subject makes a
final export and archives it. The packet opens in any Markdown tool.

**It can keep checkpoints.** Say yes when it asks, and it keeps a history of your study
files on your own computer, saving one each time you finish a sitting. Then "show me my
notes from last week" and "undo today's changes" work. It is off until you say yes, and
you do not need to know how it is done.

**It checks on itself.** At most once a week, when you start studying, it checks your
study files and this machine's list of study roots, and tells you if something needs
attention: a study folder that was moved, a plan it cannot read. It only reports and never
changes or removes anything. Say "check my study files" to run it at any time.
`HEALTH_CHECK_DAYS` in `study.config` sets how often; `0` stops it running on its own.

You talk in plain words, or pick from the short menus it shows:

- "I want to study Rust, plan it from scratch"
- "I'm studying for the AWS exam, here is the exam guide"
- "let's study aws"
- "quiz me on phase A, hard"
- "add this book as a source"
- "show my subjects"
- "check my study files"
- "export my aws packet"
- "pause here"
- "show me this lesson as it was on Monday"

How you use it is up to you. The plugin sets no limits on the kind of help you ask for.

## Skills included

- **`study-partner`**: everything above. Works out the subject and the kind of help from
  what you say, reads only that subject, does the work, and records where things stand.
  Try "let's set up my study partner", or `/study-partner`.
- **`study-orientation`**: a menu-style tour that hands you the prompts to type and never
  runs anything. Try "give me the study tour", or `/techtrip-education:study-orientation`.

## Install and update

The plugin is installed from the
[TechTrip-AI-plugins](https://github.com/TechTripAi/TechTrip-AI-plugins) catalog in Claude
Code, GitHub Copilot CLI, Codex and Grok Build, and with the skills CLI in Gemini CLI and
other tools. Install it by one route per tool: Copilot CLI, Codex, Grok Build and Gemini
CLI all read the shared `~/.agents/skills` folder as well as their own plugins, so a
second copy there leaves the bare skill name pointing at whichever loaded first.

### Claude Code

Type this in Claude Code:

```
/plugin marketplace add TechTripAi/TechTrip-AI-plugins
/plugin install techtrip-education@TechTrip-AI-plugins
/techtrip-education:study-orientation
```

The first line registers the TechTrip catalog, the second installs the plugin, the third
starts its tour.

To update:

```
/plugin marketplace update TechTrip-AI-plugins
/plugin update techtrip-education@TechTrip-AI-plugins
```

Then run `/reload-plugins` or start a new session. To remove it:
`/plugin uninstall techtrip-education@TechTrip-AI-plugins`.

### GitHub Copilot CLI

Type these in a terminal:

```
copilot plugin marketplace add TechTripAi/TechTrip-AI-plugins
copilot plugin install techtrip-education@TechTrip-AI-plugins
```

To update:

```
copilot plugin marketplace update TechTrip-AI-plugins
copilot plugin update techtrip-education
```

Copilot CLI refreshes a catalog you added yourself only when you run those commands,
unless you set `autoUpdate: true` on the catalog's entry in your Copilot user settings. To
remove it: `copilot plugin uninstall techtrip-education`.

### Codex

Type these in a terminal:

```
codex plugin marketplace add TechTripAi/TechTrip-AI-plugins
codex plugin add techtrip-education@TechTrip-AI-plugins
```

To update, refresh the catalog and run the add command again. Codex has no separate
update command; adding a plugin that is already installed installs the version the
catalog now lists.

```
codex plugin marketplace upgrade TechTrip-AI-plugins
codex plugin add techtrip-education@TechTrip-AI-plugins
```

To remove it: `codex plugin remove techtrip-education@TechTrip-AI-plugins`.

### Grok Build

Type these in a terminal:

```
grok plugin marketplace add TechTripAi/TechTrip-AI-plugins
grok plugin install techtrip-education --trust
```

`--trust` lets the skills load; without it Grok Build shows what it would install and
stops. To update:

```
grok plugin marketplace update TechTrip-AI-plugins
grok plugin update techtrip-education
```

To remove it: `grok plugin uninstall techtrip-education`.

Grok Build also loads the plugins Claude Code has installed on the same machine. If this
plugin is already installed in Claude Code, it is already in Grok Build; do not install it
again.

### Gemini CLI and other tools

The two folders under `skills/` are plain Agent Skills, and each worker skill carries
its own scripts and references, so it works in any tool that reads a skills folder. One
command installs them for Gemini CLI, Cursor and other tools. Type it in a terminal; it
needs Node.js:

```
npx skills add TechTripAi/techtrip-education -g
```

It asks which tools to install for. `-g` installs for your user account, into
`~/.agents/skills`; leave it off to install into the current project only. To update:
`npx skills update -g`. To remove: `npx skills remove -g`.

Gemini CLI can also install from the repository itself, into `~/.gemini/skills`, which no
other tool reads:

```
gemini skills install https://github.com/TechTripAi/techtrip-education.git --path skills
```

Add `--scope workspace` to install into the current project only. Requires Gemini CLI
0.68.0 or later. To update, run the same command again.

Gemini CLI uses its own authentication, which this plugin does not configure. Set it up
with a Gemini API key on a project that has billing enabled; the free tier's daily request
limit is too low for a planning session. See
[Google's API key instructions](https://ai.google.dev/gemini-api/docs/api-key). Never store
the key in a study root.

**Hooks.** The plugin carries two small hooks, one at session start and one at session
end, described in [What it writes](#what-it-writes). Claude Code runs them. Other tools
may not; nothing depends on them. The study partner gets the same notes from its own
scripts when you start, and saves a checkpoint itself after each piece of work when
checkpoints are on.

## One study root, several tools and machines

A study root set up in one tool works in the others. Its files are plain text, and the
registry of study roots (`~/.study-roots`) is per user, not per tool.

To use one study root from several machines, keep its folder in anything that presents it
as an ordinary folder: a file-sync service, a network share or a private git repository.
Run `write-config.sh --register <folder>` once on each machine. Work on a subject from one
machine at a time. The study partner says when a subject was last worked on from another
machine, or when a file was changed in two places, and stops nothing.

## What it writes

Only inside the study root you choose: `study.config`, `overview.md`, the subject folders,
and the `packets` and `archive` folders. Plus one line per study root in `~/.study-roots`,
and the date of its last health check in `~/.study-roots.checked`.
With checkpoints on, the history is a `.git` folder and a `.gitignore` file inside the study
root. Nothing leaves your machine: the plugin never pushes, pulls or contacts another
computer. No secret is ever written to a file.

Where the tool runs plugin hooks, as Claude Code does, the plugin also runs two small hooks, which do nothing unless the session
was started inside a study root: one passes on what the scripts have to say about the
study root when a session starts, the other saves a checkpoint when a session closes, if
checkpoints are on.

## Requirements

`bash`, `awk`, `sed`, `grep`, `sort`. macOS and Linux; Windows through Git Bash while the
CI matrix is green. `git` only if you turn checkpoints on; without it they are never
offered.

## When the plugin is updated

Your study files do not need updating when the plugin does. If a later release ever changes
a file format, the study partner says so when it next shows your subjects and offers to
bring the study root up to date; nothing is deleted. If you use one study root from two
machines, update the plugin on both.

## Developing

To work on the plugin, register a clone as its own marketplace. It then loads in place:
edits apply at the next session start or after `/reload-plugins`, with no version bump. Do
not keep this and the catalog install side by side.

```
git clone https://github.com/TechTripAi/techtrip-education.git
claude plugin marketplace add /path/to/techtrip-education
claude plugin install techtrip-education@techtrip-education
```

```
bash scripts/check.sh      # syntax, frontmatter, versions, manifest validation, tests
claude plugin validate .   # Claude Code's own manifest check
```

To try a clone in another tool, link its skill folders in place of the `npx` install:
`gemini skills link /path/to/techtrip-education/skills` for Gemini CLI (0.68.0 or later), or
symlink each folder under `skills/` into the tool's skills directory, such as
`~/.agents/skills/`.

Maintainer conventions are in `docs/conventions.md`; decisions about this repository are in
`docs/decisions/`.

## No warranty

Provided as is. An AI can be wrong about your subject; lessons cite their sources so
you can check what matters.

## License

FSL-1.1-MIT (`LICENSE.md`): source-available, converts to MIT two years after each release.
Copyright 2026 Terry Trippany (Try AI Solutions).
