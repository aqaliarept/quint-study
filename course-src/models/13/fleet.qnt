// Exercise 13.3: two instances of the same module, each with its own variables.
// Run: ./check 13.3
module fleet {
  pure val Parcels = Set(1, 2, 3)

  import depot(Parcels = Parcels) as D from "./depot"
  // 13.3: a bike that holds 1 parcel and a truck that holds 3, both made from courier.
//S
  import courier(VanSize = 1) as bike from "./courier"
  import courier(VanSize = 3) as truck from "./courier"
//T
//~  // TODO: the two imports
//E

  // 13.3: start the depot and both vehicles.
  action init = all {
//S
    D::init,
    bike::init,
    truck::init,
//T
//~    D::init, // TODO
//E
  }

  // 13.3: the depot hands p to one vehicle. The other vehicle keeps its variables.
  action toBike(p: int): bool = all {
//S
    D::hand(p),
    bike::take(p),
    truck::stutter,
//T
//~    false, // TODO
//E
  }
  action toTruck(p: int): bool = all {
//S
    D::hand(p),
    truck::take(p),
    bike::stutter,
//T
//~    false, // TODO
//E
  }

  // 13.3: one vehicle delivers p. The depot and the other vehicle keep their variables.
  action bikeDelivers(p: int): bool = all {
//S
    bike::deliver(p),
    truck::stutter,
    D::stutter,
//T
//~    false, // TODO
//E
  }
  action truckDelivers(p: int): bool = all {
//S
    truck::deliver(p),
    bike::stutter,
    D::stutter,
//T
//~    false, // TODO
//E
  }

  action step = {
    nondet p = Parcels.oneOf()
    any {
      toBike(p),
      toTruck(p),
      bikeDelivers(p),
      truckDelivers(p),
    }
  }

  val atDepot = D::stock
  // 13.3: the parcels on the bike, on the truck, and delivered by either vehicle.
//S
  val onBike = bike::van
  val onTruck = truck::van
  val done = bike::delivered.union(truck::delivered)
//T
//~  val onBike: Set[int] = Set() // TODO
//~  val onTruck: Set[int] = Set() // TODO
//~  val done: Set[int] = Set() // TODO
//E

  invariant everyParcelKept = atDepot.union(onBike).union(onTruck).union(done) == Parcels
  invariant bikeFits = onBike.size() <= 1
  // Together the four places hold no more parcels than there are: with everyParcelKept, no parcel is in two places.
  invariant parcelInOnePlace = atDepot.size() + onBike.size() + onTruck.size() + done.size() <= Parcels.size()
}
