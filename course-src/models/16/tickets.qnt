// Exercises 16.1 to 16.3: functions, sum types, match and strings.
// A box office sells 3 seats. Each buyer gives a name.
// Run: ./check 16.1, ./check 16.2, then ./check 16.3
module tickets {
  pure val Capacity = 3
  pure val Names = Set("ana", "bo", "cy", "dee", "")

  // 16.1: add the case Rejected, which carries the reason as a string.
//S
  type Reply = Waiting | SoldOut | Ticket(int) | Rejected(str)
//T
//~  type Reply = Waiting | SoldOut | Ticket(int) // TODO: add Rejected(str)
//E

  type State = {
    sold: int,            // seats sold so far
    holders: Set[str],    // names that hold a ticket
    last: Reply,          // the reply to the last request
  }
  var s: State

  // 16.1: the box office's rules, checked in this order:
  //   an empty name gets Rejected("no name"),
  //   a name in holders gets Rejected("has a ticket"),
  //   when sold has reached Capacity the reply is SoldOut,
  //   otherwise the reply is Ticket(sold + 1), the next seat number.
  // Write the types of the parameters and of the result.
//S
  pure def book(sold: int, holders: Set[str], name: str): Reply =
    if (name == "") Rejected("no name")
    else if (holders.contains(name)) Rejected("has a ticket")
    else if (sold >= Capacity) SoldOut
    else Ticket(sold + 1)
//T
//~  pure def book(sold, holders, name) = Waiting // TODO: types, then the rules
//E

  action init = s' = { sold: 0, holders: Set(), last: Waiting }

  // 16.2: ask book for a reply. For Ticket(n): record the sale (sold becomes n,
  // name joins holders). For every other reply: change nothing but last.
  action buy(name) = {
    val r = book(s.sold, s.holders, name)
//S
    match r {
      | Ticket(n) => s' = { sold: n, holders: s.holders.union(Set(name)), last: r }
      | _ => s' = { ...s, last: r }
    }
//T
//~    // TODO: a Ticket must also record the sale
//~    s' = {
//~      ...s,
//~      last: r,
//~    }
//E
  }

  action step = {
    nondet name = Names.oneOf()
    buy(name)
  }

  invariant seatsCounted = s.holders.size() == s.sold

  // 16.3: the seat number of the last reply, or 0 if the last reply is not a Ticket.
//S
  val lastSeat = match s.last {
    | Ticket(n) => n
    | _ => 0
  }
//T
//~  val lastSeat = 0 // TODO
//E

  // 16.3: the last request came from a name that already holds a ticket.
//S
  observation sameNameTwice = s.last == Rejected("has a ticket")
//T
//~  observation sameNameTwice = false // TODO
//E
}
