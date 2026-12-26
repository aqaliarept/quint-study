// Exercise 6.2: the bug that a convenient model hides.
// `serviceCallsProvider` sends, creates and reads the reply in ONE step, and the invariant passes.
// 1. Run `quint run exercises/06/atomic.qnt`: no violation.
// 2. Split serviceCallsProvider into serviceSends(t), providerCreates(t) and
//    serviceReadsSuccess(t), and put all three in `step` instead of
//    serviceCallsProvider. Leave the other actions alone.
// 3. Run again and read the counterexample. Run: ./check 6.2
module atomic {
  type Phase = Idle | Busy | Created

  var database: { phase: Phase, counter: int }         // the resource record
  var service: { ready: Set[int] }                     // the memory of the service
  var network: { inFlight: Set[int], ok: Set[int] }    // requests and replies
  var provider: { created: int }                       // the resources that exist

  pure val Tokens = 1.to(2)

  action init = all {
    database' = {
      phase: Idle,
      counter: 0,
    },
    service' = { ready: Set() },
    network' = {
      inFlight: Set(),
      ok: Set(),
    },
    provider' = { created: 0 },
  }

  action serviceReserves = all {
    database.phase == Idle, database.counter < 2,
    database' = {
      phase: Busy,
      counter: database.counter + 1,
    },
    service' = { ready: Set(database.counter + 1) },
    network' = network,
    provider' = provider,
  }

  // Looks careful: every request not sent yet is cancelled before unlocking.
  action timeoutFiresAndResets = all {
    database.phase == Busy,
    database' = {
      ...database,
      phase: Idle,
    },
    service' = { ready: Set() },
    network' = network,
    provider' = provider,
  }

  action serviceCallsProvider(t) = all {
    database.phase == Busy, service.ready.contains(t),
    database' = {
      ...database,
      phase: Created,
    },
    service' = { ready: Set() },
    network' = network,
    provider' = { created: provider.created + 1 },
  }

  action step = {
    nondet t = Tokens.oneOf()
    any { serviceReserves, timeoutFiresAndResets, serviceCallsProvider(t) }
  }

  invariant noDuplicateResource = provider.created <= 1
}
