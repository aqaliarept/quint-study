// Exercises 19.1 and 19.2: assemble the whole protocol. Exercise 19.3 is in monitor.qnt.
// Work from memory where you can. Run: ./check 19.1  then  ./check 19.2
module protocol {
  pure val ServiceInstances = Set(1, 2)
  pure val Tokens = Set(1, 2, 3)
  pure val MaxEpoch = 3

  type Phase = Idle | Busy | Unknown | Created

  // One field for each part of the system. An action names the parts it changes
  // and copies the others with ...s.
  type State = {
    coordination: { leaseOwner: int },                                // the lease (0 means nobody)
    database: { phase: Phase, counter: int, active: int, epoch: int }, // the resource record
    instances: int -> { localEpoch: int },                            // the epoch each service instance was elected with
    // The tokens that the database issued and no service instance has sent yet.
    // The model does not say which service instance holds a token: any of them can send it.
    service: { ready: Set[int] },
    network: { inFlight: Set[int], ok: Set[int], failed: Set[int] },  // requests and replies, by token
    provider: { created: int },   // the outside world: no action may use this in a guard
  }
  var s: State

  // The initial state, as a value. The monitor in monitor.qnt uses it too.
  pure val initial: State = {
    coordination: { leaseOwner: 0 },
    database: { phase: Idle, counter: 0, active: 0, epoch: 0 },
    instances: ServiceInstances.mapBy(_ => { localEpoch: 0 }),
    service: { ready: Set() },
    network: { inFlight: Set(), ok: Set(), failed: Set() },
    provider: { created: 0 },
  }

  action init = s' = initial

  // The coordination service elects service instance p and writes the new epoch
  // in the resource record, in one step.
  action coordinationElects(p) = all {
    s.coordination.leaseOwner == 0, s.database.epoch < MaxEpoch,
    s' = { ...s,
      coordination: { leaseOwner: p },
      database: { ...s.database, epoch: s.database.epoch + 1 },
      instances: s.instances.set(p, { localEpoch: s.database.epoch + 1 }),
    },
  }
  action leaseExpires = all {
    s.coordination.leaseOwner != 0, s' = { ...s, coordination: { leaseOwner: 0 } },
  }

  // Service instance p starts the work in ONE database transaction and receives a new token.
  // Only the current leader may start, and only when no work is under way.
  // Also keep the counter below Tokens.size() so the model stays finite.
  action serviceReserves(p) = all {
//S
    s.instances.get(p).localEpoch > 0,
    s.instances.get(p).localEpoch == s.database.epoch,
    s.database.phase == Idle,
    s.database.counter < Tokens.size(),
    s' = { ...s,
      database: { ...s.database, counter: s.database.counter + 1, active: s.database.counter + 1, phase: Busy },
      service: { ready: s.service.ready.union(Set(s.database.counter + 1)) },
    },
//T
    false, s' = { ...s }, // TODO
//E
  }

  // A service instance sends the request that carries token t.
  // Should this check the epoch? Can a real service instance check and send atomically?
  action serviceSends(t) = all {
//S
    s.service.ready.contains(t),
    s' = { ...s,
      service: { ready: s.service.ready.exclude(Set(t)) },
      network: { ...s.network, inFlight: s.network.inFlight.union(Set(t)) },
    },
//T
    false, s' = { ...s }, // TODO
//E
  }

  action providerCreates(t) = all {
    s.network.inFlight.contains(t),
    s' = { ...s,
      network: { ...s.network, inFlight: s.network.inFlight.exclude(Set(t)), ok: s.network.ok.union(Set(t)) },
      provider: { created: s.provider.created + 1 },
    },
  }
  action providerRefuses(t) = all {
    s.network.inFlight.contains(t),
    s' = { ...s,
      network: { ...s.network, inFlight: s.network.inFlight.exclude(Set(t)), failed: s.network.failed.union(Set(t)) },
    },
  }

  // A service instance reads a success reply for request t.
  action serviceReadsSuccess(t) = all {
//S
    t == s.database.active, s.network.ok.contains(t), s.database.phase.in(Set(Busy, Unknown)),
    s' = { ...s,
      database: { ...s.database, phase: Created, active: 0 },
      network: { ...s.network, ok: s.network.ok.exclude(Set(t)) },
    },
//T
    false, s' = { ...s }, // TODO
//E
  }
  // A service instance reads a refusal for request t.
  action serviceReadsRefusal(t) = all {
//S
    t == s.database.active, s.network.failed.contains(t), s.database.phase.in(Set(Busy, Unknown)),
    s' = { ...s,
      database: { ...s.database, phase: Idle, active: 0 },
      network: { ...s.network, failed: s.network.failed.exclude(Set(t)) },
    },
//T
    false, s' = { ...s }, // TODO
//E
  }

  action serviceCrashesBeforeSend(t) = all {
    s.service.ready.contains(t), s' = { ...s, service: { ready: s.service.ready.exclude(Set(t)) } },
  }
  action replyLost(t) = all {
    s.network.ok.contains(t) or s.network.failed.contains(t),
    s' = { ...s,
      network: { ...s.network, ok: s.network.ok.exclude(Set(t)), failed: s.network.failed.exclude(Set(t)) },
    },
  }
  // A service instance stops waiting for the reply.
  action timeoutFires = all {
//S
    s.database.phase == Busy, s' = { ...s, database: { ...s.database, phase: Unknown } },
//T
    false, s' = { ...s }, // TODO
//E
  }

  action step = {
    nondet p = ServiceInstances.oneOf()
    nondet t = Tokens.oneOf()
    any {
      coordinationElects(p), leaseExpires, serviceReserves(p), serviceSends(t),
      providerCreates(t), providerRefuses(t), serviceReadsSuccess(t), serviceReadsRefusal(t),
      serviceCrashesBeforeSend(t), replyLost(t), timeoutFires,
      s' = s,
    }
  }

  invariant noDuplicateResource = s.provider.created <= 1
  observation provisioned = s.database.phase == Created   // the work can be done

  // 19.2 (a): resources that exist, plus tokens and requests that could still
  // create one, are together at most 1.
//S
  invariant effectBudget = s.provider.created + s.service.ready.size() + s.network.inFlight.size() <= 1
//T
  invariant effectBudget = true // TODO
//E

  // 19.2 (b): a new leader is active while an older service instance's operation is Unknown.
//S
  observation blockedAfterFailover = and {
    ServiceInstances.exists(p => s.instances.get(p).localEpoch > 0 and s.instances.get(p).localEpoch < s.database.epoch),
    s.database.phase == Unknown,
  }
//T
  observation blockedAfterFailover = false // TODO
//E

  // 19.2 (c): the tempting bug. An operator releases a resource record that is in Unknown,
  // so that the work can start again. The operator changes only the database resource record.
  action operatorResets = all {
//S
    s.database.phase == Unknown, s' = { ...s, database: { ...s.database, phase: Idle, active: 0 } },
//T
    false, s' = { ...s }, // TODO
//E
  }
  action unsafeStep = any { step, operatorResets }
}
