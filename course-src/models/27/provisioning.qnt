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

  type State = {
    // the coordination service (Kubernetes)
    leaseOwner: int, leaseEpoch: int,
    // service instances
    localEpoch: int -> int,
    // the database (PostgreSQL)
    dbEpoch: int, records: str -> ResourceRecord,
    // network
    ready: Set[Token], inFlight: Set[Token], ok: Set[Token], failed: Set[Token],
    // the provider
    created: str -> int,
  }
  var s: State

//S
  pure val initial: State = {
    leaseOwner: 0, leaseEpoch: 0, localEpoch: ServiceInstances.mapBy(_ => 0), dbEpoch: 0,
    records: Resources.mapBy(_ => { phase: Idle, attempt: 0 }),
    ready: Set(), inFlight: Set(), ok: Set(), failed: Set(),
    created: Resources.mapBy(_ => 0),
  }

  action init = s' = initial

  action elect(p) = all {
    s.leaseOwner == 0, s.leaseEpoch < MaxEpoch,
    s' = { ...s, leaseOwner: p, leaseEpoch: s.leaseEpoch + 1,
           localEpoch: s.localEpoch.set(p, s.leaseEpoch + 1) },
  }

  action expire = all { s.leaseOwner != 0, s' = { ...s, leaseOwner: 0 } }

  action activate(p) = all {
    s.localEpoch.get(p) > s.dbEpoch,
    s' = { ...s, dbEpoch: s.localEpoch.get(p) },
  }

  action reserve(p, r) = {
    val record = s.records.get(r)
    val n = record.attempt + 1
    all {
      s.localEpoch.get(p) > 0, s.localEpoch.get(p) == s.dbEpoch,
      record.phase == Idle, record.attempt < MaxAttempt,
      s' = { ...s, records: s.records.set(r, { phase: Busy, attempt: n }),
             ready: s.ready.union(Set({ resource: r, attempt: n })) },
    }
  }

  action send(t) = all {
    s.ready.contains(t),
    s' = { ...s, ready: s.ready.exclude(Set(t)), inFlight: s.inFlight.union(Set(t)) },
  }

  action apiCreate(t) = all {
    s.inFlight.contains(t),
    s' = { ...s, inFlight: s.inFlight.exclude(Set(t)), ok: s.ok.union(Set(t)),
           created: s.created.setBy(t.resource, n => n + 1) },
  }

  action apiReject(t) = all {
    s.inFlight.contains(t),
    s' = { ...s, inFlight: s.inFlight.exclude(Set(t)), failed: s.failed.union(Set(t)) },
  }

  // Is t the operation that its resource record is waiting for?
  def isPending(t) = {
    val record = s.records.get(t.resource)
    record.phase.in(Set(Busy, Unknown)) and record.attempt == t.attempt
  }

  action confirmSuccess(t) = all {
    isPending(t), s.ok.contains(t),
    s' = { ...s, ok: s.ok.exclude(Set(t)),
           records: s.records.set(t.resource, { phase: Created, attempt: t.attempt }) },
  }

  action confirmFailure(t) = all {
    isPending(t), s.failed.contains(t),
    s' = { ...s, failed: s.failed.exclude(Set(t)),
           records: s.records.set(t.resource, { phase: Idle, attempt: t.attempt }) },
  }

  action loseGrant(t) = all { s.ready.contains(t), s' = { ...s, ready: s.ready.exclude(Set(t)) } }

  action loseReply(t) = all {
    s.ok.contains(t) or s.failed.contains(t),
    s' = { ...s, ok: s.ok.exclude(Set(t)), failed: s.failed.exclude(Set(t)) },
  }

  action timeout(r) = all {
    s.records.get(r).phase == Busy,
    s' = { ...s, records: s.records.setBy(r, record => { ...record, phase: Unknown }) },
  }

  action step = {
    nondet p = ServiceInstances.oneOf()
    nondet r = Resources.oneOf()
    nondet t = Tokens.oneOf()
    any {
      elect(p), expire, activate(p), reserve(p, r), send(t), apiCreate(t), apiReject(t),
      confirmSuccess(t), confirmFailure(t), loseGrant(t), loseReply(t), timeout(r),
      s' = s,
    }
  }

  action unsafeReset(r) = all {
    s.records.get(r).phase == Unknown,
    s' = { ...s, records: s.records.setBy(r, record => { ...record, phase: Idle }) },
  }

  action unsafeStep = {
    nondet r = Resources.oneOf()
    any { step, unsafeReset(r) }
  }

  invariant noDuplicateResource = Resources.forall(r => s.created.get(r) <= 1)

  invariant effectBudget = Resources.forall(r =>
    s.created.get(r) + s.ready.union(s.inFlight).filter(t => t.resource == r).size() <= 1)

  observation activationGap = s.leaseEpoch > s.dbEpoch and s.dbEpoch > 0

  observation isolatedFailure =
    s.records.get("vm").phase == Unknown and s.records.get("disk").phase == Created
//T
  // TODO: initial, init, the actions, step, unsafeReset(r), unsafeStep,
  //       two invariants and two observations.
  // Start with initial, init and elect, typecheck, then grow one action at a time.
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
