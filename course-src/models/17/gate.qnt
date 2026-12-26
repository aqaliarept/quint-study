// Exercises 17.1 and 17.2: the database as gatekeeper.
// 17.1 is in logic.qnt, 17.2 in this file.
// Run: ./check 17.1   then   ./check 17.2
module gate {
  pure val ServiceInstances = Set(1, 2)

  // The types and the function answer are in logic.qnt (exercise 17.1).
  import logic.* from "./logic"
  export logic.*

  // One field for each part of the system. Each service instance has its own entry in instances.
  type State = {
    coordination: { leaseOwner: int, leaseEpoch: int },  // the election
    instances: int -> { localEpoch: int },               // the epoch each service instance was given
    database: {
      record: ResourceRecord,  // the resource record
      grantedTo: int,          // service instance that got the latest token (only for grantInGap)
    },
  }
  var s: State

  action init = s' = {
    coordination: { leaseOwner: 0, leaseEpoch: 0 },
    instances: ServiceInstances.mapBy(_ => { localEpoch: 0 }),
    database: { record: { epoch: 0, counter: 0, phase: Idle }, grantedTo: 0 },
  }

  action coordinationElects(p) = all {
    s.coordination.leaseOwner == 0, s.coordination.leaseEpoch < 3,
    s' = { ...s,
      coordination: { leaseOwner: p, leaseEpoch: s.coordination.leaseEpoch + 1 },
      instances: s.instances.set(p, { localEpoch: s.coordination.leaseEpoch + 1 }),
    },
  }
  action leaseExpires = all {
    s.coordination.leaseOwner != 0, s' = { ...s, coordination: { ...s.coordination, leaseOwner: 0 } },
  }

  // 17.2 (a): service instance p registers its epoch in the database, so that the database
  // refuses older leaders. The resource record never goes back to an older epoch.
  // A request of an older leader may still be running at this moment.
  action serviceActivates(p) = all {
//S
    s.instances.get(p).localEpoch > s.database.record.epoch,
    s' = { ...s,
      database: { ...s.database, record: { ...s.database.record, epoch: s.instances.get(p).localEpoch } },
    },
//T
    false, s' = { ...s }, // TODO
//E
  }

  action serviceRequestsToken(p) = all {
    s.instances.get(p).localEpoch > 0, s.database.record.counter < 3,
    match answer(s.database.record, s.instances.get(p).localEpoch) {
      | Granted(n) => s' = { ...s,
          database: { record: { ...s.database.record, counter: n, phase: Busy }, grantedTo: p },
        }
      | _ => s' = s     // refused: nothing changes
    },
  }

  // The running request finishes, and its outcome is recorded.
  action requestCompletes = all {
    s.database.record.phase == Busy,
    s' = { ...s, database: { ...s.database, record: { ...s.database.record, phase: Idle } } },
  }

  action step = {
    nondet p = ServiceInstances.oneOf()
    any {
      coordinationElects(p), leaseExpires, serviceActivates(p), serviceRequestsToken(p),
      requestCompletes, s' = s,
    }
  }

  // 17.2 (b): a leader that was already replaced holds the latest token,
  // and its request is still running.
//S
  observation grantInGap = and {
    s.database.record.phase == Busy,
    ServiceInstances.exists(p =>
      p == s.database.grantedTo and s.instances.get(p).localEpoch < s.coordination.leaseEpoch),
  }
//T
  observation grantInGap = false // TODO
//E

  // 17.2 (c): the database never holds an epoch that the election did not issue.
//S
  invariant onlyIssuedEpochs = s.database.record.epoch <= s.coordination.leaseEpoch
//T
  invariant onlyIssuedEpochs = true // TODO
//E

  // The forbidden shortcut: after StaleLeader, a service instance invents its own new epoch.
  action serviceSelfPromotes(p) = all {
    s.instances.get(p).localEpoch > 0, s.instances.get(p).localEpoch < s.database.record.epoch,
    s.database.record.epoch < 4,
    s' = { ...s,
      instances: s.instances.set(p, { localEpoch: s.database.record.epoch + 1 }),
      database: { ...s.database, record: { ...s.database.record, epoch: s.database.record.epoch + 1 } },
    },
  }
  action selfPromoteStep = {
    nondet p = ServiceInstances.oneOf()
    any { step, serviceSelfPromotes(p) }
  }
}
