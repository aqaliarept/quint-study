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

  // One field for each part of the system.
  type State = {
    coordination: { leaseOwner: int, leaseEpoch: int },       // the coordination service (Kubernetes)
    instances: int -> { localEpoch: int },                    // one entry per service instance
    database: { dbEpoch: int, records: str -> ResourceRecord },   // the database (PostgreSQL)
    service: { ready: Set[Token] },   // tokens not sent yet; any service instance can send them
    network: { inFlight: Set[Token], ok: Set[Token], failed: Set[Token] },
    provider: { created: str -> int },
  }
  var s: State

//S
  pure val initial: State = {
    coordination: { leaseOwner: 0, leaseEpoch: 0 },
    instances: ServiceInstances.mapBy(_ => { localEpoch: 0 }),
    database: { dbEpoch: 0, records: Resources.mapBy(_ => { phase: Idle, attempt: 0 }) },
    service: { ready: Set() },
    network: { inFlight: Set(), ok: Set(), failed: Set() },
    provider: { created: Resources.mapBy(_ => 0) },
  }

  action init = s' = initial

  action coordinationElects(p) = all {
    s.coordination.leaseOwner == 0, s.coordination.leaseEpoch < MaxEpoch,
    s' = { ...s,
      coordination: { leaseOwner: p, leaseEpoch: s.coordination.leaseEpoch + 1 },
      instances: s.instances.set(p, { localEpoch: s.coordination.leaseEpoch + 1 }),
    },
  }

  action leaseExpires = all {
    s.coordination.leaseOwner != 0,
    s' = { ...s, coordination: { ...s.coordination, leaseOwner: 0 } },
  }

  action serviceActivates(p) = all {
    s.instances.get(p).localEpoch > s.database.dbEpoch,
    s' = { ...s, database: { ...s.database, dbEpoch: s.instances.get(p).localEpoch } },
  }

  action serviceReserves(p, r) = {
    val record = s.database.records.get(r)
    val n = record.attempt + 1
    all {
      s.instances.get(p).localEpoch > 0, s.instances.get(p).localEpoch == s.database.dbEpoch,
      record.phase == Idle, record.attempt < MaxAttempt,
      s' = { ...s,
        database: { ...s.database, records: s.database.records.set(r, { phase: Busy, attempt: n }) },
        service: { ready: s.service.ready.union(Set({ resource: r, attempt: n })) },
      },
    }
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
      provider: { created: s.provider.created.setBy(t.resource, n => n + 1) },
    },
  }

  action providerRefuses(t) = all {
    s.network.inFlight.contains(t),
    s' = { ...s,
      network: { ...s.network, inFlight: s.network.inFlight.exclude(Set(t)), failed: s.network.failed.union(Set(t)) },
    },
  }

  // Is t the operation that its resource record is waiting for?
  def isPending(t) = {
    val record = s.database.records.get(t.resource)
    record.phase.in(Set(Busy, Unknown)) and record.attempt == t.attempt
  }

  action serviceReadsSuccess(t) = all {
    isPending(t), s.network.ok.contains(t),
    s' = { ...s,
      network: { ...s.network, ok: s.network.ok.exclude(Set(t)) },
      database: { ...s.database,
        records: s.database.records.set(t.resource, { phase: Created, attempt: t.attempt }) },
    },
  }

  action serviceReadsRefusal(t) = all {
    isPending(t), s.network.failed.contains(t),
    s' = { ...s,
      network: { ...s.network, failed: s.network.failed.exclude(Set(t)) },
      database: { ...s.database,
        records: s.database.records.set(t.resource, { phase: Idle, attempt: t.attempt }) },
    },
  }

  action serviceCrashesBeforeSend(t) = all {
    s.service.ready.contains(t),
    s' = { ...s, service: { ready: s.service.ready.exclude(Set(t)) } },
  }

  action replyLost(t) = all {
    s.network.ok.contains(t) or s.network.failed.contains(t),
    s' = { ...s,
      network: { ...s.network, ok: s.network.ok.exclude(Set(t)), failed: s.network.failed.exclude(Set(t)) },
    },
  }

  action timeoutFires(r) = all {
    s.database.records.get(r).phase == Busy,
    s' = { ...s, database: { ...s.database,
      records: s.database.records.setBy(r, record => { ...record, phase: Unknown }) } },
  }

  action step = {
    nondet p = ServiceInstances.oneOf()
    nondet r = Resources.oneOf()
    nondet t = Tokens.oneOf()
    any {
      coordinationElects(p), leaseExpires, serviceActivates(p), serviceReserves(p, r),
      serviceSends(t), providerCreates(t), providerRefuses(t),
      serviceReadsSuccess(t), serviceReadsRefusal(t),
      serviceCrashesBeforeSend(t), replyLost(t), timeoutFires(r),
      s' = s,
    }
  }

  // An operator resets an Unknown resource record by hand, without evidence.
  action operatorResets(r) = all {
    s.database.records.get(r).phase == Unknown,
    s' = { ...s, database: { ...s.database,
      records: s.database.records.setBy(r, record => { ...record, phase: Idle }) } },
  }

  action unsafeStep = {
    nondet r = Resources.oneOf()
    any { step, operatorResets(r) }
  }

  invariant noDuplicateResource = Resources.forall(r => s.provider.created.get(r) <= 1)

  invariant effectBudget = Resources.forall(r =>
    s.provider.created.get(r)
      + s.service.ready.union(s.network.inFlight).filter(t => t.resource == r).size() <= 1)

  observation activationGap = s.coordination.leaseEpoch > s.database.dbEpoch and s.database.dbEpoch > 0

  observation isolatedFailure =
    s.database.records.get("vm").phase == Unknown and s.database.records.get("disk").phase == Created
//T
  // TODO: initial, init, the actions, step, operatorResets(r), unsafeStep,
  //       two invariants and two observations.
  // Start with initial, init and coordinationElects, typecheck, then grow one action at a time.
  action init = s' = s
  action step = s' = s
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
  // TODO
//E
}
