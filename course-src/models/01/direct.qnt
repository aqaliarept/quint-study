// Exercise 1.1: the service calls the provider directly.
// Replace each TODO. Run: ./check 1.1
module direct {
  type Memory = Idle | Created

  var memory: Memory  // what the service instance remembers, in its own memory
  var created: int    // how many resources really exist at the provider

  action init = all {
    memory' = Idle,
    created' = 0,
  }

  // Allowed only when the service instance remembers no create.
  // The provider creates the resource, and the service instance remembers it.
  action serviceCallsProvider = all {
//S
    memory == Idle,
    memory' = Created,
    created' = created + 1,
//T
//~    false,              // TODO: replace with the guard
//~    memory' = memory,   // TODO
//~    created' = created, // TODO
//E
  }

  action step = any { serviceCallsProvider }
}
