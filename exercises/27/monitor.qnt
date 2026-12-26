// Capstone, exercise 27.2: a monitor for the rules about steps (R11 and R12).
// It checks the configuration p2r2. Run: ./check 27.2
module monitor {
  import provisioning(ServiceInstances = Set(1, 2), Resources = Set("vm", "disk"), MaxEpoch = 2, MaxAttempt = 2) as P from "./provisioning"

  var prev: P::State    // the protocol state before the last step

  // TODO: init, step and unsafeStep, each of which also sets prev;
  //       the value now; the invariants createdIsFinal and leavesUnknownOnlyOnFailure.
  action init = all { P::init, prev' = P::s }
  action step = all { prev' = prev, P::step }
}
