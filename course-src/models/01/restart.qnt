// Exercise 1.3: the service instance restarts.
// Write the action `serviceRestarts`: it is allowed in every state, the service
// instance loses its memory (memory becomes Idle), and the provider keeps its
// resources. It is already part of `step`. Run: ./check 1.3
module restart {
  type Memory = Idle | Created

  var memory: Memory
  var created: int

  action init = all {
    memory' = Idle,
    created' = 0,
  }

  action serviceCallsProvider = all {
    memory == Idle,
    memory' = Created,
    created' = created + 1,
  }

  action serviceRestarts = all {
//S
    memory' = Idle,
    created' = created,
//T
//~    false,              // TODO
//~    memory' = memory,   // TODO
//~    created' = created,
//E
  }

  action step = any {
    serviceCallsProvider,
    serviceRestarts,
  }
}
