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

//S
  // Before the first step, prevDatabase and prevNetwork hold the initial values of the protocol.
  action init = all {
    P::init,
    prevDatabase' = {
      dbEpoch: 0,
      records: P::Resources.mapBy(_ => { phase: P::Idle, attempt: 0 }),
      lastGrantEpoch: 0,
      highestGrantEpoch: 0,
    },
    prevNetwork' = {
      inFlight: Set(),
      ok: Set(),
      failed: Set(),
    },
  }
  action step = all {
    prevDatabase' = P::database,
    prevNetwork' = P::network,
    P::step,
  }
  action resetStep = all {
    prevDatabase' = P::database,
    prevNetwork' = P::network,
    P::resetStep,
  }

  // R11: a created resource stays created.
  invariant createdIsFinal = P::Resources.forall(r =>
    prevDatabase.records.get(r).phase == P::Created implies P::database.records.get(r).phase == P::Created)

  // R12: a resource record goes from Unknown to Idle only after a confirmed failure of its attempt.
  invariant leavesUnknownOnlyOnFailure = P::Resources.forall(r =>
    (prevDatabase.records.get(r).phase == P::Unknown and P::database.records.get(r).phase == P::Idle) implies
      prevNetwork.failed.contains({ resource: r, attempt: prevDatabase.records.get(r).attempt }))
//T
//~  // TODO: init, step and resetStep, each of which also sets prevDatabase and prevNetwork;
//~  //       the invariants createdIsFinal and leavesUnknownOnlyOnFailure.
//~  //       In init the variables of the protocol have no value yet, so P::database
//~  //       cannot be read there: quint stops with QNT502 "Variable database not set".
//~  action init = all {
//~    P::init,
//~    prevDatabase' = P::database,
//~    prevNetwork' = P::network,
//~  }
//~  action step = all {
//~    prevDatabase' = prevDatabase,
//~    prevNetwork' = prevNetwork,
//~    P::step,
//~  }
//E
}
