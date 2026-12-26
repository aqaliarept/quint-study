// Exercise 12.1: the storage. It imports no other module, so it cannot read
// the variables of the coordination service. It knows only its own variables and the
// epoch e that arrives with a write. Run: ./check 12.1
module storage {
  var highest: int      // the highest epoch accepted so far
  var log: List[int]    // epochs of accepted writes, in order

  action init = all { highest' = 0, log' = List() }

  // 12.1: accept a write with epoch e only if no newer epoch was accepted.
  action accept(e: int): bool = all {
    log.length() < 4,
//S
    e >= highest,
    log' = log.append(e),
    highest' = e,
//T
    log' = log.append(e),
    highest' = highest,
//E
  }

  action stutter = all { highest' = highest, log' = log }
}
