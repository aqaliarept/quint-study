// Exercise 5.2: records. The car park as one record.
// Run: ./check 5.2
module garage {
  // 5.2: four fields: open (bool), free and taken (sets of spot numbers),
  // and parked, which counts how many times a car has parked.
  type State = {
    open: bool,
    free: Set[int],
    taken: Set[int],
    parked: int,
  }
  var s: State

  // 5.2: open, spots 1 to 3 free, nothing taken, parked 0. Write every field.
  action init =
    s' = {
      open: true,
      free: 1.to(3),
      taken: Set(),
      parked: 0,
    }

  // 5.2: while open, a car parks in spot 1: the spot moves from free to taken
  // and parked grows by one. Use the spread for the field that stays the same.
  action parkIn1 = all {
    s.open,
    s.free.contains(1),
    s' = {
      ...s,
      free: s.free.exclude(Set(1)),
      taken: s.taken.union(Set(1)),
      parked: s.parked + 1,
    },
  }

  action close = all {
    s.open,
    s' = {
      ...s,
      open: false,
    },
  }

  // s' = s is a step that changes nothing: a trace can go on after the car park closes (lesson 8).
  action step = any {
    parkIn1,
    close,
    s' = s,
  }
}
