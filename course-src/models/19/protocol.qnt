// Exercises 19.1 and 19.2: assemble the whole protocol. Exercise 19.3 is in monitor.qnt.
// Work from memory where you can. Run: ./check 19.1  then  ./check 19.2
module protocol {
  pure val ServiceInstances = Set(1, 2)
  pure val Tokens = Set(1, 2, 3)
  pure val MaxEpoch = 3

  type Phase = Idle | Busy | Unknown | Created

  var coordination: { leaseOwner: int }                                // the lease (0 means nobody)
  // The resource record. grantEpoch: the epoch of the service instance that got the current token.
  var database: {
    phase: Phase,
    counter: int,
    epoch: int,
    grantEpoch: int,
  }
  var instances: int -> { localEpoch: int }                            // the epoch each service instance acquired the lease with
  // The tokens that the database issued and no service instance has sent yet.
  // The tokens are shared: any service instance can send any of them.
  var service: { ready: Set[int] }
  // requests and replies, by token
  var network: {
    inFlight: Set[int],
    ok: Set[int],
    failed: Set[int],
  }
  var provider: { created: int }   // the outside world: no action may use this in a guard

  action init = all {
    coordination' = { leaseOwner: 0 },
    database' = {
      phase: Idle,
      counter: 0,
      epoch: 0,
      grantEpoch: 0,
    },
    instances' = ServiceInstances.mapBy(_ => { localEpoch: 0 }),
    service' = { ready: Set() },
    network' = {
      inFlight: Set(),
      ok: Set(),
      failed: Set(),
    },
    provider' = { created: 0 },
  }

  // Service instance p requests the lease. A free lease goes to p, which writes the new
  // epoch in the resource record in the same step; the owner renews and nothing changes;
  // any other request is refused.
  action instanceRequestsLease(p) = all {
    if (coordination.leaseOwner == 0) all {
      database.epoch < MaxEpoch,
      coordination' = { leaseOwner: p },
      database' = {
        ...database,
        epoch: database.epoch + 1,
      },
      instances' = instances.set(p, { localEpoch: database.epoch + 1 }),
    } else if (coordination.leaseOwner == p) all {
      coordination' = coordination,
      database' = database,
      instances' = instances,
    } else all {
      coordination' = coordination,
      database' = database,
      instances' = instances.set(p, { localEpoch: 0 }),
    },
    service' = service,
    network' = network,
    provider' = provider,
  }
  action leaseExpires = all {
    coordination.leaseOwner != 0,
    coordination' = { leaseOwner: 0 },
    database' = database,
    instances' = instances,
    service' = service,
    network' = network,
    provider' = provider,
  }

  // Service instance p starts the work in ONE database transaction and receives a new token.
  // Only the current leader may start, and only when no work is under way.
  // The resource record also stores the epoch of the grant in grantEpoch.
  // Also keep the counter below Tokens.size() so the model stays finite.
  action serviceReserves(p) = all {
//S
    instances.get(p).localEpoch > 0,
    instances.get(p).localEpoch == database.epoch,
    database.phase == Idle,
    database.counter < Tokens.size(),
    coordination' = coordination,
    database' = {
      ...database,
      counter: database.counter + 1,
      phase: Busy,
      grantEpoch: database.epoch,
    },
    instances' = instances,
    service' = { ready: service.ready.union(Set(database.counter + 1)) },
    network' = network,
    provider' = provider,
//T
//~    false, // TODO
//~    coordination' = coordination,
//~    database' = database,
//~    instances' = instances,
//~    service' = service,
//~    network' = network,
//~    provider' = provider,
//E
  }

  // A service instance sends the request that carries token t.
  // Should this check the epoch? Can a real service instance check and send atomically?
  action serviceSends(t) = all {
//S
    service.ready.contains(t),
    coordination' = coordination,
    database' = database,
    instances' = instances,
    service' = { ready: service.ready.exclude(Set(t)) },
    network' = {
      ...network,
      inFlight: network.inFlight.union(Set(t)),
    },
    provider' = provider,
//T
//~    false, // TODO
//~    coordination' = coordination,
//~    database' = database,
//~    instances' = instances,
//~    service' = service,
//~    network' = network,
//~    provider' = provider,
//E
  }

  action providerCreates(t) = all {
    network.inFlight.contains(t),
    coordination' = coordination,
    database' = database,
    instances' = instances,
    service' = service,
    network' = {
      ...network,
      inFlight: network.inFlight.exclude(Set(t)),
      ok: network.ok.union(Set(t)),
    },
    provider' = { created: provider.created + 1 },
  }
  action providerRefuses(t) = all {
    network.inFlight.contains(t),
    coordination' = coordination,
    database' = database,
    instances' = instances,
    service' = service,
    network' = {
      ...network,
      inFlight: network.inFlight.exclude(Set(t)),
      failed: network.failed.union(Set(t)),
    },
    provider' = provider,
  }

  // A service instance reads a success reply for request t.
  action serviceReadsSuccess(t) = all {
//S
    t == database.counter,
    network.ok.contains(t),
    database.phase.in(Set(Busy, Unknown)),
    coordination' = coordination,
    database' = {
      ...database,
      phase: Created,
    },
    instances' = instances,
    service' = service,
    network' = {
      ...network,
      ok: network.ok.exclude(Set(t)),
    },
    provider' = provider,
//T
//~    false, // TODO
//~    coordination' = coordination,
//~    database' = database,
//~    instances' = instances,
//~    service' = service,
//~    network' = network,
//~    provider' = provider,
//E
  }
  // A service instance reads a refusal for request t.
  action serviceReadsRefusal(t) = all {
//S
    t == database.counter,
    network.failed.contains(t),
    database.phase.in(Set(Busy, Unknown)),
    coordination' = coordination,
    database' = {
      ...database,
      phase: Idle,
    },
    instances' = instances,
    service' = service,
    network' = {
      ...network,
      failed: network.failed.exclude(Set(t)),
    },
    provider' = provider,
//T
//~    false, // TODO
//~    coordination' = coordination,
//~    database' = database,
//~    instances' = instances,
//~    service' = service,
//~    network' = network,
//~    provider' = provider,
//E
  }

  action serviceCrashesBeforeSend(t) = all {
    service.ready.contains(t),
    coordination' = coordination,
    database' = database,
    instances' = instances,
    service' = { ready: service.ready.exclude(Set(t)) },
    network' = network,
    provider' = provider,
  }
  action replyLost(t) = all {
    network.ok.contains(t) or network.failed.contains(t),
    coordination' = coordination,
    database' = database,
    instances' = instances,
    service' = service,
    network' = {
      ...network,
      ok: network.ok.exclude(Set(t)),
      failed: network.failed.exclude(Set(t)),
    },
    provider' = provider,
  }
  // A service instance stops waiting for the reply.
  action timeoutFires = all {
//S
    database.phase == Busy,
    coordination' = coordination,
    database' = {
      ...database,
      phase: Unknown,
    },
    instances' = instances,
    service' = service,
    network' = network,
    provider' = provider,
//T
//~    false, // TODO
//~    coordination' = coordination,
//~    database' = database,
//~    instances' = instances,
//~    service' = service,
//~    network' = network,
//~    provider' = provider,
//E
  }

  action step = {
    nondet p = ServiceInstances.oneOf()
    nondet t = Tokens.oneOf()
    any {
      instanceRequestsLease(p),
      leaseExpires,
      serviceReserves(p),
      serviceSends(t),
      providerCreates(t),
      providerRefuses(t),
      serviceReadsSuccess(t),
      serviceReadsRefusal(t),
      serviceCrashesBeforeSend(t),
      replyLost(t),
      timeoutFires,
      all {
        coordination' = coordination,
        database' = database,
        instances' = instances,
        service' = service,
        network' = network,
        provider' = provider,
      },
    }
  }

  invariant noDuplicateResource = provider.created <= 1
  observation provisioned = database.phase == Created   // the work can be done

  // 19.2 (a): resources that exist, plus tokens and requests that could still
  // create one, are together at most 1.
//S
  invariant effectBudget = provider.created + service.ready.size() + network.inFlight.size() <= 1
//T
//~  invariant effectBudget = true // TODO
//E

  // 19.2 (b): the resource record is Unknown with a request that an older leader reserved:
  //           a newer epoch is registered than the epoch of the grant.
//S
  observation blockedAfterFailover = and {
    database.phase == Unknown,
    database.grantEpoch < database.epoch,
  }
//T
//~  observation blockedAfterFailover = false // TODO
//E

  // 19.2 (c): an operator releases a resource record that is in Unknown,
  // so that the work can start again. The operator changes only the database resource record.
  action operatorResets = all {
//S
    database.phase == Unknown,
    coordination' = coordination,
    database' = {
      ...database,
      phase: Idle,
    },
    instances' = instances,
    service' = service,
    network' = network,
    provider' = provider,
//T
//~    false, // TODO
//~    coordination' = coordination,
//~    database' = database,
//~    instances' = instances,
//~    service' = service,
//~    network' = network,
//~    provider' = provider,
//E
  }
  action resetStep = any {
    step,
    operatorResets,
  }
}
