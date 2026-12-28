// Exercise 13.1: the system passes its constants on to its components.
// Run: ./check 13.1
module system {
  const Parcels: Set[int]
  const VanSize: int

  import depot(Parcels = Parcels) as D from "./depot"
  // 13.1: import courier with its constant VanSize set to the VanSize of system.
//S
  import courier(VanSize = VanSize) as C from "./courier"
//T
//~  import courier as C from "./courier" // TODO: set the constant
//E

  action init = all {
    D::init,
    C::init,
  }
  action load(p: int): bool = all {
    D::hand(p),
    C::take(p),
  }
  action drop(p: int): bool = all {
    C::deliver(p),
    D::stutter,
  }

  action step = {
    nondet p = Parcels.oneOf()
    any {
      load(p),
      drop(p),
    }
  }

  val atDepot = D::stock
  val onVan = C::van
  val done = C::delivered

  invariant everyParcelKept = atDepot.union(onVan).union(done) == Parcels
  invariant vanFits = onVan.size() <= VanSize
  // The van never holds every parcel at once.
  invariant neverAllOnVan = onVan != Parcels
}
