// Exercises 20.1 to 20.3: "did my COMMIT succeed?"
// 20.1: test the send with the returned number, unsureSendStep. 20.2: write the two recheck actions.
// 20.3: test resumeStep. Run: ./check 20.1, ./check 20.2, ./check 20.3
module commit {
  pure val ServiceInstances = Set(1, 2)

  // What a service instance's MEMORY says. A restart erases it.
  type Memory = Nothing | Asked | Unsure | MaySend | Sent | Restarted

  var database: { record: int }          // the resource record: the service instance whose request reserved it, 0 = Idle
  var instances: int -> { memory: Memory }  // the memory of each service instance
  var service: { sent: int }             // requests sent so far, by all service instances (only for the bound)
  var network: { inFlight: int }         // requests on their way to the provider
  var provider: { created: int }         // the resources that exist

  action init = all {
    database' = { record: 0 },
    instances' = ServiceInstances.mapBy(_ => { memory: Nothing }),
    service' = { sent: 0 },
    network' = { inFlight: 0 },
    provider' = { created: 0 },
  }

  def memoryOf(p) = instances.get(p).memory
  def remember(p, m) = instances.set(p, { memory: m })

  // Service instance p sends COMMIT for its reservation and waits for the reply.
  action serviceCommits(p) = all {
    memoryOf(p) == Nothing,
    database' = database,
    instances' = remember(p, Asked),
    service' = service,
    network' = network,
    provider' = provider,
  }

  // The database commits, and service instance p hears about it.
  action commitAcknowledged(p) = all {
    memoryOf(p) == Asked,
    database.record == 0,
    database' = { record: p },
    instances' = remember(p, MaySend),
    service' = service,
    network' = network,
    provider' = provider,
  }
  // The database commits, but the acknowledgement is lost.
  action commitAckLost(p) = all {
    memoryOf(p) == Asked,
    database.record == 0,
    database' = { record: p },
    instances' = remember(p, Unsure),
    service' = service,
    network' = network,
    provider' = provider,
  }
  // The UPDATE found the resource record Idle and returned a number, but the connection
  // breaks before the commit, and the database rolls back. To service instance p this looks
  // the same as commitAckLost.
  action commitNeverHappened(p) = all {
    memoryOf(p) == Asked,
    database.record == 0,
    database' = database,
    instances' = remember(p, Unsure),
    service' = service,
    network' = network,
    provider' = provider,
  }
  action commitRefused(p) = all {
    memoryOf(p) == Asked,
    database.record != 0,
    database' = database,
    instances' = remember(p, Nothing),
    service' = service,
    network' = network,
    provider' = provider,
  }

  // (a) Service instance p does not know whether its commit happened. It reconnects,
  //     reads the resource record, and finds its own reservation there.
  action serviceFindsOwnRecord(p) = all {
//S
    memoryOf(p) == Unsure,
    database.record == p,
    database' = database,
    instances' = remember(p, MaySend),
    service' = service,
    network' = network,
    provider' = provider,
//T
//~    false, // TODO
//~    database' = database,
//~    instances' = instances,
//~    service' = service,
//~    network' = network,
//~    provider' = provider,
//E
  }
  // (b) Service instance p does not know whether its commit happened. It reads the resource record,
  //     and the resource record is not its own reservation.
  action serviceFindsOtherRecord(p) = all {
//S
    memoryOf(p) == Unsure,
    database.record != p,
    database' = database,
    instances' = remember(p, Nothing),
    service' = service,
    network' = network,
    provider' = provider,
//T
//~    false, // TODO
//~    database' = database,
//~    instances' = instances,
//~    service' = service,
//~    network' = network,
//~    provider' = provider,
//E
  }

  // Bound: at most 2 requests are ever sent, so TLC finishes even when an
  // step sends again and again. A duplicate needs only 2.
  action serviceSends(p) = all {
    memoryOf(p) == MaySend,
    service.sent < 2,
    database' = database,
    instances' = remember(p, Sent),
    service' = { sent: service.sent + 1 },
    network' = { inFlight: network.inFlight + 1 },
    provider' = provider,
  }
  action providerCreates = all {
    network.inFlight > 0,
    database' = database,
    instances' = instances,
    service' = service,
    network' = { inFlight: network.inFlight - 1 },
    provider' = { created: provider.created + 1 },
  }
  action serviceRestarts(p) = all {
    memoryOf(p) != Restarted,
    database' = database,
    instances' = remember(p, Restarted),
    service' = service,
    network' = network,
    provider' = provider,
  }

  action step = {
    nondet p = ServiceInstances.oneOf()
    any {
      serviceCommits(p),
      commitAcknowledged(p),
      commitAckLost(p),
      commitNeverHappened(p),
      commitRefused(p),
      serviceFindsOwnRecord(p),
      serviceFindsOtherRecord(p),
      serviceSends(p),
      providerCreates,
      serviceRestarts(p),
      all {
        database' = database,
        instances' = instances,
        service' = service,
        network' = network,
        provider' = provider,
      },
    }
  }

  // Sending with the returned number: "RETURNING gave me a number, so I can send."
  action serviceSendsWhileUnsure(p) = all {
    memoryOf(p) == Unsure,
    service.sent < 2,
    database' = database,
    instances' = remember(p, Sent),
    service' = { sent: service.sent + 1 },
    network' = { inFlight: network.inFlight + 1 },
    provider' = provider,
  }
  action unsureSendStep = { nondet p = ServiceInstances.oneOf() any {
    step,
    serviceSendsWhileUnsure(p),
  } }

  // After a restart: "the resource record is mine, so I carry on."
  action serviceResumesAfterRestart(p) = all {
    memoryOf(p) == Restarted,
    database.record == p,
    database' = database,
    instances' = remember(p, MaySend),
    service' = service,
    network' = network,
    provider' = provider,
  }
  action resumeStep = { nondet p = ServiceInstances.oneOf() any {
    step,
    serviceResumesAfterRestart(p),
  } }

  // Permissions not yet used (MaySend), requests in flight and resources that exist: never more than one.
  def grants = ServiceInstances.filter(p => memoryOf(p) == MaySend).size()
  invariant effectBudget = provider.created + grants + network.inFlight <= 1
}
