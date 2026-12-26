// Exercise 25.1: when the database forgets.
// A primary replicates to a standby. On failover the standby takes over.
// 1. Run `quint run exercises/25/failover.qnt` and find the lost commit.
// 2. Add ONE guard to `acknowledge`, so that a service instance never hears "committed"
//    about something the standby does not have. Run: ./check 25.1
module failover {
  type Phase = Idle | Busy
  type ResourceRecord = { phase: Phase, counter: int }

  type State = {
    primary: ResourceRecord, standby: ResourceRecord,
    waiting: bool,      // a service instance waits for the answer to its COMMIT
    acked: int,         // highest counter value any service instance was told
    grants: int,        // permissions that service instances hold
    created: int,
    failovers: int,
  }
  var s: State

  action init = s' = {
    primary: { phase: Idle, counter: 0 }, standby: { phase: Idle, counter: 0 },
    waiting: false, acked: 0, grants: 0, created: 0, failovers: 0
  }

  action reserve = all {
    s.primary.phase == Idle,
    s' = { ...s, primary: { phase: Busy, counter: s.primary.counter + 1 }, waiting: true },
  }

  action replicate = s' = { ...s, standby: s.primary }

  action acknowledge = all {
    s.waiting,
//S
    s.standby == s.primary,
//T
//E
    s' = { ...s, waiting: false, grants: s.grants + 1, acked: s.primary.counter },
  }

  // The primary dies. The service instance that was waiting gets an error instead of an answer.
  action failover = all {
    s.failovers < 2,
    s' = { ...s, primary: s.standby, waiting: false, failovers: s.failovers + 1 },
  }

  action sendAndCreate = all {
    s.grants > 0, s' = { ...s, grants: s.grants - 1, created: s.created + 1 },
  }

  action step = any { reserve, replicate, acknowledge, failover, sendAndCreate }

  invariant noDuplicateResource = s.created + s.grants <= 1
  invariant numbersNeverGoBack = s.primary.counter >= s.acked
}
