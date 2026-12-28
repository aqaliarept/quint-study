// Capstone, exercise 27.2: a monitor for the rules about steps (R11 and R12).
// It checks the configuration p2r2. Run: ./check 27.2
module monitor {
  import provisioning(ServiceInstances = Set(1, 2), Resources = Set("vm", "disk"), MaxEpoch = 2, MaxAttempt = 2) as P from "./provisioning"

  // The parts of the protocol state before the last step that the rules below read.
  var prevDatabase: {
    dbEpoch: int,
    records: str -> P::ResourceRecord,
    lastGrantEpoch: int,
    highestGrantEpoch: int,
  }
  var prevNetwork: {
    inFlight: Set[P::Token],
    ok: Set[P::Token],
    failed: Set[P::Token],
  }

  // TODO: init, step and resetStep, each of which also sets prevDatabase and prevNetwork;
  //       the invariants createdIsFinal and leavesUnknownOnlyOnFailure.
  //       In init the variables of the protocol have no value yet, so P::database
  //       cannot be read there: quint stops with QNT502 "Variable database not set".
  action init = all {
    P::init,
    prevDatabase' = P::database,
    prevNetwork' = P::network,
  }
  action step = all {
    prevDatabase' = prevDatabase,
    prevNetwork' = prevNetwork,
    P::step,
  }
}
