// Exercises 11.2 and 11.3: the depot and the courier in one model.
// Run: ./check 11.2   then   ./check 11.3
module system {
  import types.* from "./types"
  // 11.2: pass the names of types on to every module that imports system.
//S
  export types.*
//T
//~  // TODO: export types
//E
  import depot as D from "./depot"
  // 11.2: import the module courier under the name C.
//S
  import courier as C from "./courier"
//T
//~  // TODO: import courier as C
//E

  // 11.2: start the depot and the courier.
  action init = all {
//S
    D::init,
    C::init,
//T
//~    D::init, // TODO: and the courier
//E
  }

  // 11.2: the depot hands p over and the van takes it, in the same step.
  action load(p: int): bool = all {
//S
    D::hand(p),
    C::take(p),
//T
//~    D::hand(p), // TODO: the van takes p
//E
  }

  // 11.2: the courier delivers p, and the depot keeps its stock.
  action drop(p: int): bool = all {
//S
    C::deliver(p),
    D::stutter,
//T
//~    D::stutter, // TODO: the courier delivers p
//E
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
//S
  val onVan = C::van
  val done = C::delivered
//T
//~  val onVan: Set[int] = Set() // TODO
//~  val done: Set[int] = Set() // TODO
//E

  // 11.2: every parcel is at the depot, in the van, or delivered.
//S
  invariant everyParcelKept = atDepot.union(onVan).union(done) == Parcels
//T
//~  invariant everyParcelKept = true // TODO
//E
  invariant vanFits = onVan.size() <= VanSize
}

// 11.3: a second module in this file, with your tests. Run it with
// quint test exercises/11/system.qnt --main=systemTest
module systemTest {
//S
  import system.*

  run loadTest =
    init.then(load(1))
      .expect(atDepot == Set(2, 3) and onVan == Set(1))
      .then(load(2))
      .then(load(3).fail())

  run dropTest =
    init.then(load(1)).then(drop(1))
      .expect(onVan == Set() and done == Set(1) and atDepot.union(onVan).union(done) == Parcels)
//T
//~  // TODO: import system, then write loadTest and dropTest
//E
}
