// Exercise 9.2: the pod lookup. A service instance becomes the new leader only after the
// Kubernetes API returns 404 for the pod object of the old leader.
// Complete the guard of serviceBecomesLeaderAfterCheck. Run: ./check 9.2
module podcheck {
  pure val ServiceInstances = Set(1, 2)

  // Each service instance has its own entry in instances.
  // the lease: owner (0 = nobody), last owner (0 = nobody yet)
  var coordination: {
    leaseOwner: int,
    lastOwner: int,
  }
  var kubernetes: { objects: Set[int] }                   // pod objects in the Kubernetes API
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
    instances' = instances,
  }

  // Three things that happen to pods in a cluster.

  // A graceful delete: the kubelet stops the container, and then the pod object is removed.
  action kubeletStopsPod(p) = all {
    kubernetes.objects.contains(p),
    coordination' = coordination,
    kubernetes' = { objects: kubernetes.objects.exclude(Set(p)) },
    instances' = instances.set(p, {
      running: false,
      acting: false,
    }),
  }

  // The container restarts in the same pod. The new copy of the service has empty memory,
  // so it does not act as leader. The pod object stays.
  action containerRestarts(p) = all {
    instances.get(p).running,
    coordination' = coordination,
    kubernetes' = kubernetes,
    instances' = instances.set(p, {
      running: true,
      acting: false,
    }),
  }

  // An operator or a controller force-deletes the pod: the pod object is removed
  // without waiting for the kubelet.
  action operatorForceDeletes(p) = all {
    kubernetes.objects.contains(p),
    coordination' = coordination,
    kubernetes' = { objects: kubernetes.objects.exclude(Set(p)) },
    instances' = instances,
  }

  // The pod lookup: the Kubernetes API returns 404 for the pod object of the last owner.
  action serviceBecomesLeaderAfterCheck(p) = all {
    coordination.leaseOwner == 0,
    coordination.lastOwner != 0,
    p != coordination.lastOwner,
//S
    not(kubernetes.objects.contains(coordination.lastOwner)),
//T
//~    false, // TODO
//E
    becomeLeader(p),
  }

  action stutter = all {
    coordination' = coordination,
    kubernetes' = kubernetes,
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
      serviceBecomesLeaderAfterCheck(p),
      stutter,
    }
  }

  // At most one service instance acts as leader.
  invariant oneActingLeader = ServiceInstances.forall(p => ServiceInstances.forall(q =>
    (p != q and instances.get(p).acting) implies not(instances.get(q).acting)))
}
