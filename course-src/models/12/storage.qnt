// Exercise 12.1: the storage. It imports no other module, so it cannot read
// the variables of the coordination service. It knows only its own variable and the
// epoch e that arrives with a write. Run: ./check 12.1
module storage {
  var storage: {
    highest: int,      // the highest epoch accepted so far
    log: List[int],    // epochs of accepted writes, in order
  }

  action init = storage' = {
    highest: 0,
    log: List(),
  }

  // 12.1: accept a write with epoch e only if no newer epoch was accepted.
  action storageAccepts(e: int): bool = all {
    storage.log.length() < 4,
//S
    e >= storage.highest,
    storage' = {
      highest: e,
      log: storage.log.append(e),
    },
//T
//~    storage' = {
//~      highest: storage.highest,
//~      log: storage.log.append(e),
//~    },
//E
  }

  action stutter = storage' = storage
}
