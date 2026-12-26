// Exercise 23.3 (optional): the network as one set of messages.
// Receiving a message does not remove it from msgs, so the provider can
// receive the same create request more than once.
// Run: ./check 23.3
module msgs {
  type Phase = Idle | Busy | Created
  type Msg = CreateRequest(str) | CreateOk(str)

  var database: { phase: Phase }     // the resource record
  var network: { msgs: Set[Msg] }    // every message sent so far
  var provider: {
    keys: Set[str],                  // the keys it has handled
    created: int,                    // resources that exist
    deliveries: int,                 // create requests it has received (only for the bound)
  }

  pure val key = "create-cluster-123"

  action init = all {
    database' = { phase: Idle },
    network' = { msgs: Set() },
    provider' = {
      keys: Set(),
      created: 0,
      deliveries: 0,
    },
  }

  action serviceSends = all {
    database.phase == Idle,
    database' = { phase: Busy },
    network' = { msgs: network.msgs.union(Set(CreateRequest(key))) },
    provider' = provider,
  }

  // The provider receives a create request with key k and replies.
  // 23.3: create a resource only if k is a key the provider has not handled
  // yet, and record k.
  action providerCreates(k) = all {
    provider.deliveries < 3,
    database' = database,
//S
    provider' = {
      deliveries: provider.deliveries + 1,
      keys: provider.keys.union(Set(k)),
      created: if (provider.keys.contains(k)) provider.created else provider.created + 1,
    },
//T
    provider' = {
      ...provider,
      deliveries: provider.deliveries + 1,
      created: provider.created + 1,     // TODO: the provider ignores the key
    },
//E
    network' = { msgs: network.msgs.union(Set(CreateOk(k))) },
  }

  action serviceReadsSuccess(k) = all {
    database.phase == Busy, k == key,
    database' = { phase: Created },
    network' = network,
    provider' = provider,
  }

  // Any message that was ever sent can be received, as often as the bound allows.
  action step = any {
    serviceSends,
    all { network.msgs != Set(), {
      nondet m = network.msgs.oneOf()
      match m {
        | CreateRequest(k) => providerCreates(k)
        | CreateOk(k) => serviceReadsSuccess(k)
      }
    } },
  }

  invariant noDuplicateResource = provider.created <= 1
  observation deliveredTwice = provider.deliveries > 1 and provider.created == 1
}
