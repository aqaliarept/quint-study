// Exercise 6.1: one record, several sets. Run: ./check 6.1
// A token is a single-use permission to send one create request.
module soup {
  // One field for each part of the system. An action names the parts it changes
  // and copies the others with ...s.
  type State = {
    database: { counter: int },                       // last token issued
    service: { ready: Set[int] },                     // issued, not sent yet
    network: { inFlight: Set[int], ok: Set[int] },    // sent, outcome unknown to us; success replies on their way back
    provider: { created: int },                       // what really exists at the provider
  }
  var s: State

  pure val Tokens = 1.to(3)

  action init = s' = {
    database: { counter: 0 },
    service: { ready: Set() },
    network: { inFlight: Set(), ok: Set() },
    provider: { created: 0 },
  }

  action databaseIssuesToken = all {
    s.database.counter < 3,
    s' = { ...s,
      database: { counter: s.database.counter + 1 },
      service: { ready: s.service.ready.union(Set(s.database.counter + 1)) },
    },
  }

  // The service sends the create request that carries token t.
  action serviceSends(t) = all {
    false, // TODO guard
    s' = { ...s }, // TODO update
  }

  // The provider executes request t and answers with a success reply.
  action providerCreates(t) = all {
    false, // TODO guard
    s' = { ...s }, // TODO update
  }

  action step = {
    nondet t = Tokens.oneOf()
    any { databaseIssuesToken, serviceSends(t), providerCreates(t) }
  }

  // A token is never in two places at once.
  invariant singleUse = true // TODO: use intersect
}
