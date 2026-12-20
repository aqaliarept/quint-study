// Exercise 17.1: the gatekeeper's decision as a pure function.
// This module has no variables: it only decides. The module gate in gate.qnt
// holds the state and calls answer. Run: ./check 17.1
module logic {
  type Phase = Idle | Busy
  type Row = { epoch: int, counter: int, phase: Phase }

  // What the database answers to "may I send a request?"
  type Answer = StaleLeader | NotActivated | RowBusy | Granted(int)

  // 17.1: compare the caller's epoch with the row.
  //   older than the row  -> StaleLeader
  //   newer than the row  -> NotActivated
  //   equal, row not Idle -> RowBusy
  //   otherwise           -> Granted(the next counter value)
  pure def answer(row: Row, epoch: int): Answer =
//S
    if (epoch < row.epoch) StaleLeader
    else if (epoch > row.epoch) NotActivated
    else if (row.phase != Idle) RowBusy
    else Granted(row.counter + 1)
//T
    RowBusy // TODO: if (...) ... else if (...) ... else ...
//E
}
