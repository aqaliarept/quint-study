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

  // The service sends the create request that carries token t.
  action send(t) = all {
    false, // TODO guard
    s' = { ...s }, // TODO update
  }

  // The provider executes request t and answers with a success reply.
  action apiCreate(t) = all {
    false, // TODO guard
    s' = { ...s }, // TODO update
  }

  action step = {
    nondet t = Tokens.oneOf()
    any { issue, send(t), apiCreate(t) }
  }

  // A token is never in two places at once.
  invariant singleUse = true // TODO: use intersect
}
