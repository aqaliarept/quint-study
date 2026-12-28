// Exercise 19.3: a monitor that compares each state with the state before it.
// It imports the protocol under the name P and adds two variables.
// Run: ./check 19.3
module monitor {
  import protocol as P from "./protocol"

  // The parts of the protocol state before the last step that the rules below read.
  var prevDatabase: {
    phase: P::Phase,
    counter: int,
    epoch: int,
    grantEpoch: int,
  }
  var prevNetwork: {
    inFlight: Set[int],
    ok: Set[int],
    failed: Set[int],
  }

  // Before the first step, prevDatabase and prevNetwork hold the initial values of the protocol.
  action init = all {
    P::init,
    prevDatabase' = {
      phase: P::Idle,
      counter: 0,
      epoch: 0,
      grantEpoch: 0,
    },
    prevNetwork' = {
      inFlight: Set(),
      ok: Set(),
      failed: Set(),
    },
  }

  // 19.3: remember the current database and network in prevDatabase and prevNetwork,
  // and let the protocol take a step.
  action step = all {
//S
    prevDatabase' = P::database,
    prevNetwork' = P::network,
    P::step,
//T
//~    prevDatabase' = prevDatabase, // TODO
//~    prevNetwork' = prevNetwork,
//~    P::step,
//E
  }
  action resetStep = all {
    prevDatabase' = P::database,
    prevNetwork' = P::network,
    P::resetStep,
  }

  // The epoch never goes back.
  invariant epochNeverDecreases = P::database.epoch >= prevDatabase.epoch

  // 19.3: the resource record goes from Unknown to Idle only after a confirmed failure
  // of its current token: prevNetwork.failed contained prevDatabase.counter.
//S
  invariant leavesUnknownOnlyOnFailure =
    (prevDatabase.phase == P::Unknown and P::database.phase == P::Idle)
      implies prevNetwork.failed.contains(prevDatabase.counter)
//T
//~  invariant leavesUnknownOnlyOnFailure = true // TODO
//E
}
