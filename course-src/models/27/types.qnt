// Capstone: the types that every module of the model shares.
module types {
  type Phase = Idle | Busy | Unknown | Created
  // one resource record in the database per resource
  type ResourceRecord = {
    phase: Phase,
    attempt: int,
  }
  // permission for one request
  type Token = {
    resource: str,
    attempt: int,
  }
}
