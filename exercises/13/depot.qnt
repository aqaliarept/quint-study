// The depot keeps the parcels that are not loaded yet.
// The set of parcels is a constant: each configuration chooses it.
module depot {
  const Parcels: Set[int]

  var stock: Set[int]

  action init = stock' = Parcels

  action hand(p: int): bool = all {
    stock.contains(p),
    stock' = stock.exclude(Set(p)),
  }

  action stutter = stock' = stock
}
