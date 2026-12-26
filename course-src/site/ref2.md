title: Provisioning protocol patterns
---
The design decisions behind the provisioning protocol, in the order to make them.

## 1. Modeled state and its visibility

| Part | In the model | Who can see it |
|---|---|---|
| Leadership | `leaseOwner`, `epoch`, `localEpoch` | each service instance sees only its own `localEpoch` |
| Resource record | `phase`, `counter` | any service instance, inside a transaction |
| Network | `ready`, `inFlight`, `ok`, `failed` | nobody directly |
| Outside world | `created` | **invariants only, never a guard** |

## 2. Step granularity

One action per thing that happens without interruption. One DB transaction is one action. A DB write plus an HTTP call is two. Sending, taking effect and hearing back are three.

## 3. The phases

| From | Event | To |
|---|---|---|
| `Idle` | reserve: epoch matches, transaction commits | `Busy` |
| `Busy` | timeout | `Unknown` |
| `Busy`, `Unknown` | confirmed success of the token in `counter` | `Created` |
| `Busy`, `Unknown` | confirmed definitive failure of the token in `counter` | `Idle` |
| `Unknown` | timeout, new leader, new epoch, restart | **`Unknown`** |

## 4. What each mechanism protects against

| Mechanism | Stops | Does not stop |
|---|---|---|
| Lease | most duplicate work | a paused old leader |
| Epoch check in the DB | old leaders getting new permissions | a request already permitted |
| Persistent `Busy` | a second request while one may be alive | waiting forever |
| Single-use token | sending one permission twice | a retry with a new token |
| Idempotency key | one operation taking effect twice | two different operations in conflict |

## 5. Properties to write

```quint
invariant noDuplicateResource = provider.created <= 1
invariant effectBudget = provider.created + service.ready.size() + network.inFlight.size() <= 1
observation blockedAfterFailover = staleLeaderExists and database.phase == Unknown
```

Then add a known bug (`operatorResets`) and check that the tool reports a violation. If it does not, the model or the invariant is too weak.

## 6. Faults checklist

- crash after commit, before send: `ready` loses the token
- request is slow: `inFlight` outlives the timeout and the leader
- reply lost: `ok` or `failed` loses the entry
- lease expires: owner cleared, `localEpoch` unchanged
- not covered by these models: a database that loses commits, or a client that bypasses the protocol

## 7. State the result with its bounds

"For *N* pods, *E* epochs and *A* attempts, every reachable state satisfies *I*, assuming a database that never loses a commit."
