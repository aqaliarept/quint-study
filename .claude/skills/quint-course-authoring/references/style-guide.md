# Writing style: the Kleppmann-like investigation

The lessons read like Martin Kleppmann's blog posts, for example
["How to do distributed locking"](https://martin.kleppmann.com/2016/02/08/how-to-do-distributed-locking.html):
an engineer works through a real design with the reader, tries it, finds where it breaks, and
says plainly what to do. The finished reference lessons are `course-src/site/09.md` (protocol)
and `course-src/site/02.md` and `17.md` (several designs tested one by one). Read 09.md in
full before you write a protocol lesson.

## Voice

- "We" for the authors, never "I", "my" or "me". "You" for the reader. "Let's …" is fine.
- Medium-length explanatory sentences, now and then a short one for emphasis. Confident and
  precise. Dry humour at most, and rarely.
- Concrete over abstract: name the actor, the action, the value, the consequence.
- Plain engineering prose: what happens, why, what to do.

## The shape of a protocol lesson

1. **The situation.** Start from a concrete need of the running example, in a few sentences.
   > Our service runs as several service instances in Kubernetes, all with the same code. We
   > want exactly one of them, the leader, to do the work.
2. **A fair presentation of the design.** Say why it is reasonable, then name the
   weak point only as a question or a neutral fact, not as the answer.
   > This is a good design, and it works most of the time. The weak point is the phrase "if the
   > leader stops renewing".

   > We like this rule: it is cheap, it uses a system we already depend on, and it sounds
   > right: a pod that does not exist cannot be running.
3. **The model.** What is modelled, a state table (`Variable | Part of the real system | What it
   holds`), a map, and "We make these assumptions:" stated positively.
4. **The requirement in plain English.** Give the formal property, then restate it:
   > The property we care about is `oneActingLeader`: no two distinct service instances both
   > have `acting` set to `true`. In plain English, at most one service instance acts as leader
   > at any moment.
5. **The reader checks it.** An exercise: predict, run TLC, read the counterexample backwards.
   No result in the text before this (see "No spoilers" in SKILL.md).
6. **The failure, inside the answer.** A numbered timeline with named actors, each step one
   event, then a plain outcome. A table of states by step may follow.
   > 1. Service instance 1 acquires the lease and starts acting as leader.
   > 2. Its lease expires. Service instance 1 is still running and does not know.
   > 3. An operator force-deletes the pod of service instance 1. The pod object is gone; the
   >    container is not.
   > 4. Service instance 2 reads the API, gets a 404 and becomes the leader.
   >
   > After step 4, both service instances act as leader. The rule did exactly what we asked of
   > it, and we still have split-brain.
7. **The next design**, under a heading of its own (see "Naming a design"), presented fairly
   again, checked again.
8. **"## So what should you do?"** Advice split by purpose, grounded only in what the lesson
   showed:
   > It depends on what the leader is for. If leadership only avoids duplicated work, a lease on
   > its own is fine … If two leaders can corrupt something, you need evidence that the old one
   > has stopped …

### Naming a design

Never number designs ("Solution 1", "Solution 2") and never judge them before the check ("naïve",
"proposal", "unsafe", "broken", "the fix"). Name the section after the design, as Kleppmann does
("Protecting a resource with a lock", "Making the lock safe with fencing", "Using time to solve
consensus"): a gerund phrase that gives the **goal and the means**, in concrete words of the
domain. Headings name no vendor or product (no "EC2", "Kubernetes"): say "the provider", "the
cluster"; the vendor belongs in the text.

- Good: "Preventing a second create with a tag lookup", "Letting the provider deduplicate with a
  client token", "Recording the request in a database before the call", "Waiting for the machine to
  power off", "Numbering every request with one counter".
- Bad: "Solution 2", "A naïve approach", "Why the tag fails", "Writing down the intent" (abstract
  noun instead of the mechanism), "The tag" (no goal).
- A heading may state the failure only after the reader has seen it, e.g. in the answer or a
  later section ("Breaking Redlock with bad timings").
- Exercise titles mirror the heading with "Check …": "2.2 Check the tag lookup". In prose refer
  to a design by its mechanism ("the tag lookup", "the counter-only design"), not by a number.
- A short question is fine for a section that is not a design ("Should you retry on a
  timeout?", "What does the service know after a timeout?").

Headings are short, sentence case (only the first word and names capitalised), and may be
questions: "Is the old leader really gone?", "Should you retry on a timeout?", "Which key?".

## Turns, used sparingly

- "You might think … Unfortunately …": at most once per lesson, and in no more than about one
  lesson in three across the course (currently it is overused). Prefer the bold-question
  objection or a plain statement of the case. "Unfortunately" takes no comma.
  > You might think that service instance 2 could check `connection.isValid()` before the call.
  > Unfortunately the session can end right after the check, as in lesson 12.
- "The trouble is …", "The weak point is …", "Let's …": at most one or two stock turns per
  lesson in total. Vary them; never two in a row; never a templated opening repeated across
  lessons.
- A bold question as a paragraph lead-in for an objection: "**Doesn't the refusal fix it?**"
- Rhetorical questions sparingly.
- Don't echo a memorable sentence of another lesson ("The rule did exactly what we asked of it,
  and we still have split-brain" belongs to lesson 9).

## Language lessons

Lessons 4, 5, 8, 10, 11, 13, 14, 16 and 26 teach constructs. Same voice, practical tutorial:
"Let's say we want …", "you write …", show the construct, say what it does, then practice.
Explaining a construct before the exercise is teaching, not a spoiler.

## Banned

- Slogans and paired-contrast aphorisms: "X, not Y.", "The guard is the mechanism; the
  invariant is the requirement.", "Repeat the update, never the HTTP call."
- The aphoristic setup + pivot: "A protocol that never creates anything satisfies every safety
  invariant, but it is useless. A model can have the same defect." Write the concrete case:
  "If no action can create the resource, `noDuplicateResource` holds in every state, and TLC
  reports `[ok]` for a model that never provisions anything."
- Metaphors and poetic phrasing.
- "Captain obvious" remarks about the course's own conventions ("the same name in every lesson",
  "as in lesson 7, one field per part", explaining a naming scheme); reassurance ("which is the
  intended result", "so you can concentrate on the constructs"); restating the sentence or
  table just before.
- A sentence that starts with inline code. Write "The action `x` …".
- "I", "my", "me".
- Assumptions written as omissions ("the model does not say which …"). Say what it contains.
- Stating a flaw, a counterexample or a fix before the reader checks it (SKILL.md, "No
  spoilers").

## Facts

- Every technical claim must be true and checked: run quint/TLC for model claims, cite a real
  source for platform claims (with a link and, where useful, a short quote).
- TLC traces are "one trace that TLC prints (other runs can differ)".
- When editing style, change wording only; keep every fact, number, action name and output.

## Self-check before you finish

- Search the lesson for `\bI\b|\bmy\b|\bme\b`, "Unfortunately,", count "Let's" / "You might".
- Read each Expected line and each step question: does it reveal the result?
- Read the win line and headings: do they say what the reader does, not what they will find?
- Run `scripts/verify-protected.cjs NN` and check that every listed change is intended.
