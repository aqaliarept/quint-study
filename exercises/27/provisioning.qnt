// Capstone: provisioning of several resources, with fencing. Run: ./check 27.1
// Requirements: lessons/0027-capstone.html
// Types and action names are fixed so that the checker can drive your model.
// The types are in types.qnt. The sizes are constants: the module p2r2 at the
// end of this file chooses them. Run a configuration with --main, for example:
//   quint run exercises/27/provisioning.qnt --main=p2r2 --max-steps=40
module provisioning {
  import types.* from "./types"
  export types.*

  const ServiceInstances: Set[int]
  const Resources: Set[str]
  const MaxEpoch: int
  const MaxAttempt: int

  pure val Tokens = tuples(Resources, 1.to(MaxAttempt))
    .map(((r, a)) => { resource: r, attempt: a })

  type State = {
    // the coordination service (Kubernetes)
    leaseOwner: int, leaseEpoch: int,
    // service instances
    localEpoch: int -> int,
    // the database (PostgreSQL)
    dbEpoch: int, records: str -> ResourceRecord,
    // network
    ready: Set[Token], inFlight: Set[Token], ok: Set[Token], failed: Set[Token],
    // the provider
    created: str -> int,
  }
  var s: State

  // TODO: initial, init, the actions, step, unsafeReset(r), unsafeStep,
  //       two invariants and two observations.
  // Start with initial, init and elect, typecheck, then grow one action at a time.
  action init = s' = s
  action step = s' = s
}

// The configuration of the requirements: two service instances, two resources, two epochs, two attempts.
module p2r2 {
  import provisioning(ServiceInstances = Set(1, 2), Resources = Set("vm", "disk"), MaxEpoch = 2, MaxAttempt = 2).*
}

// R10: the same protocol with one resource, "vm".
module p2r1 {
  // TODO
}
