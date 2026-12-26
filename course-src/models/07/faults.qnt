// Exercises 7.1 and 7.2: faults are ordinary actions.
// Run: ./check 7.1   then   ./check 7.2
module faults {
  type Phase = Idle | Busy | Unknown | Created

  // One field for each part of the system. An action names the parts it changes
  // and copies the others with ...s.
  type State = {
    database: { phase: Phase, counter: int, active: int },             // the resource record
    service: { ready: Set[int] },                                      // the memory of the service
    network: { inFlight: Set[int], ok: Set[int], failed: Set[int] },   // requests and replies
    provider: { created: int },                                        // the resources that exist
  }
  var s: State

  pure val Tokens = 1.to(3)

  action init = s' = {
    database: { phase: Idle, counter: 0, active: 0 },
    service: { ready: Set() },
    network: { inFlight: Set(), ok: Set(), failed: Set() },
    provider: { created: 0 },
  }

  action serviceReserves = all {
    s.database.phase == Idle, s.database.counter < 3,
    s' = { ...s,
      database: { phase: Busy, counter: s.database.counter + 1, active: s.database.counter + 1 },
      service: { ready: s.service.ready.union(Set(s.database.counter + 1)) },
    },
  }
  action serviceSends(t) = all {
    s.service.ready.contains(t),
    s' = { ...s,
      service: { ready: s.service.ready.exclude(Set(t)) },
      network: { ...s.network, inFlight: s.network.inFlight.union(Set(t)) },
    },
  }
  action providerCreates(t) = all {
    s.network.inFlight.contains(t),
    s' = { ...s,
      network: { ...s.network, inFlight: s.network.inFlight.exclude(Set(t)), ok: s.network.ok.union(Set(t)) },
      provider: { created: s.provider.created + 1 },
    },
  }
  action serviceReadsSuccess(t) = all {
    t == s.database.active, s.network.ok.contains(t), s.database.phase.in(Set(Busy, Unknown)),
    s' = { ...s,
      database: { ...s.database, phase: Created, active: 0 },
      network: { ...s.network, ok: s.network.ok.exclude(Set(t)) },
    },
  }

  // --- 7.1: three faults ---

  // The service crashes after the database commit and before it sends the request.
  action serviceCrashesBeforeSend(t) = all {
//S
    s.service.ready.contains(t),
    s' = { ...s, service: { ready: s.service.ready.exclude(Set(t)) } },
//T
    false, s' = { ...s }, // TODO
//E
  }

  // The reply to request t is lost in the network, or the service crashes
  // while it waits for the reply.
  action replyLost(t) = all {
//S
    s.network.ok.contains(t) or s.network.failed.contains(t),
    s' = { ...s,
      network: { ...s.network, ok: s.network.ok.exclude(Set(t)), failed: s.network.failed.exclude(Set(t)) },
    },
//T
    false, s' = { ...s }, // TODO
//E
  }

  // The service stops waiting for the reply.
  action timeoutFires = all {
//S
    s.database.phase == Busy,
    s' = { ...s, database: { ...s.database, phase: Unknown } },
//T
    false, s' = { ...s }, // TODO
//E
  }

  // --- 7.2: definitive failure ---

  // The provider refuses request t for good.
  action providerRefuses(t) = all {
//S
    s.network.inFlight.contains(t),
    s' = { ...s,
      network: { ...s.network, inFlight: s.network.inFlight.exclude(Set(t)), failed: s.network.failed.union(Set(t)) },
    },
//T
    false, s' = { ...s }, // TODO
//E
  }

  // The service reads a refusal for request t.
  action serviceReadsRefusal(t) = all {
//S
    t == s.database.active, s.network.failed.contains(t), s.database.phase.in(Set(Busy, Unknown)),
    s' = { ...s, database: { ...s.database, phase: Idle, active: 0 } },
//T
    false, s' = { ...s }, // TODO
//E
  }

  action step = {
    nondet t = Tokens.oneOf()
    any {
      serviceReserves, serviceSends(t), providerCreates(t), providerRefuses(t),
      serviceReadsSuccess(t), serviceReadsRefusal(t),
      serviceCrashesBeforeSend(t), replyLost(t), timeoutFires,
    }
  }

  invariant noDuplicateResource = s.provider.created <= 1
  // The resource record waits for a request exactly when it holds the request's token.
  invariant activeMeansWaiting = (s.database.active != 0) iff s.database.phase.in(Set(Busy, Unknown))
  observation provisioned = s.database.phase == Created   // the work can be done
}
