// Capstone: the types that every module of the model shares.
module types {
  type Phase = Idle | Busy | Unknown | Created
  type Row = { phase: Phase, attempt: int }        // one DB row per resource
  type Token = { resource: str, attempt: int }     // permission for one request
}
