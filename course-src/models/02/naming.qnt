// Exercise 2.2: the service names the resource and looks the name up at the provider.
// Do not change the actions. Write the invariant noDuplicateResource. Run: ./check 2.2
module naming {
  var created: int  // how many resources named after the task exist at the provider
  var listed: int   // how many of them the provider's lookup by name returns

  action init = all {
    created' = 0,
    listed' = 0,
  }

  // The service looks the name up. The lookup returns nothing, so the service
  // creates a resource with that name. The service keeps no memory.
  action serviceCreatesIfAbsent = all {
    listed == 0,
    created' = created + 1,
    listed' = listed,
  }

  // The provider's lookup catches up with what exists.
  action lookupCatchesUp = all {
    listed < created,
    created' = created,
    listed' = created,
  }

  action step = any { serviceCreatesIfAbsent, lookupCatchesUp }

  // The resource is never created twice.
//S
  invariant noDuplicateResource = created <= 1
//T
  invariant noDuplicateResource = true   // TODO
//E
}
