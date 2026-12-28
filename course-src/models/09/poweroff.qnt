// Exercise 9.3: the power-off. A service instance becomes the new leader only after the
// hypervisor confirms that the machine of the old leader is powered off.
// Complete the guard of serviceBecomesLeaderAfterPowerOff. Run: ./check 9.3
module poweroff {
  pure val ServiceInstances = Set(1, 2)

  // Each service instance has its own entry in instances.
  // the lease: owner (0 = nobody), last owner (0 = nobody yet)
  var coordination: {
    leaseOwner: int,
    lastOwner: int,
  }
  var kubernetes: { objects: Set[int] }                   // pod objects in the Kubernetes API
  var hypervisor: { confirmedOff: Set[int] }              // machines whose power-off the hypervisor confirmed
  // reality: does the container run, does it act as leader
  var instances: int -> {
    running: bool,
    acting: bool,
  }

  action init = all {
    coordination' = {
      leaseOwner: 0,
      lastOwner: 0,
    },
    kubernetes' = { objects: ServiceInstances },
    hypervisor' = { confirmedOff: Set() },
    instances' = ServiceInstances.mapBy(_ => {
      running: true,
      acting: false,
    }),
  }

  // Service instance p becomes the leader and starts to act.
  action becomeLeader(p) = all {
    instances.get(p).running,
    coordination' = {
      leaseOwner: p,
      lastOwner: p,
    },
    kubernetes' = kubernetes,
    hypervisor' = hypervisor,
    instances' = instances.set(p, {
      running: true,
      acting: true,
    }),
  }

  // A service instance acquires the lease for the first time.
  action instanceAcquiresLeaseFirst(p) = all {
    coordination.lastOwner == 0,
    becomeLeader(p),
  }

  action leaseExpires = all {
    coordination.leaseOwner != 0,
    coordination' = {
      ...coordination,
      leaseOwner: 0,
    },
    kubernetes' = kubernetes,
    hypervisor' = hypervisor,
    instances' = instances,
  }

  // The pod events of exercise 9.2.
  action kubeletStopsPod(p) = all {
    kubernetes.objects.contains(p),
    coordination' = coordination,
    kubernetes' = { objects: kubernetes.objects.exclude(Set(p)) },
    hypervisor' = hypervisor,
    instances' = instances.set(p, {
      running: false,
      acting: false,
    }),
  }

  action containerRestarts(p) = all {
    instances.get(p).running,
    coordination' = coordination,
    kubernetes' = kubernetes,
    hypervisor' = hypervisor,
    instances' = instances.set(p, {
      running: true,
      acting: false,
    }),
  }

  action operatorForceDeletes(p) = all {
    kubernetes.objects.contains(p),
    coordination' = coordination,
    kubernetes' = { objects: kubernetes.objects.exclude(Set(p)) },
    hypervisor' = hypervisor,
    instances' = instances,
  }

  // The hypervisor powers off the machine of the last leader p, which stops p,
  // and then confirms the power-off.
  action hypervisorPowersOff(p) = all {
    p == coordination.lastOwner,
    not(hypervisor.confirmedOff.contains(p)),
    coordination' = coordination,
    kubernetes' = kubernetes,
    hypervisor' = { confirmedOff: hypervisor.confirmedOff.union(Set(p)) },
    instances' = instances.set(p, {
      running: false,
      acting: false,
    }),
  }

  // The power-off: the hypervisor confirmed that the machine of the last owner is off.
  action serviceBecomesLeaderAfterPowerOff(p) = all {
    coordination.leaseOwner == 0,
    coordination.lastOwner != 0,
    p != coordination.lastOwner,
//S
    hypervisor.confirmedOff.contains(coordination.lastOwner),
//T
//~    false, // TODO
//E
    becomeLeader(p),
  }

  action stutter = all {
    coordination' = coordination,
    kubernetes' = kubernetes,
    hypervisor' = hypervisor,
    instances' = instances,
  }

  action step = {
    nondet p = ServiceInstances.oneOf()
    any {
      instanceAcquiresLeaseFirst(p),
      leaseExpires,
      kubeletStopsPod(p),
      containerRestarts(p),
      operatorForceDeletes(p),
      hypervisorPowersOff(p),
      serviceBecomesLeaderAfterPowerOff(p),
      stutter,
    }
  }

  // A different hypervisor: it confirms the power-off when it accepts the request,
  // and the machine stops later.
  action hypervisorConfirmsEarly(p) = all {
    p == coordination.lastOwner,
    not(hypervisor.confirmedOff.contains(p)),
    coordination' = coordination,
    kubernetes' = kubernetes,
    hypervisor' = { confirmedOff: hypervisor.confirmedOff.union(Set(p)) },
    instances' = instances,
  }

  action machineStops(p) = all {
    hypervisor.confirmedOff.contains(p),
    instances.get(p).running,
    coordination' = coordination,
    kubernetes' = kubernetes,
    hypervisor' = hypervisor,
    instances' = instances.set(p, {
      running: false,
      acting: false,
    }),
  }

  action earlyConfirmStep = {
    nondet p = ServiceInstances.oneOf()
    any {
      instanceAcquiresLeaseFirst(p),
      leaseExpires,
      kubeletStopsPod(p),
      containerRestarts(p),
      operatorForceDeletes(p),
      hypervisorConfirmsEarly(p),
      machineStops(p),
      serviceBecomesLeaderAfterPowerOff(p),
      stutter,
    }
  }

  // A new leader acts after the machine of an earlier leader was powered off.
  observation leaderAfterPowerOff = ServiceInstances.exists(p => and {
    hypervisor.confirmedOff.contains(p),
    coordination.leaseOwner != 0,
    coordination.leaseOwner != p,
  })

  // At most one service instance acts as leader.
  invariant oneActingLeader = ServiceInstances.forall(p => ServiceInstances.forall(q =>
    (p != q and instances.get(p).acting) implies not(instances.get(q).acting)))
}
