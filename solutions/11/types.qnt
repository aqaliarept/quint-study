// Lesson 11: modules. Definitions that the other modules share.
// This module has no variables, so any module may import it.
module types {
  pure val Parcels = Set(1, 2, 3)   // the parcel numbers
  pure val VanSize = 2              // how many parcels fit in the van
}
