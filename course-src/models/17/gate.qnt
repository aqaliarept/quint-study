// Exercises 17.1 to 17.4: the database as gatekeeper.
// 17.1 and 17.2 check two simpler designs; 17.3 is in logic.qnt, 17.4 in this file.
// Run: ./check 17.1   to   ./check 17.4
module gate {
  pure val ServiceInstances = Set(1, 2)

  // The types and the function answer are in logic.qnt (exercise 17.3).
  import logic.* from "./logic"
  export logic.*

  // Each service instance has its own entry in instances.
  var coordination: { leaseOwner: int, leaseEpoch: int }  // the lease
  var instances: int -> { localEpoch: int, lastSeen: int } // the epoch each service instance was given,
                                                          // and the counter it read last (exercise 17.2 only)
  var database: {
    record: ResourceRecord,  // the resource record
    lastGrantEpoch: int,     // epoch of the service instance that got the latest token
    grantLeaseEpoch: int,    // newest epoch of the coordination service when that token was granted (only for grantInGap)
    highestGrantEpoch: int,  // highest epoch that got a token so far (only for noStaleGrant)
  }

  action init = all {
    coordination' = {
      leaseOwner: 0,
      leaseEpoch: 0,
    },
    instances' = ServiceInstances.mapBy(_ => { localEpoch: 0, lastSeen: 0 }),
    database' = {
      record: {
        epoch: 0,
        counter: 0,
        phase: Idle,
      },
      lastGrantEpoch: 0,
      grantLeaseEpoch: 0,
      highestGrantEpoch: 0,
    },
  }

  // Service instance p requests the lease. A free lease goes to p with the next epoch (at
  // most 3 epochs); the owner renews and nothing changes; any other request is refused.
  // A step in which nothing changes.
  action stutter = all {
    coordination' = coordination,
    instances' = instances,
    database' = database,
  }

  action instanceRequestsLease(p) = all {
    if (coordination.leaseOwner == 0) all {
      coordination.leaseEpoch < 3,
      coordination' = {
        leaseOwner: p,
        leaseEpoch: coordination.leaseEpoch + 1,
      },
      instances' = instances.set(p, { ...instances.get(p), localEpoch: coordination.leaseEpoch + 1 }),
    } else if (coordination.leaseOwner == p) all {
      coordination' = coordination,
      instances' = instances,
    } else all {
      coordination' = coordination,
      instances' = instances.set(p, { ...instances.get(p), localEpoch: 0 }),
    },
    database' = database,
  }
  action leaseExpires = all {
    coordination.leaseOwner != 0,
    coordination' = {
      ...coordination,
      leaseOwner: 0,
    },
    instances' = instances,
    database' = database,
  }

  // 17.4 (a): service instance p registers its epoch in the database, so that the database
  // refuses older leaders. The resource record never goes back to an older epoch.
  // A request of an older leader may still be running at this moment.
  action serviceActivates(p) = all {
//S
    instances.get(p).localEpoch > database.record.epoch,
    coordination' = coordination,
    instances' = instances,
    database' = {
      ...database,
      record: {
        ...database.record,
        epoch: instances.get(p).localEpoch,
      },
    },
//T
    false, // TODO
    coordination' = coordination,
    instances' = instances,
    database' = database,
//E
  }

  // The database grants token n to service instance p: the resource record becomes Busy.
  def grant(p, n) = {
    ...database,
    record: {
      ...database.record,
      counter: n,
      phase: Busy,
    },
    lastGrantEpoch: instances.get(p).localEpoch,
    grantLeaseEpoch: coordination.leaseEpoch,
    highestGrantEpoch: if (instances.get(p).localEpoch > database.highestGrantEpoch) instances.get(p).localEpoch
                       else database.highestGrantEpoch,
  }

  action serviceRequestsToken(p) = all {
    instances.get(p).localEpoch > 0, database.record.counter < 3,
    match answer(database.record, instances.get(p).localEpoch) {
      | Granted(n) => all {
          coordination' = coordination,
          instances' = instances,
          database' = grant(p, n),
        }
      | _ => all {     // refused: nothing changes
          coordination' = coordination,
          instances' = instances,
          database' = database,
        }
    },
  }

  // The running request finishes, and its outcome is recorded.
  action requestCompletes = all {
    database.record.phase == Busy,
    coordination' = coordination,
    instances' = instances,
    database' = {
      ...database,
      record: {
        ...database.record,
        phase: Idle,
      },
    },
  }

  action step = {
    nondet p = ServiceInstances.oneOf()
    any {
      instanceRequestsLease(p),
      leaseExpires,
      serviceActivates(p),
      serviceRequestsToken(p),
      requestCompletes,
      stutter,
    }
  }

  // 17.4 (b): the latest token went to a service instance whose epoch was already
  // older than the newest epoch of the coordination service when the token was granted.
//S
  observation grantInGap = database.lastGrantEpoch < database.grantLeaseEpoch
//T
  observation grantInGap = false // TODO
//E

  // 17.4 (c): the database never holds an epoch that the coordination service did not issue.
//S
  invariant onlyIssuedEpochs = database.record.epoch <= coordination.leaseEpoch
//T
  invariant onlyIssuedEpochs = true // TODO
//E

  // A variant (17.4 step 6): after StaleLeader, a service instance gives itself the next epoch.
  action serviceSelfPromotes(p) = all {
    instances.get(p).localEpoch > 0, instances.get(p).localEpoch < database.record.epoch,
    database.record.epoch < 4,
    coordination' = coordination,
    instances' = instances.set(p, { ...instances.get(p), localEpoch: database.record.epoch + 1 }),
    database' = {
      ...database,
      record: {
        ...database.record,
        epoch: database.record.epoch + 1,
      },
    },
  }
  action selfPromoteStep = {
    nondet p = ServiceInstances.oneOf()
    any { step, serviceSelfPromotes(p) }
  }

  // No permission goes to an older leader after a newer leader got one.
  invariant noStaleGrant = database.lastGrantEpoch >= database.highestGrantEpoch

  // No two service instances hold the same epoch (17.4 step 6).
  invariant epochHasOneHolder = ServiceInstances.forall(p => ServiceInstances.forall(q =>
    (p != q and instances.get(p).localEpoch > 0) implies
      instances.get(p).localEpoch != instances.get(q).localEpoch))

  // One counter (exercise 17.1): the database grants with the counter only.
  // A service instance that believes it leads asks; the database grants
  // whenever no request is running.
  action serviceRequestsTokenCounterOnly(p) = all {
    instances.get(p).localEpoch > 0,
    database.record.counter < 3,
    database.record.phase == Idle,
    coordination' = coordination,
    instances' = instances,
    database' = grant(p, database.record.counter + 1),
  }
  action counterOnlyStep = {
    nondet p = ServiceInstances.oneOf()
    any {
      instanceRequestsLease(p),
      leaseExpires,
      serviceRequestsTokenCounterOnly(p),
      requestCompletes,
    }
  }

  // Comparison with the last value seen (exercise 17.2): a service instance reads the counter, and asks
  // only if the counter is still the value it read.
  action serviceReadsCounter(p) = all {
    instances.get(p).localEpoch > 0,
    coordination' = coordination,
    instances' = instances.set(p, { ...instances.get(p), lastSeen: database.record.counter }),
    database' = database,
  }
  action serviceRequestsTokenIfUnchanged(p) = all {
    instances.get(p).localEpoch > 0,
    instances.get(p).lastSeen == database.record.counter,
    database.record.counter < 3,
    database.record.phase == Idle,
    coordination' = coordination,
    instances' = instances,
    database' = grant(p, database.record.counter + 1),
  }
  action lastSeenStep = {
    nondet p = ServiceInstances.oneOf()
    any {
      instanceRequestsLease(p),
      leaseExpires,
      serviceReadsCounter(p),
      serviceRequestsTokenIfUnchanged(p),
      requestCompletes,
    }
  }
}
