// Exercise 9.2: "before taking over, ask Kubernetes whether the old service instance exists".
// 1. Complete the guard of takeoverAfterCheck: the last owner's pod object is
//    gone from the Kubernetes API (a 404). Run `quint run exercises/09/podcheck.qnt`.
// 2. Complete takeoverAfterPowerOff: the hypervisor CONFIRMED that the last
//    owner's machine is off. Run: ./check 9.2
module podcheck {
  pure val ServiceInstances = Set(1, 2)

  type State = {
    owner: int,              // lease owner, 0 = nobody
    last: int,               // who owned it last, 0 = nobody yet
    objects: Set[int],       // pod objects in the Kubernetes API
    confirmedOff: Set[int],  // machines whose power-off was confirmed
    acting: Set[int],        // reality: service instances that act as leader
  }
  var s: State

  action init = s' = { owner: 0, last: 0, objects: ServiceInstances, confirmedOff: Set(), acting: Set() }

  def becomeLeader(p) = { ...s, owner: p, last: p, acting: s.acting.union(Set(p)) }

  action firstLeader(p) = all { s.last == 0, not(s.confirmedOff.contains(p)), s' = becomeLeader(p) }

  action expire = all { s.owner != 0, s' = { ...s, owner: 0 } }

  // The machine of service instance p is cut off. Its pod object is removed without waiting for the
  // kubelet, so the service instance may well keep running.
  action forceDelete(p) = all {
    s.objects.contains(p), s' = { ...s, objects: s.objects.exclude(Set(p)) },
  }

  // The machine loses power, and the hypervisor confirms it.
  action powerOff(p) = all {
    not(s.confirmedOff.contains(p)),
    s' = { ...s, confirmedOff: s.confirmedOff.union(Set(p)), acting: s.acting.exclude(Set(p)) },
  }

  action takeoverAfterCheck(p) = all {
    s.owner == 0, s.last != 0, p != s.last, not(s.confirmedOff.contains(p)),
//S
    not(s.objects.contains(s.last)),
//T
    false, // TODO
//E
    s' = becomeLeader(p),
  }

  action takeoverAfterPowerOff(p) = all {
    s.owner == 0, s.last != 0, p != s.last, not(s.confirmedOff.contains(p)),
//S
    s.confirmedOff.contains(s.last),
//T
    false, // TODO
//E
    s' = becomeLeader(p),
  }

  action step = {
    nondet p = ServiceInstances.oneOf()
    any { firstLeader(p), expire, forceDelete(p), powerOff(p), takeoverAfterCheck(p), s' = s }
  }

  action powerOffStep = {
    nondet p = ServiceInstances.oneOf()
    any { firstLeader(p), expire, forceDelete(p), powerOff(p), takeoverAfterPowerOff(p), s' = s }
  }

  invariant oneActingLeader = s.acting.size() <= 1
}
