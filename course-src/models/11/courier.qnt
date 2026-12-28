// Exercise 11.1: a module that imports one name from another module.
// Run: ./check 11.1
module courier {
  // 11.1: import only VanSize from the module types in the file types.qnt.
//S
  import types.VanSize from "./types"
//T
//~  // TODO: import VanSize
//E

  var van: Set[int]         // parcels in the van
  var delivered: Set[int]   // parcels given to their receiver

  action init = all {
    van' = Set(),
    delivered' = Set(),
  }

  // 11.1: the van takes parcel p while it holds fewer than VanSize parcels.
  action take(p: int): bool = all {
//S
    van.size() < VanSize,
    van' = van.union(Set(p)),
    delivered' = delivered,
//T
//~    false, // TODO guard
//~    // TODO update
//~    van' = van,
//~    delivered' = delivered,
//E
  }

  // 11.1: parcel p leaves the van and is delivered.
  action deliver(p: int): bool = all {
//S
    van.contains(p),
    van' = van.exclude(Set(p)),
    delivered' = delivered.union(Set(p)),
//T
//~    false, // TODO guard
//~    // TODO update
//~    van' = van,
//~    delivered' = delivered,
//E
  }

  // The courier keeps both variables, for a step in which another module acts.
  action stutter = all {
    van' = van,
    delivered' = delivered,
  }
}
