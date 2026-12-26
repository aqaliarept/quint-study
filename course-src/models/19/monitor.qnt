// Exercise 19.3: a monitor that compares each state with the state before it.
// It imports the protocol under the name P and adds one variable.
// Run: ./check 19.3
module monitor {
  import protocol as P from "./protocol"

  var prev: P::State    // the protocol state before the last step

  action init = all { P::init, prev' = P::initial }

  // 19.3: remember the current protocol state in prev, and let the protocol take a step.
  action step = all {
//S
    prev' = P::s,
    P::step,
//T
    prev' = prev, // TODO
    P::step,
//E
  }
  action unsafeStep = all { prev' = P::s, P::unsafeStep }

  val now = P::s

  // The epoch never goes back.
  invariant epochNeverDecreases = now.epoch >= prev.epoch

  // 19.3: the resource record goes from Unknown to Idle only after a confirmed failure
  // of the active token: prev.failed contained prev.active.
//S
  invariant leavesUnknownOnlyOnFailure =
    (prev.phase == P::Unknown and now.phase == P::Idle) implies prev.failed.contains(prev.active)
//T
  invariant leavesUnknownOnlyOnFailure = true // TODO
//E
}
