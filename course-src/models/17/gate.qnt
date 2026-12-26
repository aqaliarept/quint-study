// Exercises 17.1 and 17.2: the database as gatekeeper.
// 17.1 is in logic.qnt, 17.2 in this file.
// Run: ./check 17.1   then   ./check 17.2
module gate {
  pure val Pods = Set(1, 2)

  // The types and the function answer are in logic.qnt (exercise 17.1).
  import logic.* from "./logic"
  export logic.*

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

  // 17.2 (a): pod p registers its epoch in the database, so that the database
  // refuses older leaders. The row never goes back to an older epoch.
  // A request of an older leader may still be running at this moment.
  action activate(p) = all {
//S
    s.localEpoch.get(p) > s.row.epoch,
    s' = { ...s, row: { ...s.row, epoch: s.localEpoch.get(p) } },
//T
    false, s' = { ...s }, // TODO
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

  // 17.2 (b): a leader that was already replaced holds the latest token,
  // and its request is still running.
//S
  observation grantInGap = and {
    s.row.phase == Busy,
    Pods.exists(p => p == s.grantedTo and s.localEpoch.get(p) < s.leaseEpoch),
  }
//T
  observation grantInGap = false // TODO
//E

  // 17.2 (c): the database never holds an epoch that the election did not issue.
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
