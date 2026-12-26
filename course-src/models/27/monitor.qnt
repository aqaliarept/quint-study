// Capstone, exercise 27.2: a monitor for the rules about steps (R11 and R12).
// It checks the configuration p2r2. Run: ./check 27.2
module monitor {
  import provisioning(ServiceInstances = Set(1, 2), Resources = Set("vm", "disk"), MaxEpoch = 2, MaxAttempt = 2) as P from "./provisioning"

  var prev: P::State    // the protocol state before the last step

//S
  action init = all { P::init, prev' = P::initial }
  action step = all { prev' = P::s, P::step }
  action unsafeStep = all { prev' = P::s, P::unsafeStep }

  val now = P::s

  // R11: a created resource stays created.
  invariant createdIsFinal = P::Resources.forall(r =>
    prev.database.records.get(r).phase == P::Created implies now.database.records.get(r).phase == P::Created)

  // R12: a resource record goes from Unknown to Idle only after a confirmed failure of its attempt.
  invariant leavesUnknownOnlyOnFailure = P::Resources.forall(r =>
    (prev.database.records.get(r).phase == P::Unknown and now.database.records.get(r).phase == P::Idle) implies
      prev.network.failed.contains({ resource: r, attempt: prev.database.records.get(r).attempt }))
//T
  // TODO: init, step and unsafeStep, each of which also sets prev;
  //       the value now; the invariants createdIsFinal and leavesUnknownOnlyOnFailure.
  action init = all { P::init, prev' = P::s }
  action step = all { prev' = prev, P::step }
//E
}
