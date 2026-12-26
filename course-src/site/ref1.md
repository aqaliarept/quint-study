title: Quint cheat sheet
---
Written for Quint 0.35. Full reference: [language manual](https://quint.sh/docs/lang), [built-in operators](https://quint.sh/docs/builtin).

## Commands

```bash
quint typecheck f.qnt                          # syntax, types, missing updates
quint run f.qnt                                # sample traces, check invariants, count observations
quint run f.qnt --invariant='x <= 1'           # check any expression
quint run f.qnt --observation=name             # show one trace that reaches it
quint run f.qnt --step=unsafeStep              # use another step action
quint run f.qnt --max-steps=50 --seed=0x2f     # longer traces; replay a trace
quint test fTest.qnt                           # every run named ...Test
quint verify f.qnt --backend=tlc               # every reachable state (Java 21)
quint verify f.qnt --backend=tlc --invariant=i # check only invariant i
quint verify f.qnt --backend=tlc --step=unsafeStep --invariant=i   # another step action
quint verify f.qnt --backend=tlc --temporal=p --no-invariant   # liveness only, skip the invariants
quint verify f.qnt --backend=tlc --observation=name  # [observed] and a trace, or [not observed]: unreachable
quint -r f.qnt::moduleName                     # REPL
```

## Definitions

| Form | Meaning |
|---|---|
| `type Phase = Idle \| Busy` | enum: a type with exactly these values |
| `type Reply = Full \| Seat(int)` | sum type: `Seat` carries an `int` |
| `type R = { n: int, seen: Set[int] }` | record |
| `var database: R` | state variable, one for each part of the system |
| `pure val Max = 3` | constant |
| `pure def f(x) = x + 1` | function that cannot see the state |
| `val full = database.n == Max`, `def has(t) = ...` | reads the state |
| `action a(t) = all { guard, database' = ..., network' = ... }` | changes the state |
| `invariant i = ...` | must hold in every state |
| `observation o = ...` | should be reached |
| `run xTest = init.then(a)` | scenario |
| `temporal p = always(...)` | property of whole behaviours |

## Actions

```quint
all { g1, g2, database' = ..., network' = ... }   // all must succeed; every variable is assigned
any { a, b }                                      // one of them happens
nondet t = S.oneOf()                              // scheduler picks; S must not be empty
database' = { ...database, n: database.n + 1 }    // change one field, keep the rest
network' = network                                // leave a variable unchanged
```

```quint
match r { | Seat(n) => n | Full => 0 }  // one branch per case; `_` matches the rest
```

## Logic

`and`  `or`  `not(p)`  `implies`  `iff`  `==`  `!=`  `and { p, q }`  `or { p, q }`  `if (p) a else b`

## Sets

| | |
|---|---|
| `Set(1, 2)`, `1.to(3)`, `Set()` | build |
| `S.contains(x)`, `x.in(S)`, `S.size()` | ask |
| `S.union(T)`, `S.exclude(T)`, `S.intersect(T)` | combine |
| `S.filter(x => p)`, `S.map(x => e)` | transform |
| `S.exists(x => p)`, `S.forall(x => p)` | quantify |
| `tuples(S, T)` | all pairs |

## Maps and lists

| | |
|---|---|
| `K.mapBy(k => 0)`, `Map(1 -> 5)` | build; type is `int -> int` |
| `m.get(k)`, `m.keys()` | read; a missing key is an error |
| `m.set(k, v)`, `m.setBy(k, old => old + 1)` | update an existing key |
| `m.put(k, v)` | add or update |
| `List(1, 2)`, `l.append(3)`, `l[0]`, `l.length()`, `l.indices()` | lists start at 0 |

## Runs and temporal

```quint
init.then(a).expect(p).then(b.fail())        // fail() goes last
3.reps(i => a)                               // repeat
always(p)   eventually(p)   a.weakFair(s)    // temporal only
```

## Common errors

| Message or symptom | Usual cause |
|---|---|
| `did you mean '=='` | one `=` in a guard |
| `Expected [phase] and [phase,uses] to be the same` | an action does not assign every variable: add `uses' = uses` |
| `Cannot continue in then` | that action is disabled: its guard is false |
| `[ok]`, but very short traces | the model gets stuck: add observations |
| TLC never finishes | infinite states: bound your counters |
| `UnsupportedClassVersionError` | Java older than 21: rebuild the dev container |
