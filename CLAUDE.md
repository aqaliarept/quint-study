# Learn Quint by example

Before changing any lesson, model, starter, quiz or grader check, load the skill
`quint-course-authoring` (`.claude/skills/quint-course-authoring/SKILL.md`).

## Formatting rule for Quint code (lint)

Every `.qnt` file and every `quint` code block in a lesson follows the layout of
`course-src/models/07/faults.qnt`:

- In `all { }` and `any { }`, every item goes on its own line: guards, assignments and actions,
  each with a trailing comma.
- A record with two or more fields has one field per line. This covers record literals
  (`x' = { a: 1, b: 2 }`) and record types (`type T = { ... }`, `var x: { ... }`). A record with
  one field may stay on one line.

The formatter applies these rules: `course-src/tools/qfmt.mjs`.

- Format after every change to a model or to lesson code:
  `node course-src/tools/qfmt.mjs course-src/models course-src/site`
- Then rebuild the solutions with `node course-src/models/build.mjs`.
- Then regenerate each starter whose model changed, but only if it is unmodified: run
  `git diff --quiet HEAD -- exercises/NN/file.qnt`, and if it succeeds, run
  `node .claude/skills/quint-course-authoring/scripts/starter.mjs NN/file.qnt --force-mine`.
- mise runs the formatter and the lint: `mise run fmt` formats the sources, and `mise run lint`
  checks the sources and solutions.
- A git pre-commit hook enforces the rules. It runs `mise run pre-commit`
  (`course-src/tools/precommit.mjs`), which refuses a commit when:
  - a staged file is git-ignored, such as a local token file staged with `git add -f`;
  - a staged `exercises/` starter differs from the starter built from its model, which means it
    is a learner's own work or was edited by hand instead of in its model;
  - a staged `.qnt` file or lesson does not have the course layout.
- `mise install` installs the hook through a `postinstall` hook in `mise.toml`, and the dev
  container runs `mise install` when it is created. `mise run hooks` installs the hook again.
  Don't bypass it with `--no-verify`: run `mise run fmt` and fix the cause instead.
- A grader `patch` in `assets/check.mjs` matches formatted text, so write one assignment per line
  (`"phase == Busy,\n    phase' = Unknown"`).

## Safety rules

- Never run `build.mjs --exercises`. Never overwrite or commit a learner's own exercise file,
  meaning any file in `exercises/` that differs from `HEAD`.
- Never commit a git-ignored file: local files such as tokens are ignored on purpose.
- Run TLC one run at a time. When several agents work in parallel, wrap each `quint verify`,
  `./check` and `build.mjs` call in `flock /tmp/quint-tlc.lock`.
