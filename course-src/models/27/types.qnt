// Capstone: the types that every module of the model shares.
module types {
  type Phase = Idle | Busy | Unknown | Created
  type ResourceRecord = { phase: Phase, attempt: int }        // one resource record in the database per resource
  type Token = { resource: str, attempt: int }     // permission for one request
}
