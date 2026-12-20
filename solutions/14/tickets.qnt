// Exercises 14.1 to 14.3: functions, sum types, match and strings.
// A box office sells 3 seats. Each buyer gives a name.
// Run: ./check 14.1, ./check 14.2, then ./check 14.3
module tickets {
  pure val Capacity = 3
  pure val Names = Set("ana", "bo", "cy", "dee", "")

  // 14.1: add the case Rejected, which carries the reason as a string.
  type Reply = Waiting | SoldOut | Ticket(int) | Rejected(str)

  type State = {
    sold: int,            // seats sold so far
    holders: Set[str],    // names that hold a ticket
    last: Reply,          // the reply to the last request
  }
  var s: State

  // 14.1: the box office's rules, checked in this order:
  //   an empty name gets Rejected("no name"),
  //   a name in holders gets Rejected("has a ticket"),
  //   when sold has reached Capacity the reply is SoldOut,
  //   otherwise the reply is Ticket(sold + 1), the next seat number.
  // Write the types of the parameters and of the result.
  pure def book(sold: int, holders: Set[str], name: str): Reply =
    if (name == "") Rejected("no name")
    else if (holders.contains(name)) Rejected("has a ticket")
    else if (sold >= Capacity) SoldOut
    else Ticket(sold + 1)

  action init = s' = { sold: 0, holders: Set(), last: Waiting }

  // 14.2: ask book for a reply. For Ticket(n): record the sale (sold becomes n,
  // name joins holders). For every other reply: change nothing but last.
  action buy(name) = {
    val r = book(s.sold, s.holders, name)
    match r {
      | Ticket(n) => s' = { sold: n, holders: s.holders.union(Set(name)), last: r }
      | _ => s' = { ...s, last: r }
    }
  }

  action step = {
    nondet name = Names.oneOf()
    buy(name)
  }

  invariant seatsCounted = s.holders.size() == s.sold

  // 14.3: the seat number of the last reply, or 0 if the last reply is not a Ticket.
  val lastSeat = match s.last {
    | Ticket(n) => n
    | _ => 0
  }

  // 14.3: the last request came from a name that already holds a ticket.
  observation sameNameTwice = s.last == Rejected("has a ticket")
}
