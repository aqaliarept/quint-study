# Learn Quint by example

A self-contained course in 27 short lessons. You learn Quint on real-world failures (lost messages, frozen and returning machines, vanishing locks, databases that lose commits), and at the end you design and check a cloud provisioning protocol on your own.

## Getting started

### 1. Open the course in the dev container in VS Code

The course runs in a dev container: a Docker container that VS Code opens as your workspace. The container has every tool the course needs: Quint, Java 21 (which `quint verify --backend=tlc` needs), Apalache, Node and Claude Code. Its configuration is in `.devcontainer/`.

1. Install [Docker](https://docs.docker.com/get-started/get-docker/) and start it.
2. Install [Visual Studio Code](https://code.visualstudio.com/) and its extension [Dev Containers](https://marketplace.visualstudio.com/items?itemName=ms-vscode-remote.remote-containers).
3. Clone the course:

   ```bash
   git clone https://github.com/aqaliarept/quint-study.git
   ```

4. In VS Code, choose **File > Open Folder** and open the folder `quint-study`.
5. VS Code shows the message "Folder contains a Dev Container configuration file". Click **Reopen in Container**. If the message does not appear, open the Command Palette (Ctrl+Shift+P, on macOS Cmd+Shift+P) and run **Dev Containers: Reopen in Container**.
6. Wait for the first start. VS Code builds the container and runs `.devcontainer/post-create.sh`, which installs the tools. This takes several minutes the first time. The setup is finished when its log prints the versions of `quint`, `apalache-mc` and `claude`.
7. Open a terminal in VS Code with **Terminal > New Terminal**. This terminal runs inside the container. Check the tools:

   ```bash
   quint --version
   java -version
   ```

   Expected: a Quint version number and `openjdk version "21...`.

Run every command of the course in this terminal, from the course folder. The bottom-left corner of VS Code shows **Dev Container: Quint Dev** while you work in the container. The next time you open the folder, VS Code offers **Reopen in Container** again, and the start takes seconds.

### 2. Read the lessons

You can read the lessons inside VS Code or in your own browser:

- **In VS Code:** right-click `index.html` in the Explorer and choose **Show Preview**. The course opens in a VS Code tab, next to the exercise files and the terminal.
- **In your browser:** the course folder is shared between your computer and the container, so you can also open `index.html` from the cloned folder in any browser.

Start with lesson 1. Exercises are in `exercises/`, worked answers in `solutions/`. Check your work from the course folder, in the VS Code terminal:

```bash
./check 1.1                # one exercise
./check 1                  # a whole lesson
./check 1 --solutions      # grade the reference answers
```

Lesson 1 explains what these commands print when an exercise is done right and when something is wrong.

Reference pages are in `reference/`: a Quint cheat sheet, protocol patterns, a design review checklist, and a glossary of every term the course defines.

## Mission

### Why
Learn Quint on real-world examples (lost messages, frozen and returning machines, vanishing locks, databases that lose commits), and finish by building a complex system on my own: a cloud provisioning protocol whose safety a tool has checked before it is built.

### Success looks like
- Model a real system in Quint from requirements, without a template
- Choose suitable invariants and observations, and show that a deliberately broken variant is caught
- Read a counterexample and turn it into a design decision
- Design and check a cloud provisioning protocol: leader election, fencing, durable locks, uncertain outcomes and recovery
- State what a model guarantees, for which bounds and under which assumptions

### Constraints
- Many practical exercises, with immediate feedback
- The course is self-contained: it does not rely on outside design documents

### Out of scope
- Lean proofs, Choreo, and consensus algorithms
- Implementing the protocol in production code

## Resources

### Knowledge

- [Quint docs: Language basics](https://quint.sh/docs/language-basics)
  Short tour of the language. Use for: lessons 1 to 4.
- [Quint language manual](https://quint.sh/docs/lang) and [built-in operators](https://quint.sh/docs/builtin)
  The authoritative reference. Use for: exact meaning of an operator.
- [Quint docs: Checking properties](https://quint.sh/docs/checking-properties)
  Invariants, observations, inductive invariants. Use for: choosing and running checks.
- [Quint docs: Model checkers](https://quint.sh/docs/model-checkers)
  Use for: TLC versus Apalache.
- [Quint agent skills](https://github.com/quint-co/quint/tree/main/skills)
  Official modelling and review guides, installed in `.claude/skills/`. Use for: reviewing the learner's specs (`quint-modeling`, review flow).
- [Quint docs: Use cases](https://quint.sh/docs/use-cases)
  Real projects with their Quint specifications. Use for: how large specifications are split into modules (lessons 11 and 13).
- [Malachite consensus specification](https://github.com/circlefin/malachite/tree/main/specs/consensus/quint) and [ChonkyBFT specification](https://github.com/matter-labs/era-consensus/tree/main/spec/protocol-spec)
  Shared types, logic as pure functions, configuration modules per size, a state monitor, separate test modules. Use for: the module structure from lesson 11 on.
- [Two-phase commit with modules](https://github.com/informalsystems/quint/blob/main/examples/classic/distributed/TwoPhaseCommit/two_phase_commit_modules.qnt)
  One module per role, combined with stutter actions. Use for: lesson 11.
- [Martin Kleppmann: How to do distributed locking](https://martin.kleppmann.com/2016/02/08/how-to-do-distributed-locking.html)
  Source of the fencing-token argument. Use for: why a lease is not enough.
- [client-go leaderelection](https://pkg.go.dev/k8s.io/client-go/tools/leaderelection)
  States that it does not provide fencing. Use for: what Kubernetes guarantees.
- [Crossplane: managed resources](https://docs.crossplane.io/latest/managed-resources/managed-resources/)
  `external-create-pending` and stopping on unknown results. Use for: the pattern in production.
- [Amazon Builders' Library: Leader election](https://aws.amazon.com/builders-library/leader-election-in-distributed-systems/) and [Making retries safe](https://aws.amazon.com/builders-library/making-retries-safe-with-idempotent-APIs/)
  Use for: lessons 9, 19 and 23.
- [Kubernetes: force-deleting StatefulSet pods](https://kubernetes.io/docs/tasks/run-application/force-delete-stateful-set-pod/) and [API concepts](https://kubernetes.io/docs/reference/using-api/api-concepts/)
  A deleted pod object does not mean a stopped service instance. Use for: lesson 9.
- [PostgreSQL: explicit locking](https://www.postgresql.org/docs/current/explicit-locking.html)
  Advisory and row locks end with the session. Use for: lesson 15.
- [PostgreSQL: synchronous replication](https://www.postgresql.org/docs/current/warm-standby.html#SYNCHRONOUS-REPLICATION)
  When a failover can lose committed rows. Use for: lesson 25.
- [Neon RFC: generation numbers](https://github.com/neondatabase/neon/blob/main/docs/rfcs/025-generation-numbers.md)
  Generations that stop a stale owner. Use for: lessons 12 and 24.
- [turbopuffer: control plane](https://turbopuffer.com/blog/control-plane)
  A leaderless control plane driven by desired state. Use for: lesson 24.
- [EC2: idempotency of RunInstances](https://docs.aws.amazon.com/AWSEC2/latest/APIReference/Run_Instance_Idempotency.html)
  Client tokens make a create safe to retry. Use for: lesson 23.

### Wisdom (Communities)

- [Quint Telegram group](https://t.me/quint_lang) and [Zulip stream](https://informal-systems.zulipchat.com/#narrow/stream/378959-quint)
  Linked from the Quint README. Use for: quick questions to the maintainers.
- [Quint GitHub Discussions](https://github.com/quint-co/quint/discussions)
  Use for: asking for a review of a spec.

### Gaps

- No source yet that models, in Quint or TLA+, a database losing commits during failover; lesson 25 builds its own.

## Editing the course

The pages and exercise files are generated. Edit the sources in `course-src/`, then rebuild:

| Source | Generates | Command |
|---|---|---|
| `course-src/site/NN.md`, `refN.md` | `index.html`, `lessons/`, `reference/` | `cd course-src/site && npm install && node gen.mjs` |
| `course-src/models/NN/*.qnt` | `solutions/` | `node course-src/models/build.mjs` |
| `course-src/models/NN/*.qnt` | `solutions/` and `exercises/` | `node course-src/models/build.mjs --exercises` |

In the model sources, lines between `//S` and `//T` are the solution and lines between `//T` and `//E` are the starter. `--exercises` overwrites `exercises/`, including any work in it.

Lesson Markdown supports these blocks besides normal Markdown:

- ```` ```quiz ````: `Q:` question, `C:` optional name of a code block to show, `-` wrong option, `*` correct option, `W:` explanation. All options of a question must have the same number of words.
- ```` ```trace ````: a JSON list of steps `{"a": action, "s": changed fields, "n": note, "bad": ["field"]}`.
- ```` ```fsm ````: a JSON state diagram, described at the top of `course-src/site/fsm.mjs`.
- ```` ```seq ````: a JSON sequence diagram, described at the top of `course-src/site/seq.mjs`.
- ```` ```map ````: a JSON map of the parts of the system and the state each part holds, described at the top of `course-src/site/map.mjs`. Lesson 1 draws the first one; a lesson that adds a part draws it again with the new parts in colour.
- `:::exercise N.M Title` … `:::`: an exercise box. Write each step as a numbered item with its full command and a paragraph that starts with `**Expected:**`.
- `:::example Title` … `:::`: an example box. Not inside an exercise or a note.
- `:::note Title` … `:::`: a note box.
- `[[term]]` or `[[shown text|term]]`: defines a term at its first use. It is highlighted and listed in `reference/glossary.html`. Each term may be defined only once in the course.
- ```` ```quint NAME ````: names a code block. A quiz line `C: NAME` after `Q:` adds a "Show code" link that shows this block.

After a change, run `node course-src/site/check-quizzes.cjs` and `./check all --solutions`.
