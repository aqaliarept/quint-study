// Exercises 24.1 and 24.2: building sets with tuples, map and filter,
// string map keys and setBy.
// A small warehouse: customers order apples and pears, the warehouse ships.
// Run: ./check 24.1   then   ./check 24.2
module inventory {
  pure val Items = Set("apple", "pear")

  type Order = { item: str, qty: int }

  // 24.1: every order of one item with a quantity of 1 or 2, as a record.
  pure val Orders: Set[Order] =
//S
    tuples(Items, Set(1, 2)).map(((i, q)) => { item: i, qty: q })
//T
    Set() // TODO: tuples(...).map(...)
//E

  type State = {
    stock: str -> int,     // item -> units in the warehouse
    pending: Set[Order],   // orders that are not shipped yet
  }
  var s: State

  action init = s' = { stock: Items.mapBy(_ => 2), pending: Set() }

  action order(o) = all {
    not(s.pending.contains(o)),
    s' = { ...s, pending: s.pending.union(Set(o)) },
  }

  // 24.1: ship a pending order if the stock of its item is large enough.
  // The stock of that item goes down by the quantity; use setBy.
  action ship(o) = all {
//S
    s.pending.contains(o), s.stock.get(o.item) >= o.qty,
    s' = { stock: s.stock.setBy(o.item, n => n - o.qty), pending: s.pending.exclude(Set(o)) },
//T
    false, // TODO guard
    s' = s, // TODO update
//E
  }

  action step = {
    nondet o = Orders.oneOf()
    any { order(o), ship(o), s' = s }
  }

  invariant stockNeverNegative = Items.forall(i => s.stock.get(i) >= 0)

  // 24.2: the pending orders for item i.
  def waitingFor(i) =
//S
    s.pending.filter(o => o.item == i)
//T
    s.pending // TODO: only the orders for i
//E

  // 24.2: two apple orders wait, and no apples are left.
//S
  observation appleBacklog = waitingFor("apple").size() == 2 and s.stock.get("apple") == 0
//T
  observation appleBacklog = false // TODO
//E
}
