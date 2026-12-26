// Exercise 9.2: "before taking over, ask Kubernetes whether the old service instance exists".
// 1. Complete the guard of serviceTakesOverAfterCheck: the last owner's pod object is
//    gone from the Kubernetes API (a 404). Run `quint run exercises/09/podcheck.qnt`.
// 2. Complete serviceTakesOverAfterPowerOff: the hypervisor CONFIRMED that the last
//    owner's machine is off. Run: ./check 9.2
module podcheck {
  pure val ServiceInstances = Set(1, 2)

  // Each service instance has its own entry in instances.
  var coordination: { owner: int, last: int }  // the lease: owner (0 = nobody), last owner (0 = nobody yet)
  var kubernetes: { objects: Set[int] }        // pod objects in the Kubernetes API
  var hypervisor: { confirmedOff: Set[int] }   // machines whose power-off the hypervisor confirmed
  var instances: int -> { acting: bool }       // reality: does the service instance act as leader

  action init = all {
    coordination' = {
      owner: 0,
      last: 0,
    },
    kubernetes' = { objects: ServiceInstances },
    hypervisor' = { confirmedOff: Set() },
    instances' = ServiceInstances.mapBy(_ => { acting: false }),
  }

  // Service instance p becomes the leader and starts to act.
  action becomeLeader(p) = all {
    coordination' = {
      owner: p,
      last: p,
    },
    kubernetes' = kubernetes,
    hypervisor' = hypervisor,
    instances' = instances.set(p, { acting: true }),
  }

  // A service instance acquires the lease for the first time.
  action instanceAcquiresLeaseFirst(p) = all {
    coordination.last == 0, not(hypervisor.confirmedOff.contains(p)), becomeLeader(p),
  }

  action leaseExpires = all {
    coordination.owner != 0,
    coordination' = {
      ...coordination,
      owner: 0,
    },
    kubernetes' = kubernetes,
    hypervisor' = hypervisor,
    instances' = instances,
  }

  // The machine of service instance p is cut off. An operator or a controller removes its pod
  // object without waiting for the kubelet, so the service instance may well keep running.
  action operatorForceDeletes(p) = all {
    kubernetes.objects.contains(p),
    coordination' = coordination,
    kubernetes' = { objects: kubernetes.objects.exclude(Set(p)) },
    hypervisor' = hypervisor,
    instances' = instances,
  }

  // The hypervisor powers off the machine of service instance p and confirms it.
  action hypervisorPowersOff(p) = all {
    not(hypervisor.confirmedOff.contains(p)),
    coordination' = coordination,
    kubernetes' = kubernetes,
    hypervisor' = { confirmedOff: hypervisor.confirmedOff.union(Set(p)) },
    instances' = instances.set(p, { acting: false }),
  }

  action serviceTakesOverAfterCheck(p) = all {
    coordination.owner == 0, coordination.last != 0, p != coordination.last,
    not(hypervisor.confirmedOff.contains(p)),
//S
    not(kubernetes.objects.contains(coordination.last)),
//T
    false, // TODO
//E
    becomeLeader(p),
  }

  action serviceTakesOverAfterPowerOff(p) = all {
    coordination.owner == 0, coordination.last != 0, p != coordination.last,
    not(hypervisor.confirmedOff.contains(p)),
//S
    hypervisor.confirmedOff.contains(coordination.last),
//T
    false, // TODO
//E
    becomeLeader(p),
  }

  action step = {
    nondet p = ServiceInstances.oneOf()
    any {
      instanceAcquiresLeaseFirst(p), leaseExpires, operatorForceDeletes(p), hypervisorPowersOff(p),
      serviceTakesOverAfterCheck(p),
      all {
        coordination' = coordination,
        kubernetes' = kubernetes,
        hypervisor' = hypervisor,
        instances' = instances,
      },
    }
  }

  action powerOffStep = {
    nondet p = ServiceInstances.oneOf()
    any {
      instanceAcquiresLeaseFirst(p), leaseExpires, operatorForceDeletes(p), hypervisorPowersOff(p),
      serviceTakesOverAfterPowerOff(p),
      all {
        coordination' = coordination,
        kubernetes' = kubernetes,
        hypervisor' = hypervisor,
        instances' = instances,
      },
    }
  }

  // At most one service instance acts as leader.
  invariant oneActingLeader = ServiceInstances.forall(p => ServiceInstances.forall(q =>
    (p != q and instances.get(p).acting) implies not(instances.get(q).acting)))
}
