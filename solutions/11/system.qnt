// Exercises 11.2 and 11.3: the depot and the courier in one model.
// Run: ./check 11.2   then   ./check 11.3
module system {
  import types.* from "./types"
  // 11.2: pass the names of types on to every module that imports system.
  export types.*
  import depot as D from "./depot"
  // 11.2: import the module courier under the name C.
  import courier as C from "./courier"

  // 11.2: start the depot and the courier.
  action init = all {
    D::init,
    C::init,
  }

  // 11.2: the depot hands p over and the van takes it, in the same step.
  action load(p: int): bool = all {
    D::hand(p),
    C::take(p),
  }

  // 11.2: the courier delivers p, and the depot keeps its stock.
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

  // What tests and invariants read.
  val atDepot = D::stock
  // 11.2: the parcels in the van, and the delivered parcels.
  val onVan = C::van
  val done = C::delivered

  // 11.2: every parcel is at the depot, in the van, or delivered.
  invariant everyParcelKept = atDepot.union(onVan).union(done) == Parcels
  invariant vanFits = onVan.size() <= VanSize
}

// 11.3: a second module in this file, with your tests. Run it with
// quint test exercises/11/system.qnt --main=systemTest
module systemTest {
  import system.*

  run loadTest =
    init.then(load(1))
      .expect(atDepot == Set(2, 3) and onVan == Set(1))
      .then(load(2))
      .then(load(3).fail())

  run dropTest =
    init.then(load(1)).then(drop(1))
      .expect(onVan == Set() and done == Set(1) and atDepot.union(onVan).union(done) == Parcels)
}
