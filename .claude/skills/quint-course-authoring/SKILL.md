---
name: quint-course-authoring
description: >
  Rules for writing, editing or reviewing the "Learn Quint by example" course in this repository:
  lesson Markdown in course-src/site, models in course-src/models, starters in exercises/, the
  grader assets/check.mjs. Use it before changing any lesson, exercise, model, quiz or grader
  check, before rewriting prose, and before a style or spoiler review. It holds the workflow, the
  safety rules, the lesson format, the no-spoiler rule and the Kleppmann-like writing style
  (references/style-guide.md). For Quint syntax use quint-lang; for building a model use
  quint-modeling.
---

# Authoring the Quint course

The course teaches Quint through real distributed-systems failures. A cloud provisioning
service is the running example, and it grows into the capstone protocol of lesson 27. Lessons
are in English. Read `references/style-guide.md` before you write or rewrite prose.

## Where things live

| Path | What | Edit? |
|---|---|---|
| `course-src/site/NN.md` | lesson sources (front matter + Markdown + custom blocks) | yes |
| `course-src/site/gen.mjs` | site generator: writes `lessons/`, `reference/`, `index.html` | run only |
| `course-src/site/check-quizzes.cjs` | quiz checker | run only |
| `course-src/models/NN/*.qnt` | solution + starter source, with `//S` `//T` `//E` markers | yes |
| `course-src/models/build.mjs` | writes `solutions/` from the sources | run only |
| `exercises/NN/*.qnt` | the learner's starters, possibly with the learner's own work | see rules |
| `assets/check.mjs` | grader, run as `./check N.M [--solutions]` | yes |
| `lessons/`, `reference/`, `index.html`, `solutions/` | generated | never by hand |
| `README.md` | the only top-level doc (Getting started, Mission, Resources) | yes |

Marker format in a model source: lines between `//S` and `//T` are the solution, lines between
`//T` and `//E` are the starter placeholder, each line commented out with `//~` at column 0
(`//~    false, // TODO`), everything else is shared. The `//~` keeps a source valid Quint (it is
the solution model: it typechecks and the editor shows no conflicting definitions); the build
strips it. All readers use `course-src/tools/markers.mjs`.

## Safety rules (never break)

- Never commit `git.env` (it holds a GitHub token). Never put the user's name or email in
  requests to outside services.
- Never run `build.mjs --exercises`: it overwrites the learner's work in `exercises/`.
- Regenerate a starter only with
  `node .claude/skills/quint-course-authoring/scripts/starter.mjs NN/file.qnt --force-mine`,
  and only after `git diff --quiet HEAD -- exercises/NN/file.qnt` succeeds (unmodified starter).
- Run TLC one run at a time (`pgrep -f tlc2.TLC` first); parallel runs fail. Stop only processes
  you started. When several agents work at once, every TLC run (also `./check`, which calls
  TLC) goes through one lock: `flock /tmp/quint-tlc.lock quint verify ...`,
  `flock /tmp/quint-tlc.lock ./check N.M`.
- Some files in `exercises/` are the learner's own work (e.g. `exercises/08/votes.qnt`).
  Before committing: `git add -A; git reset -q exercises/08/votes.qnt` and check `git status`.
- Commit and push only when the user asks. Commit messages end with the attribution line from
  the system reminder. Push: `set -a; . ./git.env; set +a; GIT_TERMINAL_PROMPT=0 git push origin main`.
  `gh` is not installed.

## Workflow for any change

1. Change the source (`course-src/...`, `assets/check.mjs`).
2. If a model changed: `node course-src/models/build.mjs`, then `quint typecheck` the solution,
   regenerate unmodified starters (rule above).
3. Verify every claim the text makes by running the tool: `quint verify FILE --backend=tlc
   --invariant=X` (or `--observation=X`, `--step=S`) on the solution AND on the starter;
   `./check N.M --solutions` must pass, `./check N.M` on the starter must fail exactly where the
   learner still has work (or pass when the exercise is "run and read").
4. `node course-src/site/gen.mjs` (fails on a glossary term defined twice) and
   `node course-src/site/check-quizzes.cjs` (prints the quiz count; options must have equal
   word counts).
5. For prose-only edits: `node .claude/skills/quint-course-authoring/scripts/verify-protected.cjs NN ...`
   compares with git HEAD and lists changed code fences, quiz Q/options, glossary links, web
   links, tables, Expected lines, exercise headers and front matter. Every listed change must be
   intended.
6. Report what changed and what was verified; ask before commit/push.

## Lesson format

Front matter: `title`, `slug`, `source` (a Markdown link to a real reference), `win` (one line:
what the reader will do, never the result), then `---`.

Blocks:
- `:::exercise N.M Title` … `:::` with numbered steps, commands in ```` ```bash ```` blocks,
  `**Expected:**` lines, and a step `./check N.M` → `**Expected:** \`All checks pass.\``. The
  `./check` step is normally last; it may come before steps that only run TLC and read the result.
  A REPL-only exercise (4.2) has no `./check`.
  Every exercise ends with
  `<details><summary>Answer and explanation (open after your own attempt)</summary>` … `</details>`:
  answer code plus why it works and why a plausible wrong answer fails.
- `:::example Title` … `:::` and `:::note` … `:::`.
- ```` ```quiz ````: `Q:` question, optional `C:` id, options `- wrong` / `* right` (equal word
  counts), `W:` explanation. Never edit Q or options casually: the checker counts words.
- ```` ```trace ```` (JSON list of states with `a`, `s`, `n`, `bad`), ```` ```map ```` (system
  parts diagram, JSON), ```` ```fsm ````, ```` ```seq ````.
- Glossary: `[[term]]` or `[[shown|term]]` defines a term; each term is defined once in the
  whole course (gen.mjs fails otherwise). Later mentions are plain text.
- Each new model with new variables lists its state in a table `Variable | Part of the real
  system | What it holds`. A follow-up file of the same lesson, or a table of actions, may use
  `Name | What it is`.
- Assumptions are a bulleted list written positively (what the model contains, not what it
  leaves out), under "We make these assumptions:" (protocol lessons) or "**Model assumptions.**
  The model of exercise N.M assumes:" (lessons 1–5).
- Protocol lessons (6, 7, 9, 12, 15, 17–25) end with a "## So what …?" section that splits the
  advice by purpose ("So what should you do?", or a variant such as "So what should you require
  from the database?"), and then quizzes. Lessons 1–4 end with "## Recall". Lesson 27 ends with
  "## Next steps".
- A lesson never introduces new language constructs together with a new modelling topic.
  Language lessons (4, 5, 8, 10, 11, 13, 14, 16, 26) teach constructs; the others use them.
  The one exception is lesson 22, where the temporal operators are the topic (liveness).


Diagrams and traces never carry meaning by colour alone (readers with colour blindness). The
renderers add the second cue: `new` is blue, thick and double-bordered, with `+` before map items;
`bad` is red, dash-dot, with `✗` on labels and nodes; `risk` is dashed with `⚠`; `skip` is faint
and dotted. Changed trace rows are bold with `▸` and show `old → new`. A caption names the cue,
not the colour alone ("New (blue, double border, items marked +)", never "in red" or "green").
## Commands shown to the learner

- Every exercise on a state machine includes an exhaustive check, not only `quint run`:
  `quint verify exercises/NN/f.qnt --backend=tlc --invariant=NAME`. Exempt: exercises with no
  state machine (a `pure def`, `quint test`, the REPL, a typecheck) and a deliberately infinite
  model (1.3), which says why it uses `quint run`.
- In prose, results are always in backticks: `[ok]`, `[violation]`, `[observed]`.
- Reachability: `--observation=NAME` → `[observed]` + trace or `[not observed]`. Never
  `--invariant='not(obs)'`.
- TLC traces vary between runs and are not always the shortest: present a trace as "one trace
  that TLC prints (other runs can differ)", never "the shortest trace" or a fixed length unless
  repeated runs agree. TLC here reports no deadlocks.
- An `[ok]` needs a finite model (bounds like `counter < 3`); a violation is found even in an
  infinite one.

## No spoilers (investigation rule)

The reader discovers with Quint/TLC what is wrong with a design before the text says it.
Before the reader runs the check:

1. No prose, example, trace, map caption, heading, exercise title, win line, lesson title,
   starter comment, overview list (e.g. a list of what later lessons cover) or earlier answer
   states the flaw an exercise asks about, shows the failing sequence, or gives the fix. An
   overview names the question ("Is a service instance whose pod was deleted still running?
   (lesson 9)"), not the finding.
2. `**Expected:**` lines give the kind of result only: "either `[ok] No violation found`, or
   `[violation] Found an issue` with a counterexample". No actions of the counterexample, no bad
   value (`created = 2`), no state count that reveals the scenario.
   Exceptions, where the Expected line may state the result:
   - the violation checks the reader's own work (mutants, "your invariant must catch this
     broken step");
   - a fix exercise after the discovery, where the reader implements the mechanism and `[ok]` is
     the check of their work (20.2, 21.2, 24.1 step 2);
   - tooling demos whose point is how the tool behaves (lesson 14), and language lessons that
     teach with a given violation (8.2, 13.2).
   Not an exception: a design under test (including a correct final one) and a
   baseline run of an unfinished starter: these stay neutral.
2a. Grader check names are printed by `./check`, so they count as text: a check name must not state
   a result that a later step asks the reader to predict. Either the `./check` step comes after
   that prediction, or the name says what is checked, not the outcome ("step 4: TLC run with
   `resetStep`", not "with `resetStep`, TLC finds the duplicate").
   The same holds for the failure text a check prints ("TLC found no violation, but there should
   be one"): a TLC or reach check whose result a later step asks the reader to predict gets
   `afterPass: true`, or the `./check` step comes after that prediction.
2b. No hidden check fails without saying what it ran. `runCheck` in `assets/check.mjs` explains
   every failure in the reader's terms: the hidden test code, the checker's own step or helper
   code, the line it patches, or the exact `quint verify` command, then a plain reason (from
   `reason()`) and a trace without `grader::` names or summary lines. Never return raw Quint
   output as the failure text. A new kind of check gets the same treatment, and `./check` on the
   starters must show readable messages for every failing check.
3. Step questions don't presuppose the answer: "If TLC prints a counterexample, read it from the
   last state backwards: which actions lead to the violation, and which guard let them happen?"
   Ask the reader to predict first ("Predict whether X holds"), then compare.
4. Move removed material into the collapsed answer; never delete an explanation, trace or table.
   The answer opens with what TLC reports ("**What TLC finds.** TLC reports `[violation]`…").
5. Allowed before the exercise: a fair presentation of the design, neutral facts about the
   platform or API, the correct mechanism being taught, language constructs. After a discovery
   exercise, later text may refer to what was found.
6. Before every check, the design or variant gets a fair sentence or more (why someone would
   choose it). A variant tested inside an exercise with `--step` (`impatientStep`,
   `selfPromoteStep`) may stay unlabelled, but its step name must not judge it (`resetStep`, not
   `unsafeStep`).
7. A flawed design gets a model and an exercise of its own (section heading named after the
   design, see style guide "Naming a design"), with a
   step in the model (e.g. `counterOnlyStep`), and a grader entry that expects the violation
   (`tlc(name, ['--invariant=X', '--step=S'], { expect: 'violation' })`). Never refute a design in
   prose only. Lessons 2 and 17 (several designs checked one by one) are references.

## Quint model style

Applies to protocol models. Language lessons (5, 8, 10, 16, 26) may use a toy `var s: State`
record to teach records, and a one-variable model (22) needs no record.


- One top-level `var` per part of the system, of record type (`var database: {...}`,
  `var network: {...}`, from lesson 9 `var instances: int -> {...}`). No single `var s: State`.
- Every action assigns every var; unchanged parts as `network' = network`.
- In `all { }` and `any { }` every item (guard, assignment, action) on its own line; one field
  per line in record literals and record types (`type T = {..}`, `var x: {..}`) with two or
  more fields; one-field records stay on one line. This holds in every
  file and lesson code block, language lessons included. Enforce it with the formatter:
  `node course-src/tools/qfmt.mjs course-src/models course-src/site` (it formats `.qnt` files and
  the `quint` blocks of lessons), then rebuild solutions and regenerate unmodified starters.
  `node course-src/tools/qfmt.mjs --check course-src exercises solutions` must list nothing but
  a learner's own file. A grader `patch` must match the formatted text (one line per assignment).
- Actions are events, subject + verb: `serviceReserves`, `providerCreates(t)`, `leaseExpires`.
- A guard reads only what the part that acts can know. A provider action reads the provider's
  state and the requests that reach it (the network), never our database or the service's
  memory: no `attempts`, `phase` or `database` in a `provider...` guard. A service action reads
  the resource record and its own memory. One declared exception: in lessons 2 and 3,
  `providerCreates` covers the request, the creation and the reply in one step, so
  `phase == Busy` stands for "a request was sent"; a model assumption says so.
- Reference model: `course-src/models/07/faults.qnt`.
- Bold paragraph labels may start with inline code ("**`serviceActivates`.**"); sentences may not.
- Grader helpers in `assets/check.mjs`: `tests(name, runCode)`, `inv(...)`, `broken(name, inv,
  { step })` (random simulation must find a violation), `reach(name, obs)`,
  `tlc(name, flagsArray, { expect: 'violation' })` (flags are an array). Add `afterPass: true` to a TLC check that would run until the timeout on an unfinished
  starter (an invariant still `true` on an infinite model): it then runs only once the checks above it pass.

## Course framing

- Present it as "learn Quint by example", never "Quint for provisioning". Provisioning is the
  running example and the capstone.
- Self-contained: no references to the learner's private files (PDF, `leader_create.qnt`, `.exclude/`).
- No separate MISSION/RESOURCES/NOTES files: use README.md sections. No teacher notes in the repo.

## Course conventions (one name per concept)

Use these names and arguments everywhere; when a later lesson must use another name, say so in
one sentence where it changes.

| Concept | Name | Notes |
|---|---|---|
| resources at the provider | `provider.created` (or `created` in lessons 1–3) | |
| at most one resource | `noDuplicateResource`: `created <= 1` | only this meaning |
| resources plus outstanding permissions | `effectBudget`: `created + grants <= 1` (lesson 19) | not `oneEffect`, not `noDuplicateResource` |
| phases of the resource record | `Idle`, `Busy`, `Unknown`, `Created`, `Failed` | never `Done` |
| the lease in the coordination service | `coordination.leaseOwner`, `coordination.leaseEpoch` | the coordination service is the only issuer of epochs |
| a receiver's newest accepted epoch | `storage.highest` (12.1), `gateway.active` (18) | |
| epoch registered in the resource record | `record.epoch` / `database.epoch` | "activation" (lesson 17) |
| epoch of the running request | `grantEpoch` (lesson 19) | a real resource record stores it with the token |
| request number | `counter` in the database; the **token** is the counter value granted for one request | an epoch is a fencing token (lesson 12); say "token" alone only for the counter value |
| reply lost | `replyLost` | |
| no-op step | `stutter` (lessons 9 on; an unnamed `s' = s` branch in 5 and 8) | |

**Identifiers** (the table lives in lesson 23; lessons 20, 24 and 27 point to it):

| Identifier | Who generates it | Where it is stored | Who compares it, with what |
|---|---|---|---|
| epoch | coordination service, on each new lease | lease; registered in the resource record | database and receivers: reject an older epoch |
| token (`counter` value) | database, when it grants a request | resource record | database: a reply counts only if its token equals `counter` |
| `request_id` (lesson 20) | the service instance, before it commits | resource record, next to `counter` | service instance: re-reads its own reservation after a lost commit reply |
| name of the service instance (lesson 20) | the service instance (e.g. the name of its StatefulSet pod, which a replacement pod keeps) | resource record, with the reservation | operators and other service instances: who holds the reservation; survives a restart |
| idempotency key (lesson 23) | derived from the business operation (resource, not attempt or epoch), plus a decision number after a definitive refusal | derived, so not stored itself; the resource record keeps the time of the first send and the request parameters; sent to the provider, which remembers it | provider: same key, same operation, one effect, only while the provider still remembers the key |
| decision number (exercise 23.2) | the database, when the record returns to `Idle` after a definitive refusal | resource record | goes into the idempotency key; unlike `attempt` it does not grow on a retry from `Unknown` |

**What the epoch buys beyond `Busy`.** `Busy` lets at most one request run at a time, but it does
not say whose request is legitimate. A service instance that lost its lease acts on decisions it
made from state it read before the handover. The property that needs the epoch is
`noStaleGrant` (lesson 17). In plain English: after the new leader has activated and read, no
permission goes to an older leader. The rule that makes this work is **activate, then read**: a
new leader registers its epoch first and only then reads the resource records and decides
(eager activation). A stale read within one leadership is not the epoch's job: that needs a
version check in the reservation transaction (lesson 24).
Lessons 17, 24 and 27 state this damage; lessons 17 and 27 check `noStaleGrant`; it must fail when the epoch
check is removed. `noStaleGrant` means the damage only together with "activate, then read".
The damage itself is `noGrantOnStaleRead` (no permission to a service instance if another one
was granted one after its last read), checked in lesson 17 with a separate read action:
`serviceReadsAfterActivation` in `step` gives `[ok]`, `readAnyTimeStep` (exercise 17.5) a violation.

**Reading a counterexample of `quint verify`** is taught once, in lesson 2 before exercise 2.1,
with real annotated output. TLC numbers states from 1; "State k" is the state after step k − 1.
