// Exercise 25.1: when the database forgets.
// A primary replicates to a standby. On failover the standby takes over.
// 1. Run `quint run exercises/25/failover.qnt` and find the lost commit.
// 2. Add ONE guard to `databaseAcknowledges`, so that a service instance never hears
//    "committed" about something the standby does not have. Run: ./check 25.1
module failover {
  type Phase = Idle | Busy
  type ResourceRecord = { phase: Phase, counter: int }

  // One field for each part of the system.
  type State = {
    database: {
      primary: ResourceRecord,    // the resource record on the primary database
      standby: ResourceRecord,    // its copy on the standby database
      failovers: int,
    },
    service: {
      waiting: bool,      // a service instance waits for the answer to its COMMIT
      acked: int,         // highest counter value any service instance was told
      grants: int,        // permissions that service instances hold
    },
    provider: { created: int },
  }
  var s: State

  action init = s' = {
    database: { primary: { phase: Idle, counter: 0 }, standby: { phase: Idle, counter: 0 }, failovers: 0 },
    service: { waiting: false, acked: 0, grants: 0 },
    provider: { created: 0 },
  }

  action serviceReserves = all {
    s.database.primary.phase == Idle,
    s' = { ...s,
      database: { ...s.database, primary: { phase: Busy, counter: s.database.primary.counter + 1 } },
      service: { ...s.service, waiting: true },
    },
  }

  action databaseReplicates = s' = { ...s, database: { ...s.database, standby: s.database.primary } }

  action databaseAcknowledges = all {
    s.service.waiting,
//S
    s.database.standby == s.database.primary,
//T
//E
    s' = { ...s, service: { waiting: false, grants: s.service.grants + 1, acked: s.database.primary.counter } },
  }

  // The primary dies. The service instance that was waiting gets an error instead of an answer.
  action databaseFailsOver = all {
    s.database.failovers < 2,
    s' = { ...s,
      database: { ...s.database, primary: s.database.standby, failovers: s.database.failovers + 1 },
      service: { ...s.service, waiting: false },
    },
  }

  action serviceSendsAndProviderCreates = all {
    s.service.grants > 0,
    s' = { ...s,
      service: { ...s.service, grants: s.service.grants - 1 },
      provider: { created: s.provider.created + 1 },
    },
  }

  action step = any {
    serviceReserves, databaseReplicates, databaseAcknowledges, databaseFailsOver,
    serviceSendsAndProviderCreates,
  }

  invariant noDuplicateResource = s.provider.created + s.service.grants <= 1
  invariant numbersNeverGoBack = s.database.primary.counter >= s.service.acked
}
