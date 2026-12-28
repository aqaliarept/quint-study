// Exercise 13.2: one small module per configuration.
// Run a configuration with --main, for example:
//   quint verify exercises/13/configs.qnt --main=p3v2 --backend=tlc --invariant=everyParcelKept
// Run: ./check 13.2
module p3v2 {
  import system(Parcels = Set(1, 2, 3), VanSize = 2).* from "./system"
}

// 13.2: four parcels, 1 to 4, and a van for two of them.
module p4v2 {
//S
  import system(Parcels = 1.to(4), VanSize = 2).* from "./system"
//T
//~  // TODO
//E
}

// 13.2: two parcels, 1 and 2, and a van for two of them.
module p2v2 {
//S
  import system(Parcels = Set(1, 2), VanSize = 2).* from "./system"
//T
//~  // TODO
//E
}
