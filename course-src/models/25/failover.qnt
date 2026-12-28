// Exercise 25.1: a commit and a failover.
// A primary replicates to a standby. On failover the standby takes over.
// 1. Run TLC on the starter and read the result.
// 2. Add ONE guard to `databaseAcknowledges`. Run: ./check 25.1
module failover {
  type Phase = Idle | Busy
  type ResourceRecord = {
    phase: Phase,
    counter: int,
  }

  var database: {
    primary: ResourceRecord,    // the resource record on the primary database
    standby: ResourceRecord,    // its copy on the standby database
    failovers: int,
  }
  var service: {
    waiting: bool,      // a service instance waits for the answer to its COMMIT
    acked: int,         // highest counter value any service instance was told
    grants: int,        // permissions that service instances hold
  }
  var provider: { created: int }

  action init = all {
    database' = {
      primary: {
        phase: Idle,
        counter: 0,
      },
      standby: {
        phase: Idle,
        counter: 0,
      },
      failovers: 0,
    },
    service' = {
      waiting: false,
      acked: 0,
      grants: 0,
    },
    provider' = { created: 0 },
  }

  action serviceReserves = all {
    database.primary.phase == Idle,
    database' = {
      ...database,
      primary: {
        phase: Busy,
        counter: database.primary.counter + 1,
      },
    },
    service' = {
      ...service,
      waiting: true,
    },
    provider' = provider,
  }

  action databaseReplicates = all {
    database' = {
      ...database,
      standby: database.primary,
    },
    service' = service,
    provider' = provider,
  }

  action databaseAcknowledges = all {
    service.waiting,
//S
    database.standby == database.primary,
//T
//E
    database' = database,
    service' = {
      waiting: false,
      grants: service.grants + 1,
      acked: database.primary.counter,
    },
    provider' = provider,
  }

  // The primary dies. The service instance that was waiting gets an error instead of an answer.
  action databaseFailsOver = all {
    database.failovers < 2,
    database' = {
      ...database,
      primary: database.standby,
      failovers: database.failovers + 1,
    },
    service' = {
      ...service,
      waiting: false,
    },
    provider' = provider,
  }

  action serviceSendsAndProviderCreates = all {
    service.grants > 0,
    database' = database,
    service' = {
      ...service,
      grants: service.grants - 1,
    },
    provider' = { created: provider.created + 1 },
  }

  action step = any {
    serviceReserves,
    databaseReplicates,
    databaseAcknowledges,
    databaseFailsOver,
    serviceSendsAndProviderCreates,
  }

  invariant noDuplicateResource = provider.created <= 1
  // Resources that exist plus permissions that service instances hold (lesson 19).
  invariant effectBudget = provider.created + service.grants <= 1
  invariant numbersNeverGoBack = database.primary.counter >= service.acked
}
