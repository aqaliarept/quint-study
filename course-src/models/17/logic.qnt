// Exercise 17.3: the gatekeeper's decision as a pure function.
// This module has no variables: it only decides. The module gate in gate.qnt
// holds the state and calls answer. Run: ./check 17.3
module logic {
  type Phase = Idle | Busy
  type ResourceRecord = {
    epoch: int,
    counter: int,
    phase: Phase,
  }

  // What the database answers to "may I send a request?"
  type Answer = StaleLeader | NotActivated | RecordBusy | Granted(int)

  // 17.3: compare the epoch of the service instance that asks with the resource record.
  //   older than the resource record  -> StaleLeader
  //   newer than the resource record  -> NotActivated
  //   equal, resource record not Idle -> RecordBusy
  //   otherwise           -> Granted(the next counter value)
  pure def answer(record: ResourceRecord, epoch: int): Answer =
//S
    if (epoch < record.epoch) StaleLeader
    else if (epoch > record.epoch) NotActivated
    else if (record.phase != Idle) RecordBusy
    else Granted(record.counter + 1)
//T
//~    RecordBusy // TODO: if (...) ... else if (...) ... else ...
//E
}
