// Exercise 23.3 (optional): the network as one set of messages.
// Receiving a message does not remove it from msgs, so the provider can
// receive the same create request more than once.
// Run: ./check 23.3
module msgs {
  type Phase = Idle | Busy | Created
  type Msg = CreateRequest(str) | CreateOk(str)
  type State = {
    phase: Phase,       // the resource record
    msgs: Set[Msg],     // the network: every message sent so far
    keys: Set[str],     // the provider: the keys it has handled
    created: int,       // the provider: resources that exist
    deliveries: int,    // create requests the provider has received (only for the bound)
  }
  var s: State

  pure val key = "create-cluster-123"

  action init = s' = { phase: Idle, msgs: Set(), keys: Set(), created: 0, deliveries: 0 }

  action send = all {
    s.phase == Idle,
    s' = { ...s, phase: Busy, msgs: s.msgs.union(Set(CreateRequest(key))) },
  }

  // The provider receives a create request with key k and replies.
  // 23.3: create a resource only if k is a key the provider has not handled
  // yet, and record k.
  action apiCreate(k) = all {
    s.deliveries < 3,
//S
    s' = { ...s, deliveries: s.deliveries + 1,
           keys: s.keys.union(Set(k)),
           created: if (s.keys.contains(k)) s.created else s.created + 1,
           msgs: s.msgs.union(Set(CreateOk(k))) },
//T
    s' = { ...s, deliveries: s.deliveries + 1,
           created: s.created + 1,     // TODO: the provider ignores the key
           msgs: s.msgs.union(Set(CreateOk(k))) },
//E
  }

  action confirm(k) = all {
    s.phase == Busy, k == key,
    s' = { ...s, phase: Created },
  }

  // Any message that was ever sent can be received, as often as the bound allows.
  action step = any {
    send,
    all { s.msgs != Set(), {
      nondet m = s.msgs.oneOf()
      match m {
        | CreateRequest(k) => apiCreate(k)
        | CreateOk(k) => confirm(k)
      }
    } },
  }

  invariant noDuplicateResource = s.created <= 1
  observation deliveredTwice = s.deliveries > 1 and s.created == 1
}
