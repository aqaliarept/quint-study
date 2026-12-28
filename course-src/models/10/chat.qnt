// Exercise 10.1: lists.
// Two people chat. The log keeps the sender of each message, in order.
// Run: ./check 10.1
module chat {
  pure val People = Set(1, 2)

  type State = {
    log: List[int],   // sender of each message, oldest first
  }
  var s: State

  action init = s' = { log: List() }

  // The first message of the chat.
  action start(p) = all {
    s.log.length() == 0,
    s' = { log: s.log.append(p) },
  }

  // 10.1: p answers. The log must not be empty, must hold fewer than 4 messages,
  // and the last message must come from the other person.
  action reply(p) =
//S
  {
    val n = s.log.length()
    all {
      n > 0,
      n < 4,
      s.log[n - 1] != p,
      s' = { log: s.log.append(p) },
    }
  }
//T
//~    // TODO: name the log length with val, then guard and update
//~    all {
//~      false,
//~      s' = s,
//~    }
//E

  action step = {
    nondet p = People.oneOf()
    any {
      start(p),
      reply(p),
    }
  }

  // 10.1: no two neighbouring messages come from the same person.
//S
  invariant turnsAlternate =
    s.log.indices().forall(i => i + 1 < s.log.length() implies s.log[i] != s.log[i + 1])
//T
//~  invariant turnsAlternate = true // TODO
//E

  observation longChat = s.log.length() == 4
}
