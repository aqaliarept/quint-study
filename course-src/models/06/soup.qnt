// Exercise 6.1: one record, several sets. Run: ./check 6.1
// A token is a single-use permission to send one create request.
module soup {
  type State = {
    counter: int,          // last token issued
    ready: Set[int],       // issued, not sent yet
    inFlight: Set[int],    // sent, outcome unknown to us
    ok: Set[int],          // success replies on their way back
    created: int,          // what really exists at the provider
  }
  var s: State

  pure val Tokens = 1.to(3)

  action init = s' = { counter: 0, ready: Set(), inFlight: Set(), ok: Set(), created: 0 }

  action issue = all {
    s.counter < 3,
    s' = { ...s, counter: s.counter + 1, ready: s.ready.union(Set(s.counter + 1)) },
  }

  // Token t leaves `ready` and enters `inFlight`.
  action send(t) = all {
//S
    s.ready.contains(t),
    s' = { ...s, ready: s.ready.exclude(Set(t)), inFlight: s.inFlight.union(Set(t)) },
//T
    false, // TODO guard
    s' = { ...s, counter: s.counter }, // TODO update
//E
  }

  // Token t leaves `inFlight` and enters `ok`; one more resource exists.
  action apiCreate(t) = all {
//S
    s.inFlight.contains(t),
    s' = { ...s, inFlight: s.inFlight.exclude(Set(t)), ok: s.ok.union(Set(t)), created: s.created + 1 },
//T
    false, // TODO guard
    s' = { ...s, counter: s.counter }, // TODO update
//E
  }

  action step = {
    nondet t = Tokens.oneOf()
    any { issue, send(t), apiCreate(t) }
  }

  // A token is never in two places at once.
//S
  invariant singleUse = and {
    s.ready.intersect(s.inFlight) == Set(),
    s.ready.intersect(s.ok) == Set(),
    s.inFlight.intersect(s.ok) == Set(),
  }
//T
  invariant singleUse = true // TODO: use intersect
//E
}
