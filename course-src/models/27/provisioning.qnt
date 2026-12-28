// Capstone: provisioning of several resources, with fencing. Run: ./check 27.1
// Requirements: lessons/0027-capstone.html
// Types and action names are fixed so that the checker can drive your model.
// The types are in types.qnt. The sizes are constants: the module p2r2 at the
// end of this file chooses them. Run a configuration with --main, for example:
//   quint run exercises/27/provisioning.qnt --main=p2r2 --max-steps=40
module provisioning {
  import types.* from "./types"
  export types.*

  const ServiceInstances: Set[int]
  const Resources: Set[str]
  const MaxEpoch: int
  const MaxAttempt: int

  pure val Tokens = tuples(Resources, 1.to(MaxAttempt))
    .map(((r, a)) => { resource: r, attempt: a })

  // the coordination service (Kubernetes)
  var coordination: {
    leaseOwner: int,
    leaseEpoch: int,
  }
  var instances: int -> { localEpoch: int }                    // one entry per service instance
  // The database (PostgreSQL). The fields lastGrantEpoch and highestGrantEpoch are history
  // for the invariant noStaleGrant only, as in lesson 17: the epoch of the service instance
  // that got the latest token, and the highest such epoch so far.
  var database: {
    dbEpoch: int,
    records: str -> ResourceRecord,
    lastGrantEpoch: int,
    highestGrantEpoch: int,
  }
  var service: { ready: Set[Token] }   // tokens not sent yet; any service instance can send them
  var network: {
    inFlight: Set[Token],
    ok: Set[Token],
    failed: Set[Token],
  }
  var provider: { created: str -> int }

//S
  action init = all {
    coordination' = {
      leaseOwner: 0,
      leaseEpoch: 0,
    },
    instances' = ServiceInstances.mapBy(_ => { localEpoch: 0 }),
    database' = {
      dbEpoch: 0,
      records: Resources.mapBy(_ => { phase: Idle, attempt: 0 }),
      lastGrantEpoch: 0,
      highestGrantEpoch: 0,
    },
    service' = { ready: Set() },
    network' = {
      inFlight: Set(),
      ok: Set(),
      failed: Set(),
    },
    provider' = { created: Resources.mapBy(_ => 0) },
  }

  // Service instance p requests the lease. A free lease goes to p with the next epoch;
  // the owner renews and nothing changes; any other request is refused.
  action instanceRequestsLease(p) = all {
    if (coordination.leaseOwner == 0) all {
      coordination.leaseEpoch < MaxEpoch,
      coordination' = {
        leaseOwner: p,
        leaseEpoch: coordination.leaseEpoch + 1,
      },
      instances' = instances.set(p, { localEpoch: coordination.leaseEpoch + 1 }),
    } else if (coordination.leaseOwner == p) all {
      coordination' = coordination,
      instances' = instances,
    } else all {
      coordination' = coordination,
      instances' = instances.set(p, { localEpoch: 0 }),
    },
    database' = database,
    service' = service,
    network' = network,
    provider' = provider,
  }

  action leaseExpires = all {
    coordination.leaseOwner != 0,
    coordination' = {
      ...coordination,
      leaseOwner: 0,
    },
    instances' = instances,
    database' = database,
    service' = service,
    network' = network,
    provider' = provider,
  }

  action serviceActivates(p) = all {
    instances.get(p).localEpoch > database.dbEpoch,
    coordination' = coordination,
    instances' = instances,
    database' = {
      ...database,
      dbEpoch: instances.get(p).localEpoch,
    },
    service' = service,
    network' = network,
    provider' = provider,
  }

  action serviceReserves(p, r) = {
    val record = database.records.get(r)
    val n = record.attempt + 1
    val e = instances.get(p).localEpoch
    all {
      instances.get(p).localEpoch > 0,
      instances.get(p).localEpoch == database.dbEpoch,
      record.phase == Idle,
      record.attempt < MaxAttempt,
      coordination' = coordination,
      instances' = instances,
      database' = {
        ...database,
        records: database.records.set(r, { phase: Busy, attempt: n }),
        lastGrantEpoch: e,
        highestGrantEpoch: if (e > database.highestGrantEpoch) e else database.highestGrantEpoch,
      },
      service' = { ready: service.ready.union(Set({ resource: r, attempt: n })) },
      network' = network,
      provider' = provider,
    }
  }

  action serviceSends(t) = all {
    service.ready.contains(t),
    coordination' = coordination,
    instances' = instances,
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
    coordination' = coordination,
    instances' = instances,
    database' = database,
    service' = service,
    network' = {
      ...network,
      inFlight: network.inFlight.exclude(Set(t)),
      ok: network.ok.union(Set(t)),
    },
    provider' = { created: provider.created.setBy(t.resource, n => n + 1) },
  }

  action providerRefuses(t) = all {
    network.inFlight.contains(t),
    coordination' = coordination,
    instances' = instances,
    database' = database,
    service' = service,
    network' = {
      ...network,
      inFlight: network.inFlight.exclude(Set(t)),
      failed: network.failed.union(Set(t)),
    },
    provider' = provider,
  }

  // Is t the operation that its resource record is waiting for?
  def isPending(t) = {
    val record = database.records.get(t.resource)
    record.phase.in(Set(Busy, Unknown)) and record.attempt == t.attempt
  }

  action serviceReadsSuccess(t) = all {
    isPending(t),
    network.ok.contains(t),
    coordination' = coordination,
    instances' = instances,
    database' = {
      ...database,
      records: database.records.set(t.resource, { phase: Created, attempt: t.attempt }),
    },
    service' = service,
    network' = {
      ...network,
      ok: network.ok.exclude(Set(t)),
    },
    provider' = provider,
  }

  action serviceReadsRefusal(t) = all {
    isPending(t),
    network.failed.contains(t),
    coordination' = coordination,
    instances' = instances,
    database' = {
      ...database,
      records: database.records.set(t.resource, { phase: Idle, attempt: t.attempt }),
    },
    service' = service,
    network' = {
      ...network,
      failed: network.failed.exclude(Set(t)),
    },
    provider' = provider,
  }

  action serviceCrashesBeforeSend(t) = all {
    service.ready.contains(t),
    coordination' = coordination,
    instances' = instances,
    database' = database,
    service' = { ready: service.ready.exclude(Set(t)) },
    network' = network,
    provider' = provider,
  }

  action replyLost(t) = all {
    network.ok.contains(t) or network.failed.contains(t),
    coordination' = coordination,
    instances' = instances,
    database' = database,
    service' = service,
    network' = {
      ...network,
      ok: network.ok.exclude(Set(t)),
      failed: network.failed.exclude(Set(t)),
    },
    provider' = provider,
  }

  action timeoutFires(r) = all {
    database.records.get(r).phase == Busy,
    coordination' = coordination,
    instances' = instances,
    database' = {
      ...database,
      records: database.records.setBy(r, record => { ...record, phase: Unknown }),
    },
    service' = service,
    network' = network,
    provider' = provider,
  }

  action step = {
    nondet p = ServiceInstances.oneOf()
    nondet r = Resources.oneOf()
    nondet t = Tokens.oneOf()
    any {
      instanceRequestsLease(p),
      leaseExpires,
      serviceActivates(p),
      serviceReserves(p, r),
      serviceSends(t),
      providerCreates(t),
      providerRefuses(t),
      serviceReadsSuccess(t),
      serviceReadsRefusal(t),
      serviceCrashesBeforeSend(t),
      replyLost(t),
      timeoutFires(r),
      all {
        coordination' = coordination,
        instances' = instances,
        database' = database,
        service' = service,
        network' = network,
        provider' = provider,
      },
    }
  }

  // An operator resets an Unknown resource record by hand, so that the work can start again.
  action operatorResets(r) = all {
    database.records.get(r).phase == Unknown,
    coordination' = coordination,
    instances' = instances,
    database' = {
      ...database,
      records: database.records.setBy(r, record => { ...record, phase: Idle }),
    },
    service' = service,
    network' = network,
    provider' = provider,
  }

  action resetStep = {
    nondet r = Resources.oneOf()
    any {
      step,
      operatorResets(r),
    }
  }

  invariant noDuplicateResource = Resources.forall(r => provider.created.get(r) <= 1)

  invariant effectBudget = Resources.forall(r =>
    provider.created.get(r)
      + service.ready.union(network.inFlight).filter(t => t.resource == r).size() <= 1)

  // No permission goes to an older leader after a newer leader got one (lesson 17).
  invariant noStaleGrant = database.lastGrantEpoch >= database.highestGrantEpoch

  observation activationGap = coordination.leaseEpoch > database.dbEpoch and database.dbEpoch > 0

  observation isolatedFailure =
    database.records.get("vm").phase == Unknown and database.records.get("disk").phase == Created
//T
//~  // TODO: init, the actions, step, operatorResets(r),
//~  //       resetStep, three invariants and two observations.
//~  // Start with init and instanceRequestsLease, typecheck, then grow one action at a time.
//~  action init = all {
//~    coordination' = coordination,
//~    instances' = instances,
//~    database' = database,
//~    service' = service,
//~    network' = network,
//~    provider' = provider,
//~  }
//~  action step = all {
//~    coordination' = coordination,
//~    instances' = instances,
//~    database' = database,
//~    service' = service,
//~    network' = network,
//~    provider' = provider,
//~  }
//E
}

// The configuration of the requirements: two service instances, two resources, two epochs, two attempts.
module p2r2 {
  import provisioning(ServiceInstances = Set(1, 2), Resources = Set("vm", "disk"), MaxEpoch = 2, MaxAttempt = 2).*
}

// R10: the same protocol with one resource, "vm".
module p2r1 {
//S
  import provisioning(ServiceInstances = Set(1, 2), Resources = Set("vm"), MaxEpoch = 2, MaxAttempt = 2).*
//T
//~  // TODO
//E
}
