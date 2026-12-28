// Exercise 2.1: the service calls the provider directly.
// Do not change the actions. Write the invariant noDuplicateResource. Run: ./check 2.1
module direct {
  type Memory = Idle | Created

  var memory: Memory  // what the service instance remembers, in its own memory
  var created: int    // how many resources really exist at the provider

  action init = all {
    memory' = Idle,
    created' = 0,
  }

  // The service has the task and remembers no create, so it calls the provider.
  // The provider creates the resource, and the service remembers it.
  action serviceCallsProvider = all {
    memory == Idle,
    memory' = Created,
    created' = created + 1,
  }

  // The service instance restarts and loses its memory. The task is still there.
  action serviceRestarts = all {
    memory' = Idle,
    created' = created,
  }

  action step = any {
    serviceCallsProvider,
    serviceRestarts,
  }

  // The resource is never created twice.
//S
  invariant noDuplicateResource = created <= 1
//T
//~  invariant noDuplicateResource = true   // TODO
//E
}
