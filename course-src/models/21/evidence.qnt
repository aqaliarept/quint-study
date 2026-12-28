// Exercises 21.1 and 21.2: releasing an Unknown resource record by hand.
// An operator looks at the provider: no resource there. Is it safe to reset the resource record?
// 21.1: `lookStep` is the reset after an empty console. Test it with TLC.
// 21.2: complete the two guards of the reset after evidence. Run: ./check 21.1, then ./check 21.2
module evidence {
  type Phase = Idle | Busy | Unknown | Created

  // the resource record; counter: reservations so far (only for the bound)
  var database: {
    phase: Phase,
    counter: int,
  }
  var service: { ready: int }   // permissions held by (possibly paused) service instances
  var provider: {
    inFlight: int,           // requests the provider accepted but has not finished
    created: int,            // the resources that exist
  }
  var operator: {
    instanceGone: bool,      // evidence 1: the old service instance is confirmed dead
    apiQuiet: bool,          // evidence 2: the provider has nothing in progress
  }

  action init = all {
    database' = {
      phase: Idle,
      counter: 0,
    },
    service' = { ready: 0 },
    provider' = {
      inFlight: 0,
      created: 0,
    },
    operator' = {
      instanceGone: false,
      apiQuiet: false,
    },
  }

  action serviceReserves = all {
    database.phase == Idle,
    database.counter < 3,
    database' = {
      phase: Busy,
      counter: database.counter + 1,
    },
    service' = { ready: service.ready + 1 },
    provider' = provider,
    operator' = {
      instanceGone: false,
      apiQuiet: false,
    },
  }
  action serviceSends = all {
    service.ready > 0,
    database' = database,
    service' = { ready: service.ready - 1 },
    provider' = {
      ...provider,
      inFlight: provider.inFlight + 1,
    },
    operator' = operator,
  }
  action providerCreates = all {
    provider.inFlight > 0,
    database' = database,
    service' = service,
    provider' = {
      inFlight: provider.inFlight - 1,
      created: provider.created + 1,
    },
    operator' = operator,
  }
  action requestLost = all {
    provider.inFlight > 0,
    database' = database,
    service' = service,
    provider' = {
      ...provider,
      inFlight: provider.inFlight - 1,
    },
    operator' = operator,
  }
  action timeoutFires = all {
    database.phase == Busy,
    database' = {
      ...database,
      phase: Unknown,
    },
    service' = service,
    provider' = provider,
    operator' = operator,
  }

  // --- the operator. Looking at the provider (`created`, `inFlight`) is allowed
  //     here, because these steps ARE queries to the provider. ---

  action operatorKillsInstance = all {
    database.phase == Unknown,
    database' = database,
    service' = { ready: 0 },
    provider' = provider,
    operator' = {
      ...operator,
      instanceGone: true,
    },
  }

  // (a) The provider's operation list is empty, so nothing is in progress.
  //     What must be established FIRST for this answer to stay true?
  action operatorSeesQuietProvider = all {
    database.phase == Unknown,
    provider.inFlight == 0,
//S
    operator.instanceGone,
//T
//~    // TODO: one more guard
//E
    database' = database,
    service' = service,
    provider' = provider,
    operator' = {
      ...operator,
      apiQuiet: true,
    },
  }

  // The resource exists: adopt it.
  action operatorAdopts = all {
    database.phase == Unknown,
    provider.created == 1,
    database' = {
      ...database,
      phase: Created,
    },
    service' = service,
    provider' = provider,
    operator' = operator,
  }

  // (b) The resource does not exist, and both pieces of evidence are in.
  action operatorResetsCarefully = all {
    database.phase == Unknown,
    provider.created == 0,
//S
    operator.instanceGone,
    operator.apiQuiet,
//T
//~    false, // TODO: replace
//E
    database' = {
      ...database,
      phase: Idle,
    },
    service' = service,
    provider' = provider,
    operator' = operator,
  }

  // "I looked, there is nothing there."
  action operatorResetsAfterLooking = all {
    database.phase == Unknown,
    provider.created == 0,
    database' = {
      ...database,
      phase: Idle,
    },
    service' = service,
    provider' = provider,
    operator' = operator,
  }

  action common = any {
    serviceReserves,
    serviceSends,
    providerCreates,
    requestLost,
    timeoutFires,
    operatorAdopts,
    all {
      database' = database,
      service' = service,
      provider' = provider,
      operator' = operator,
    },
  }
  action step = any {
    common,
    operatorKillsInstance,
    operatorSeesQuietProvider,
    operatorResetsCarefully,
  }
  action lookStep = any {
    common,
    operatorResetsAfterLooking,
  }

  invariant noDuplicateResource = provider.created <= 1
  observation recovered = database.phase == Created and database.counter > 1
}
