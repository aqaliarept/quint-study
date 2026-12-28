// Exercise 14.1: a needle in a haystack of 3,628,800 orders.
// The nodes are upgraded one by one, in any order. Exactly one order is broken.
// The set of nodes is the constant Nodes; the modules needle4 and needle10 at the
// end of this file choose 4 and 10 nodes.
// 1. `quint run exercises/14/needle.qnt --main=needle4`                  -> finds it
// 2. `quint run exercises/14/needle.qnt --main=needle10`                 -> probably finds nothing
// 3. `quint verify exercises/14/needle.qnt --main=needle10 --backend=tlc` -> finds it
// 4. Read the trace and record the full order for 10 nodes. Run: ./check 14.1
module needle {
  const Nodes: Set[int]

//S
  pure val culprit = List(10, 9, 8, 7, 6, 5, 4, 3, 2, 1)
//T
//~  pure val culprit: List[int] = List() // TODO, e.g. List(3, 1, 2, ...)
//E

  var todo: Set[int]
  var last: int
  var fragile: bool

  action init = all {
    todo' = Nodes,
    last' = Nodes.size() + 1,
    fragile' = true,
  }

  action upgrade(n) = all {
    todo.contains(n),
    todo' = todo.exclude(Set(n)),
    last' = n,
    fragile' = (fragile and n == last - 1),
  }

  action step = { nondet n = Nodes.oneOf() upgrade(n) }

  invariant clusterSurvives = not(todo == Set() and fragile)
}

module needle4 {
  import needle(Nodes = 1.to(4)).*
}

module needle10 {
  import needle(Nodes = 1.to(10)).*
}
