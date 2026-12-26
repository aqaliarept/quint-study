// Exercise 9.2: "before taking over, ask Kubernetes whether the old service instance exists".
// 1. Complete the guard of serviceTakesOverAfterCheck: the last owner's pod object is
//    gone from the Kubernetes API (a 404). Run `quint run exercises/09/podcheck.qnt`.
// 2. Complete serviceTakesOverAfterPowerOff: the hypervisor CONFIRMED that the last
//    owner's machine is off. Run: ./check 9.2
module podcheck {
  pure val ServiceInstances = Set(1, 2)

  // One field for each part of the system. Each service instance has its own entry in instances.
  type State = {
    coordination: { owner: int, last: int },  // the lease: owner (0 = nobody), last owner (0 = nobody yet)
    kubernetes: { objects: Set[int] },        // pod objects in the Kubernetes API
    hypervisor: { confirmedOff: Set[int] },   // machines whose power-off the hypervisor confirmed
    instances: int -> { acting: bool },       // reality: does the service instance act as leader
  }
  var s: State

  action init = s' = {
    coordination: { owner: 0, last: 0 },
    kubernetes: { objects: ServiceInstances },
    hypervisor: { confirmedOff: Set() },
    instances: ServiceInstances.mapBy(_ => { acting: false }),
  }

  def becomeLeader(p) = { ...s,
    coordination: { owner: p, last: p },
    instances: s.instances.set(p, { acting: true }),
  }

  // The coordination service elects the first leader.
  action coordinationElectsFirst(p) = all {
    s.coordination.last == 0, not(s.hypervisor.confirmedOff.contains(p)), s' = becomeLeader(p),
  }

  action leaseExpires = all {
    s.coordination.owner != 0, s' = { ...s, coordination: { ...s.coordination, owner: 0 } },
  }

  // The machine of service instance p is cut off. An operator or a controller removes its pod
  // object without waiting for the kubelet, so the service instance may well keep running.
  action operatorForceDeletes(p) = all {
    s.kubernetes.objects.contains(p),
    s' = { ...s, kubernetes: { objects: s.kubernetes.objects.exclude(Set(p)) } },
  }

  // The hypervisor powers off the machine of service instance p and confirms it.
  action hypervisorPowersOff(p) = all {
    not(s.hypervisor.confirmedOff.contains(p)),
    s' = { ...s,
      hypervisor: { confirmedOff: s.hypervisor.confirmedOff.union(Set(p)) },
      instances: s.instances.set(p, { acting: false }),
    },
  }

  action serviceTakesOverAfterCheck(p) = all {
    s.coordination.owner == 0, s.coordination.last != 0, p != s.coordination.last,
    not(s.hypervisor.confirmedOff.contains(p)),
//S
    not(s.kubernetes.objects.contains(s.coordination.last)),
//T
    false, // TODO
//E
    s' = becomeLeader(p),
  }

  action serviceTakesOverAfterPowerOff(p) = all {
    s.coordination.owner == 0, s.coordination.last != 0, p != s.coordination.last,
    not(s.hypervisor.confirmedOff.contains(p)),
//S
    s.hypervisor.confirmedOff.contains(s.coordination.last),
//T
    false, // TODO
//E
    s' = becomeLeader(p),
  }

  action step = {
    nondet p = ServiceInstances.oneOf()
    any {
      coordinationElectsFirst(p), leaseExpires, operatorForceDeletes(p), hypervisorPowersOff(p),
      serviceTakesOverAfterCheck(p), s' = s,
    }
  }

  action powerOffStep = {
    nondet p = ServiceInstances.oneOf()
    any {
      coordinationElectsFirst(p), leaseExpires, operatorForceDeletes(p), hypervisorPowersOff(p),
      serviceTakesOverAfterPowerOff(p), s' = s,
    }
  }

  // At most one service instance acts as leader.
  invariant oneActingLeader = ServiceInstances.forall(p => ServiceInstances.forall(q =>
    (p != q and s.instances.get(p).acting) implies not(s.instances.get(q).acting)))
}
