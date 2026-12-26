// Exercise 20.1: "did my COMMIT succeed?"  Run: ./check 20.1
module commit {
  pure val ServiceInstances = Set(1, 2)

  // What a service instance's MEMORY says. A restart erases it.
  type Memory = Nothing | Asked | Unsure | MaySend | Sent | Restarted

  // One field for each part of the system. An action names the parts it changes
  // and copies the others with ...s.
  type State = {
    database: { record: int },          // the resource record: whose request reserved it, 0 = Idle
    instances: int -> { memory: Memory },  // the memory of each service instance
    service: { sent: int },             // requests sent so far, by all service instances (only for the bound)
    network: { inFlight: int },         // requests on their way to the provider
    provider: { created: int },         // the resources that exist
  }
  var s: State

  action init = s' = {
    database: { record: 0 },
    instances: ServiceInstances.mapBy(_ => { memory: Nothing }),
    service: { sent: 0 },
    network: { inFlight: 0 },
    provider: { created: 0 },
  }

  def memoryOf(p) = s.instances.get(p).memory
  def remember(p, m) = s.instances.set(p, { memory: m })

  // Service instance p sends COMMIT for its reservation and waits for the reply.
  action serviceCommits(p) = all {
    memoryOf(p) == Nothing, s' = { ...s, instances: remember(p, Asked) },
  }

  // The database commits, and service instance p hears about it.
  action commitAcknowledged(p) = all {
    memoryOf(p) == Asked, s.database.record == 0,
    s' = { ...s, database: { record: p }, instances: remember(p, MaySend) },
  }
  // The database commits, but the acknowledgement is lost.
  action commitAckLost(p) = all {
    memoryOf(p) == Asked, s.database.record == 0,
    s' = { ...s, database: { record: p }, instances: remember(p, Unsure) },
  }
  // The connection breaks before the commit. To service instance p this looks the same.
  action commitNeverHappened(p) = all {
    memoryOf(p) == Asked, s' = { ...s, instances: remember(p, Unsure) },
  }
  action commitRefused(p) = all {
    memoryOf(p) == Asked, s.database.record != 0, s' = { ...s, instances: remember(p, Nothing) },
  }

  // (a) Service instance p does not know whether its commit happened. It reconnects,
  //     reads the resource record, and finds its own reservation there.
  action serviceFindsOwnRecord(p) = all {
//S
    memoryOf(p) == Unsure, s.database.record == p,
    s' = { ...s, instances: remember(p, MaySend) },
//T
    false, s' = { ...s }, // TODO
//E
  }
  // (b) Service instance p does not know whether its commit happened. It reads the resource record,
  //     and the resource record is not its own reservation.
  action serviceFindsOtherRecord(p) = all {
//S
    memoryOf(p) == Unsure, s.database.record != p,
    s' = { ...s, instances: remember(p, Nothing) },
//T
    false, s' = { ...s }, // TODO
//E
  }

  // Bound: at most 2 requests are ever sent, so TLC finishes even when an
  // unsafe step sends again and again. A duplicate needs only 2.
  action serviceSends(p) = all {
    memoryOf(p) == MaySend, s.service.sent < 2,
    s' = { ...s,
      instances: remember(p, Sent),
      service: { sent: s.service.sent + 1 },
      network: { inFlight: s.network.inFlight + 1 },
    },
  }
  action providerCreates = all {
    s.network.inFlight > 0,
    s' = { ...s,
      network: { inFlight: s.network.inFlight - 1 },
      provider: { created: s.provider.created + 1 },
    },
  }
  action serviceRestarts(p) = all {
    memoryOf(p) != Restarted, s' = { ...s, instances: remember(p, Restarted) },
  }

  action step = {
    nondet p = ServiceInstances.oneOf()
    any {
      serviceCommits(p), commitAcknowledged(p), commitAckLost(p), commitNeverHappened(p),
      commitRefused(p), serviceFindsOwnRecord(p), serviceFindsOtherRecord(p), serviceSends(p),
      providerCreates, serviceRestarts(p), s' = s,
    }
  }

  // Tempting 1: "RETURNING gave me a number, so I can send."
  action serviceSendsWhileUnsure(p) = all {
    memoryOf(p) == Unsure, s.service.sent < 2,
    s' = { ...s,
      instances: remember(p, Sent),
      service: { sent: s.service.sent + 1 },
      network: { inFlight: s.network.inFlight + 1 },
    },
  }
  action hastyStep = { nondet p = ServiceInstances.oneOf() any { step, serviceSendsWhileUnsure(p) } }

  // Tempting 2: "I restarted, and the resource record is mine, so I carry on."
  action serviceResumesAfterRestart(p) = all {
    memoryOf(p) == Restarted, s.database.record == p,
    s' = { ...s, instances: remember(p, MaySend) },
  }
  action resumeStep = { nondet p = ServiceInstances.oneOf() any { step, serviceResumesAfterRestart(p) } }

  // (c) Resources that exist plus requests in flight: never more than one.
//S
  invariant oneEffect = s.provider.created + s.network.inFlight <= 1
//T
  invariant oneEffect = true // TODO
//E
}
