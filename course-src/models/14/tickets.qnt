// Exercises 14.1 and 14.2: functions, sum types, match and strings.
// A box office sells 3 seats. Each buyer gives a name.
// Run: ./check 14.1   then   ./check 14.2
module tickets {
  pure val Capacity = 3
  pure val Names = Set("ana", "bo", "cy", "dee", "")

  type Reply = Waiting | SoldOut | Ticket(int) | Rejected(str)

  type State = {
    sold: int,            // seats sold so far
    holders: Set[str],    // names that hold a ticket
    last: Reply,          // the reply to the last request
  }
  var s: State

  // The box office's rules. Ticket(n) is seat number n.
  pure def book(sold: int, holders: Set[str], name: str): Reply =
    if (name == "") Rejected("no name")
    else if (holders.contains(name)) Rejected("has a ticket")
    else if (sold >= Capacity) SoldOut
    else Ticket(sold + 1)

  action init = s' = { sold: 0, holders: Set(), last: Waiting }

  // 14.1: ask book for a reply. For Ticket(n): record the sale (sold becomes n,
  // name joins holders). For every other reply: change nothing but last.
  action buy(name) = {
    val r = book(s.sold, s.holders, name)
//S
    match r {
      | Ticket(n) => s' = { sold: n, holders: s.holders.union(Set(name)), last: r }
      | _ => s' = { ...s, last: r }
    }
//T
    s' = { ...s, last: r } // TODO: a Ticket must also record the sale
//E
  }

  action step = {
    nondet name = Names.oneOf()
    buy(name)
  }

  invariant seatsCounted = s.holders.size() == s.sold

  // 14.2: the seat number of the last reply, or 0 if the last reply is not a Ticket.
//S
  val lastSeat = match s.last {
    | Ticket(n) => n
    | _ => 0
  }
//T
  val lastSeat = 0 // TODO
//E

  // 14.2: the last request came from a name that already holds a ticket.
//S
  observation sameNameTwice = s.last == Rejected("has a ticket")
//T
  observation sameNameTwice = false // TODO
//E
}
