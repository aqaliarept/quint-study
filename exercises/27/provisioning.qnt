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

  // the coordination service (Kubernetes)
  var coordination: {
    leaseOwner: int,
    leaseEpoch: int,
  }
  var instances: int -> { localEpoch: int }                    // one entry per service instance
  // The database (PostgreSQL). The fields lastGrantEpoch and highestGrantEpoch are history
  // for the invariant noStaleGrant only, as in lesson 17: the epoch of the service instance
  // that got the latest token, and the highest such epoch so far.
  var database: {
    dbEpoch: int,
    records: str -> ResourceRecord,
    lastGrantEpoch: int,
    highestGrantEpoch: int,
  }
  var service: { ready: Set[Token] }   // tokens not sent yet; any service instance can send them
  var network: {
    inFlight: Set[Token],
    ok: Set[Token],
    failed: Set[Token],
  }
  var provider: { created: str -> int }

  // TODO: init, the actions, step, operatorResets(r),
  //       resetStep, three invariants and two observations.
  // Start with init and instanceRequestsLease, typecheck, then grow one action at a time.
  action init = all {
    coordination' = coordination,
    instances' = instances,
    database' = database,
    service' = service,
    network' = network,
    provider' = provider,
  }
  action step = all {
    coordination' = coordination,
    instances' = instances,
    database' = database,
    service' = service,
    network' = network,
    provider' = provider,
  }
}

// The configuration of the requirements: two service instances, two resources, two epochs, two attempts.
module p2r2 {
  import provisioning(ServiceInstances = Set(1, 2), Resources = Set("vm", "disk"), MaxEpoch = 2, MaxAttempt = 2).*
}

// R10: the same protocol with one resource, "vm".
module p2r1 {
  // TODO
}
