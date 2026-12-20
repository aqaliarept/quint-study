// The depot keeps the parcels that are not loaded yet.
module depot {
  import types.* from "./types"

  var stock: Set[int]

  action init = stock' = Parcels

  // The depot hands parcel p to the van.
  action hand(p: int): bool = all {
    stock.contains(p),
    stock' = stock.exclude(Set(p)),
  }

  // The depot keeps its stock, for a step in which another module acts.
  action stutter = stock' = stock
}
