// Exercise 2.3: the service sends a client token derived from the task, and the provider deduplicates.
// Do not change the actions. Write the invariant noDuplicateResource. Run: ./check 2.3
module token {
  type Memory = Idle | Created

  var memory: Memory    // what the service instance remembers, in its own memory
  var created: int      // how many resources the provider has created for the task
  var tokenKnown: bool  // does the provider still remember the client token of the task?

  action init = all {
    memory' = Idle,
    created' = 0,
    tokenKnown' = false,
  }

  // The service has the task and remembers no create, so it sends a create request
  // with the client token of the task. A provider that remembers the token returns
  // the resource it created before. Otherwise it creates one and remembers the token.
  action serviceCallsProvider = all {
    memory == Idle,
    memory' = Created,
    created' = if (tokenKnown) created else created + 1,
    tokenKnown' = true,
  }

  // The service instance restarts and loses its memory. The task is still there.
  action serviceRestarts = all {
    memory' = Idle,
    created' = created,
    tokenKnown' = tokenKnown,
  }

  // The retention window of the client token ends, and the provider forgets the token.
  action providerForgetsToken = all {
    tokenKnown,
    memory' = memory,
    created' = created,
    tokenKnown' = false,
  }

  action step = any { serviceCallsProvider, serviceRestarts, providerForgetsToken }

  // The same model with a provider that keeps the client token for good.
  action tokenKeptStep = any { serviceCallsProvider, serviceRestarts }

  // The resource is never created twice.
//S
  invariant noDuplicateResource = created <= 1
//T
  invariant noDuplicateResource = true   // TODO
//E
}
