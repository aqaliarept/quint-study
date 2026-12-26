// Exercise 21.1: releasing an Unknown resource record by hand.
// An operator looks at the provider: no resource there. Is it safe to unlock?
// 1. See what goes wrong: quint run exercises/21/evidence.qnt --step=naiveStep
// 2. Complete the two guards of the careful procedure. Run: ./check 21.1
module evidence {
  type Phase = Idle | Busy | Unknown | Created

  // One field for each part of the system. An action names the parts it changes
  // and copies the others with ...s.
  type State = {
    database: { phase: Phase, attempts: int },   // the resource record, and the attempts (only for the bound)
    service: { ready: int },   // permissions held by (possibly paused) service instances
    provider: {
      inFlight: int,           // requests the provider accepted but has not finished
      created: int,            // the resources that exist
    },
    operator: {
      instanceGone: bool,      // evidence 1: the old service instance is confirmed dead
      apiQuiet: bool,          // evidence 2: the provider has nothing in progress
    },
  }
  var s: State

  action init = s' = {
    database: { phase: Idle, attempts: 0 },
    service: { ready: 0 },
    provider: { inFlight: 0, created: 0 },
    operator: { instanceGone: false, apiQuiet: false },
  }

  action serviceReserves = all {
    s.database.phase == Idle, s.database.attempts < 3,
    s' = { ...s,
      database: { phase: Busy, attempts: s.database.attempts + 1 },
      service: { ready: s.service.ready + 1 },
      operator: { instanceGone: false, apiQuiet: false },
    },
  }
  action serviceSends = all {
    s.service.ready > 0,
    s' = { ...s,
      service: { ready: s.service.ready - 1 },
      provider: { ...s.provider, inFlight: s.provider.inFlight + 1 },
    },
  }
  action providerCreates = all {
    s.provider.inFlight > 0,
    s' = { ...s, provider: { inFlight: s.provider.inFlight - 1, created: s.provider.created + 1 } },
  }
  action requestLost = all {
    s.provider.inFlight > 0,
    s' = { ...s, provider: { ...s.provider, inFlight: s.provider.inFlight - 1 } },
  }
  action timeoutFires = all {
    s.database.phase == Busy, s' = { ...s, database: { ...s.database, phase: Unknown } },
  }

  // --- the operator. Looking at the provider (`created`, `inFlight`) is allowed
  //     here, because these steps ARE queries to the provider. ---

  action operatorKillsInstance = all {
    s.database.phase == Unknown,
    s' = { ...s, service: { ready: 0 }, operator: { ...s.operator, instanceGone: true } },
  }

  // (a) The provider's operation list is empty, so nothing is in progress.
  //     What must be established FIRST for this answer to stay true?
  action operatorSeesQuietProvider = all {
    s.database.phase == Unknown, s.provider.inFlight == 0,
//S
    s.operator.instanceGone,
//T
    // TODO: one more guard
//E
    s' = { ...s, operator: { ...s.operator, apiQuiet: true } },
  }

  // The resource exists: adopt it.
  action operatorAdopts = all {
    s.database.phase == Unknown, s.provider.created == 1,
    s' = { ...s, database: { ...s.database, phase: Created } },
  }

  // (b) The resource does not exist, and both pieces of evidence are in.
  action operatorResetsCarefully = all {
    s.database.phase == Unknown, s.provider.created == 0,
//S
    s.operator.instanceGone, s.operator.apiQuiet,
//T
    false, // TODO: replace
//E
    s' = { ...s, database: { ...s.database, phase: Idle } },
  }

  // "I looked, there is nothing there."
  action operatorResetsNaively = all {
    s.database.phase == Unknown, s.provider.created == 0,
    s' = { ...s, database: { ...s.database, phase: Idle } },
  }

  action common = any {
    serviceReserves, serviceSends, providerCreates, requestLost, timeoutFires, operatorAdopts, s' = s,
  }
  action step = any { common, operatorKillsInstance, operatorSeesQuietProvider, operatorResetsCarefully }
  action naiveStep = any { common, operatorResetsNaively }

  invariant noDuplicateResource = s.provider.created <= 1
  observation recovered = s.database.phase == Created and s.database.attempts > 1
}
