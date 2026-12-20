# Learn Quint by example

A self-contained course in 27 short lessons. You learn Quint on real-world failures (lost messages, frozen and returning machines, vanishing locks, databases that lose commits), and at the end you design and check a cloud provisioning protocol on your own.

## Getting started

Open `index.html` in a browser and start with lesson 1. Exercises are in `exercises/`, worked answers in `solutions/`. Check your work from this folder:

```bash
./check 1.1                # one exercise
./check 1                  # a whole lesson
./check 1 --solutions      # grade the reference answers
```

Open the folder in the dev container (`.devcontainer/`). It installs Quint and Java 21, which `quint verify` needs.

Reference pages are in `reference/`: a Quint cheat sheet, protocol patterns, and a design review checklist.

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
  A deleted pod object does not mean a stopped process. Use for: lesson 9.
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

- ```` ```quiz ````: `Q:` question, `-` wrong option, `*` correct option, `W:` explanation. All options of a question must have the same number of words.
- ```` ```trace ````: a JSON list of steps `{"a": action, "s": changed fields, "n": note, "bad": ["field"]}`.
- ```` ```fsm ````: a JSON state diagram, described at the top of `course-src/site/fsm.mjs`.
- `:::exercise N.M Title` … `:::`: an exercise box.

After a change, run `node course-src/site/check-quizzes.cjs` and `./check all --solutions`.
