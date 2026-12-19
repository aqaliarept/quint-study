// Exercise 12.1: a needle in a haystack of 3,628,800 orders.
// Ten nodes are upgraded one by one, in any order. Exactly one order is broken.
// 1. `quint run exercises/12/needle.qnt`                 -> probably finds nothing
// 2. `quint verify exercises/12/needle.qnt --backend=tlc` -> finds it
// 3. Read the trace and record the full order below. Run: ./check 12.1
module needle {
  pure val Nodes = 1.to(10)

//S
  pure val culprit = List(10, 9, 8, 7, 6, 5, 4, 3, 2, 1)
//T
  pure val culprit: List[int] = List() // TODO, e.g. List(3, 1, 2, ...)
//E

  var todo: Set[int]
  var last: int
  var fragile: bool

  action init = all { todo' = Nodes, last' = 11, fragile' = true }

  action upgrade(n) = all {
    todo.contains(n),
    todo' = todo.exclude(Set(n)),
    last' = n,
    fragile' = (fragile and n == last - 1),
  }

  action step = { nondet n = Nodes.oneOf() upgrade(n) }

  invariant clusterSurvives = not(todo == Set() and fragile)
}
