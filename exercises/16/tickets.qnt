// Exercises 16.1 to 16.3: functions, sum types, match and strings.
// A box office sells 3 seats. Each buyer gives a name.
// Run: ./check 16.1, ./check 16.2, then ./check 16.3
module tickets {
  pure val Capacity = 3
  pure val Names = Set("ana", "bo", "cy", "dee", "")

  // 16.1: add the case Rejected, which carries the reason as a string.
  type Reply = Waiting | SoldOut | Ticket(int) // TODO: add Rejected(str)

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
  pure def book(sold, holders, name) = Waiting // TODO: types, then the rules

  action init = s' = { sold: 0, holders: Set(), last: Waiting }

  // 16.2: ask book for a reply. For Ticket(n): record the sale (sold becomes n,
  // name joins holders). For every other reply: change nothing but last.
  action buy(name) = {
    val r = book(s.sold, s.holders, name)
    // TODO: a Ticket must also record the sale
    s' = {
      ...s,
      last: r,
    }
  }

  action step = {
    nondet name = Names.oneOf()
    buy(name)
  }

  invariant seatsCounted = s.holders.size() == s.sold

  // 16.3: the seat number of the last reply, or 0 if the last reply is not a Ticket.
  val lastSeat = 0 // TODO

  // 16.3: the last request came from a name that already holds a ticket.
  observation sameNameTwice = false // TODO
}
