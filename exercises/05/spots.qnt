// Exercise 5.1: sets. A car park with three spots, as two sets of spot numbers.
// Run: ./check 5.1
module spots {
  var free: Set[int]    // spots nobody uses
  var taken: Set[int]   // spots with a car

  // 5.1: spots 1 to 3 are free (write it with 1.to(3)), and none is taken.
  action init = all {
    free' = Set(), // TODO
    taken' = Set(),
  }

  action parkIn1 = all {
    free.contains(1),
    free' = free.exclude(Set(1)),
    taken' = taken.union(Set(1)),
  }

  // 5.1: like parkIn1, for spot 2.
  action parkIn2 = all {
    false, // TODO guard
    // TODO update
    free' = free,
    taken' = taken,
  }

  action leave1 = all {
    taken.contains(1),
    taken' = taken.exclude(Set(1)),
    free' = free.union(Set(1)),
  }

  action step = any {
    parkIn1,
    parkIn2,
    leave1,
  }

  // 5.1: no spot is free and taken at the same time (use intersect).
  invariant noSpotTwice = true // TODO

  // 5.1: spot 3 stays free (use in).
  invariant spot3Free = true // TODO

  // 5.1: two spots are taken (use size).
  observation twoTaken = false // TODO
}
