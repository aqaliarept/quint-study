// Exercises 7.1 and 7.2: faults are ordinary actions.
// Run: ./check 7.1   then   ./check 7.2
module faults {
  type Phase = Idle | Busy | Unknown | Created

  // the resource record
  var database: {
    phase: Phase,
    counter: int,
  }
  var service: { ready: Set[int] }                                   // the memory of the service
  // requests and replies
  var network: {
    inFlight: Set[int],
    ok: Set[int],
    failed: Set[int],
  }
  var provider: { created: int }                                     // the resources that exist

  pure val Tokens = 1.to(3)

  action init = all {
    database' = {
      phase: Idle,
      counter: 0,
    },
    service' = { ready: Set() },
    network' = {
      inFlight: Set(),
      ok: Set(),
      failed: Set(),
    },
    provider' = { created: 0 },
  }

  action serviceReserves = all {
    database.phase == Idle,
    database.counter < 3,
    database' = {
      phase: Busy,
      counter: database.counter + 1,
    },
    service' = { ready: service.ready.union(Set(database.counter + 1)) },
    network' = network,
    provider' = provider,
  }
  action serviceSends(t) = all {
    service.ready.contains(t),
    database' = database,
    service' = { ready: service.ready.exclude(Set(t)) },
    network' = {
      ...network,
      inFlight: network.inFlight.union(Set(t)),
    },
    provider' = provider,
  }
  action providerCreates(t) = all {
    network.inFlight.contains(t),
    database' = database,
    service' = service,
    network' = {
      ...network,
      inFlight: network.inFlight.exclude(Set(t)),
      ok: network.ok.union(Set(t)),
    },
    provider' = { created: provider.created + 1 },
  }
  action serviceReadsSuccess(t) = all {
    t == database.counter,
    network.ok.contains(t),
    database.phase.in(Set(Busy, Unknown)),
    database' = {
      ...database,
      phase: Created,
    },
    service' = service,
    network' = {
      ...network,
      ok: network.ok.exclude(Set(t)),
    },
    provider' = provider,
  }

  // --- 7.1: three faults ---

  // The service crashes after the database commit and before it sends the request.
  action serviceCrashesBeforeSend(t) = all {
//S
    service.ready.contains(t),
    database' = database,
    service' = { ready: service.ready.exclude(Set(t)) },
    network' = network,
    provider' = provider,
//T
//~    false, // TODO
//~    database' = database,
//~    service' = service,
//~    network' = network,
//~    provider' = provider,
//E
  }

  // The reply to request t is lost in the network, or the service crashes
  // while it waits for the reply.
  action replyLost(t) = all {
//S
    network.ok.contains(t) or network.failed.contains(t),
    database' = database,
    service' = service,
    network' = {
      ...network,
      ok: network.ok.exclude(Set(t)),
      failed: network.failed.exclude(Set(t)),
    },
    provider' = provider,
//T
//~    false, // TODO
//~    database' = database,
//~    service' = service,
//~    network' = network,
//~    provider' = provider,
//E
  }

  // The service stops waiting for the reply.
  action timeoutFires = all {
//S
    database.phase == Busy,
    database' = {
      ...database,
      phase: Unknown,
    },
    service' = service,
    network' = network,
    provider' = provider,
//T
//~    false, // TODO
//~    database' = database,
//~    service' = service,
//~    network' = network,
//~    provider' = provider,
//E
  }

  // --- 7.2: definitive failure ---

  // The provider refuses request t for good.
  action providerRefuses(t) = all {
//S
    network.inFlight.contains(t),
    database' = database,
    service' = service,
    network' = {
      ...network,
      inFlight: network.inFlight.exclude(Set(t)),
      failed: network.failed.union(Set(t)),
    },
    provider' = provider,
//T
//~    false, // TODO
//~    database' = database,
//~    service' = service,
//~    network' = network,
//~    provider' = provider,
//E
  }

  // The service reads a refusal for request t.
  action serviceReadsRefusal(t) = all {
//S
    t == database.counter,
    network.failed.contains(t),
    database.phase.in(Set(Busy, Unknown)),
    database' = {
      ...database,
      phase: Idle,
    },
    service' = service,
    network' = network,
    provider' = provider,
//T
//~    false, // TODO
//~    database' = database,
//~    service' = service,
//~    network' = network,
//~    provider' = provider,
//E
  }

  action step = {
    nondet t = Tokens.oneOf()
    any {
      serviceReserves,
      serviceSends(t),
      providerCreates(t),
      providerRefuses(t),
      serviceReadsSuccess(t),
      serviceReadsRefusal(t),
      serviceCrashesBeforeSend(t),
      replyLost(t),
      timeoutFires,
    }
  }

  invariant noDuplicateResource = provider.created <= 1
  observation provisioned = database.phase == Created   // the work can be done
}
