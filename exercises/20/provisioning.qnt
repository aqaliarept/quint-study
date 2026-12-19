// Capstone: provisioning of several resources, with fencing. Run: ./check 20.1
// Requirements: lessons/0020-capstone.html
// Types and action names are fixed so that the checker can drive your model.
module provisioning {
  pure val Pods = Set(1, 2)
  pure val Resources = Set("vm", "disk")
  pure val MaxEpoch = 2
  pure val MaxAttempt = 2

  type Phase = Idle | Busy | Unknown | Created
  type Row = { phase: Phase, attempt: int }        // one DB row per resource
  type Token = { resource: str, attempt: int }     // permission for one request

  pure val Tokens = tuples(Resources, 1.to(MaxAttempt))
    .map(((r, a)) => { resource: r, attempt: a })

  type State = {
    // Kubernetes
    leaseOwner: int, leaseEpoch: int,
    // pods
    localEpoch: int -> int,
    // PostgreSQL
    dbEpoch: int, rows: str -> Row,
    // network
    ready: Set[Token], inFlight: Set[Token], ok: Set[Token], failed: Set[Token],
    // the provider
    created: str -> int,
  }
  var s: State

  // TODO: init, the actions, step, unsafeReset(r), unsafeStep,
  //       two invariants and two observations.
  // Start with init and elect, typecheck, then grow one action at a time.
  action init = s' = s
  action step = s' = s
}
