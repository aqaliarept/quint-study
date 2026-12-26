// Exercise 23.3 (optional): the network as one set of messages.
// Receiving a message does not remove it from msgs, so the provider can
// receive the same create request more than once.
// Run: ./check 23.3
module msgs {
  type Phase = Idle | Busy | Created
  type Msg = CreateRequest(str) | CreateOk(str)

  // One field for each part of the system.
  type State = {
    database: { phase: Phase },     // the resource record
    network: { msgs: Set[Msg] },    // every message sent so far
    provider: {
      keys: Set[str],               // the keys it has handled
      created: int,                 // resources that exist
      deliveries: int,              // create requests it has received (only for the bound)
    },
  }
  var s: State

  pure val key = "create-cluster-123"

  action init = s' = {
    database: { phase: Idle },
    network: { msgs: Set() },
    provider: { keys: Set(), created: 0, deliveries: 0 },
  }

  action serviceSends = all {
    s.database.phase == Idle,
    s' = { ...s,
      database: { phase: Busy },
      network: { msgs: s.network.msgs.union(Set(CreateRequest(key))) },
    },
  }

  // The provider receives a create request with key k and replies.
  // 23.3: create a resource only if k is a key the provider has not handled
  // yet, and record k.
  action providerCreates(k) = all {
    s.provider.deliveries < 3,
//S
    s' = { ...s,
      provider: {
        deliveries: s.provider.deliveries + 1,
        keys: s.provider.keys.union(Set(k)),
        created: if (s.provider.keys.contains(k)) s.provider.created else s.provider.created + 1,
      },
      network: { msgs: s.network.msgs.union(Set(CreateOk(k))) },
    },
//T
    s' = { ...s,
      provider: { ...s.provider,
        deliveries: s.provider.deliveries + 1,
        created: s.provider.created + 1,     // TODO: the provider ignores the key
      },
      network: { msgs: s.network.msgs.union(Set(CreateOk(k))) },
    },
//E
  }

  action serviceReadsSuccess(k) = all {
    s.database.phase == Busy, k == key,
    s' = { ...s, database: { phase: Created } },
  }

  // Any message that was ever sent can be received, as often as the bound allows.
  action step = any {
    serviceSends,
    all { s.network.msgs != Set(), {
      nondet m = s.network.msgs.oneOf()
      match m {
        | CreateRequest(k) => providerCreates(k)
        | CreateOk(k) => serviceReadsSuccess(k)
      }
    } },
  }

  invariant noDuplicateResource = s.provider.created <= 1
  observation deliveredTwice = s.provider.deliveries > 1 and s.provider.created == 1
}
