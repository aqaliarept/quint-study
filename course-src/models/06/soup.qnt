// Exercise 6.1: one variable per part, several sets. Run: ./check 6.1
// A token is a single-use permission to send one create request.
module soup {
  var database: { counter: int }                       // last token issued
  var service: { ready: Set[int] }                     // issued, not sent yet
  // sent, outcome unknown to us; success replies on their way back
  var network: {
    inFlight: Set[int],
    ok: Set[int],
  }
  var provider: { created: int }                       // what really exists at the provider

  pure val Tokens = 1.to(3)

  action init = all {
    database' = { counter: 0 },
    service' = { ready: Set() },
    network' = {
      inFlight: Set(),
      ok: Set(),
    },
    provider' = { created: 0 },
  }

  action databaseIssuesToken = all {
    database.counter < 3,
    database' = { counter: database.counter + 1 },
    service' = { ready: service.ready.union(Set(database.counter + 1)) },
    network' = network,
    provider' = provider,
  }

  // The service sends the create request that carries token t.
  action serviceSends(t) = all {
//S
    service.ready.contains(t),
    database' = database,
    service' = { ready: service.ready.exclude(Set(t)) },
    network' = {
      ...network,
      inFlight: network.inFlight.union(Set(t)),
    },
    provider' = provider,
//T
//~    false, // TODO guard
//~    // TODO update
//~    database' = database,
//~    service' = service,
//~    network' = network,
//~    provider' = provider,
//E
  }

  // The provider executes request t and answers with a success reply.
  action providerCreates(t) = all {
//S
    network.inFlight.contains(t),
    database' = database,
    service' = service,
    network' = {
      inFlight: network.inFlight.exclude(Set(t)),
      ok: network.ok.union(Set(t)),
    },
    provider' = { created: provider.created + 1 },
//T
//~    false, // TODO guard
//~    // TODO update
//~    database' = database,
//~    service' = service,
//~    network' = network,
//~    provider' = provider,
//E
  }

  action step = {
    nondet t = Tokens.oneOf()
    any {
      databaseIssuesToken,
      serviceSends(t),
      providerCreates(t),
    }
  }

  // A token is never in two places at once.
//S
  invariant singleUse = and {
    service.ready.intersect(network.inFlight) == Set(),
    service.ready.intersect(network.ok) == Set(),
    network.inFlight.intersect(network.ok) == Set(),
  }
//T
//~  invariant singleUse = true // TODO: use intersect
//E
}
