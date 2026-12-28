// Exercise 13.1: a module with a constant.
// Run: ./check 13.1
module courier {
  // 13.1: VanSize is a constant of type int, chosen by each configuration.
//S
  const VanSize: int
//T
//~  pure val VanSize = 2 // TODO: make this a constant
//E

  var van: Set[int]
  var delivered: Set[int]

  action init = all {
    van' = Set(),
    delivered' = Set(),
  }

  action take(p: int): bool = all {
    van.size() < VanSize,
    van' = van.union(Set(p)),
    delivered' = delivered,
  }

  action deliver(p: int): bool = all {
    van.contains(p),
    van' = van.exclude(Set(p)),
    delivered' = delivered.union(Set(p)),
  }

  action stutter = all {
    van' = van,
    delivered' = delivered,
  }
}
