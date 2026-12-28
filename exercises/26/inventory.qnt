// Exercises 26.1 and 26.2: building sets with tuples, map and filter,
// string map keys and setBy.
// A small warehouse: customers order apples and pears, the warehouse ships.
// Run: ./check 26.1   then   ./check 26.2
module inventory {
  pure val Items = Set("apple", "pear")

  type Order = {
    item: str,
    qty: int,
  }

  // 26.1: every order of one item with a quantity of 1 or 2, as a record.
  pure val Orders: Set[Order] =
    Set() // TODO: tuples(...).map(...)

  type State = {
    stock: str -> int,     // item -> units in the warehouse
    pending: Set[Order],   // orders that are not shipped yet
  }
  var s: State

  action init = s' = { stock: Items.mapBy(_ => 2), pending: Set() }

  action order(o) = all {
    not(s.pending.contains(o)),
    s' = {
      ...s,
      pending: s.pending.union(Set(o)),
    },
  }

  // 26.1: ship a pending order if the stock of its item is large enough.
  // The stock of that item goes down by the quantity; use setBy.
  action ship(o) = all {
    false, // TODO guard
    s' = s, // TODO update
  }

  action step = {
    nondet o = Orders.oneOf()
    any {
      order(o),
      ship(o),
      s' = s,
    }
  }

  invariant stockNeverNegative = Items.forall(i => s.stock.get(i) >= 0)

  // 26.2: the pending orders for item i.
  def waitingFor(i) =
    s.pending // TODO: only the orders for i

  // 26.2: two apple orders wait, and no apples are left.
  observation appleBacklog = false // TODO
}
