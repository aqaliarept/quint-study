// Exercises 11.1 and 11.2: the database as gatekeeper.
// Run: ./check 11.1   then   ./check 11.2
module gate {
  pure val Pods = Set(1, 2)

  type Phase = Idle | Busy
  type Row = { epoch: int, counter: int, phase: Phase }

  // What the database answers to "may I send a request?"
  type Answer = StaleLeader | NotActivated | GatewayBusy | Granted(int)

  // 11.1: compare the caller's epoch with the row.
  //   older than the row  -> StaleLeader
  //   newer than the row  -> NotActivated
  //   equal, row not Idle -> GatewayBusy
  //   otherwise           -> Granted(the next counter value)
  pure def answer(row: Row, epoch: int): Answer =
//S
    if (epoch < row.epoch) StaleLeader
    else if (epoch > row.epoch) NotActivated
    else if (row.phase != Idle) GatewayBusy
    else Granted(row.counter + 1)
//T
    GatewayBusy // TODO: if (...) ... else if (...) ... else ...
//E

  type State = {
    leaseOwner: int, leaseEpoch: int,    // the election
    localEpoch: int -> int,              // what each pod was given
    row: Row,                            // the database
    grantedTo: int,                      // pod that got the latest token
  }
  var s: State

  action init = s' = {
    leaseOwner: 0, leaseEpoch: 0, localEpoch: Pods.mapBy(_ => 0),
    row: { epoch: 0, counter: 0, phase: Idle }, grantedTo: 0
  }

  action elect(p) = all {
    s.leaseOwner == 0, s.leaseEpoch < 3,
    s' = { ...s, leaseOwner: p, leaseEpoch: s.leaseEpoch + 1,
           localEpoch: s.localEpoch.set(p, s.leaseEpoch + 1) },
  }
  action expire = all { s.leaseOwner != 0, s' = { ...s, leaseOwner: 0 } }

  // 11.2 (a): p registers its epoch. Only forwards: never replace a newer epoch.
  // phase and counter must survive: an old request may still be running.
  action activate(p) = all {
//S
    s.localEpoch.get(p) > s.row.epoch,
    s' = { ...s, row: { ...s.row, epoch: s.localEpoch.get(p) } },
//T
    false, s' = { ...s, grantedTo: s.grantedTo }, // TODO
//E
  }

  action request(p) = all {
    s.localEpoch.get(p) > 0, s.row.counter < 3,
    match answer(s.row, s.localEpoch.get(p)) {
      | Granted(n) => s' = { ...s, row: { ...s.row, counter: n, phase: Busy }, grantedTo: p }
      | _ => s' = s     // refused: nothing changes
    },
  }
  action complete = all { s.row.phase == Busy, s' = { ...s, row: { ...s.row, phase: Idle } } }

  action step = {
    nondet p = Pods.oneOf()
    any { elect(p), expire, activate(p), request(p), complete, s' = s }
  }

  // 11.2 (b): an already replaced leader still holds the latest token: the pod
  // in grantedTo is behind leaseEpoch while the row is Busy.
//S
  observation grantInGap = and {
    s.row.phase == Busy,
    Pods.exists(p => p == s.grantedTo and s.localEpoch.get(p) < s.leaseEpoch),
  }
//T
  observation grantInGap = false // TODO
//E

  // 11.2 (c): the database never holds an epoch that the election did not issue.
//S
  invariant onlyIssuedEpochs = s.row.epoch <= s.leaseEpoch
//T
  invariant onlyIssuedEpochs = true // TODO
//E

  // The forbidden shortcut: after StaleLeader, a pod invents its own new epoch.
  action selfPromote(p) = all {
    s.localEpoch.get(p) > 0, s.localEpoch.get(p) < s.row.epoch, s.row.epoch < 4,
    s' = { ...s, localEpoch: s.localEpoch.set(p, s.row.epoch + 1), row: { ...s.row, epoch: s.row.epoch + 1 } },
  }
  action selfPromoteStep = {
    nondet p = Pods.oneOf()
    any { step, selfPromote(p) }
  }
}
