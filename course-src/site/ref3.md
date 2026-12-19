title: Design review checklist
---
Use this checklist for any service that creates external resources. Answer each question with one sentence you can justify in a design review. The last column gives the lesson that explains the issue.

## Leadership

| Question | Common mistake | Lesson |
|---|---|---|
| Can two leaders act at once? | Assuming the lease prevents it | 7 |
| How do you know the old leader stopped? | Trusting a 404, node status or a pod deletion | 7 |
| What identifies an owner? | Pod UID: a container can restart inside the same pod | 7 |
| What happens if the coordinator is unreachable? | Continuing instead of failing closed | 7 |
| Where does the epoch come from, and can it ever go back? | Counters that reset when an object is recreated | 8 |
| Who may issue a new epoch? | A pod that promotes itself after `StaleLeader` | 11 |
| What can the old leader do before activation? | Assuming election takes effect instantly | 11 |

## Permission to act

| Question | Common mistake | Lesson |
|---|---|---|
| Are the check and the effect atomic? | Checking just before sending | 8 |
| Is `Busy` committed before the request leaves? | Holding a transaction open during the call | 10 |
| Can a stale leader get a *new* permission? | A counter without an epoch | 11 |
| Can one permission be used twice? | Automatic HTTP retries | 14 |
| What if the commit reply is lost? | Trusting `RETURNING` before the commit is confirmed | 14 |
| What does a restarted process do with its own row? | Carrying on as if nothing was sent | 14 |
| Can anything call the API around the protocol? | Credentials left in the pods | 12 |

## Uncertain outcomes

| Question | Common mistake | Lesson |
|---|---|---|
| What happens on a timeout? | Releasing the lock by timer | 12 |
| What counts as finished? | Treating `202 Accepted` or a closed connection as the end | 6 |
| May the old leader record its result after a change of leader? | Comparing with the current epoch, which blocks the row forever | 11 |
| Who resolves `Unknown`, and with what evidence? | "It isn't there, so let's retry" | 15 |
| What is promised to users? | Promising automatic completion with a black-box API | 16 |

## Retries and concurrency

| Question | Common mistake | Lesson |
|---|---|---|
| What is in the idempotency key? | Epoch or attempt number | 17 |
| How long, where, and for which parameters is the key valid? | Assuming "forever and everywhere" | 17 |
| Can two *different* operations conflict? | Expecting the key to order them | 17 |
| Can an old desired state overwrite a newer one? | "It's idempotent, so it's safe" | 18 |
| What does one stuck operation block? | A single global lock | 18 |

## Foundations

| Question | Common mistake | Lesson |
|---|---|---|
| Can failover lose a commit? | Asynchronous replication | 19 |
| Can two databases accept writes? | Failover without fencing the old primary | 19 |
| What happens after restoring a backup? | Epochs and counters that repeat | 19 |
| For which limits was the model checked? | Saying "proved" without the bounds | 9 |
| Does the model find the bug if you add it on purpose? | Trusting a green result from a weak invariant | 2, 13 |
| Does every action actually happen in the model? | A model that is safe because it is stuck | 3 |
