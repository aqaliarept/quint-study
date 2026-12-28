// Exercise checker.  ./check 2.1 | ./check 2 | ./check all   [--solutions]
// Spoiler warning: this file contains the hidden tests.
import fs from 'node:fs'
import os from 'node:os'
import path from 'node:path'
import { spawnSync } from 'node:child_process'
import { fileURLToPath } from 'node:url'

const root = path.join(path.dirname(fileURLToPath(import.meta.url)), '..')
const args = process.argv.slice(2)
const base = args.includes('--solutions') ? 'solutions' : 'exercises'
const want = args.find(a => !a.startsWith('--'))

// --- kinds of checks -------------------------------------------------------
const inv = (name, expr, o = {}) => ({ name, kind: 'run', expr, expect: 'ok', ...o })
const broken = (name, expr, o = {}) => ({ name, kind: 'run', expr, expect: 'violation', ...o })
const reach = (name, expr, o = {}) => ({ name, kind: 'reach', expr, ...o })
const tests = (name, code, o = {}) => ({ name, kind: 'test', code, ...o })
const ownTests = (name, o = {}) => ({ name, kind: 'own', ...o })
const CAP = 'import provisioning(ServiceInstances = Set(1, 2), Resources = Set("vm", "disk"), MaxEpoch = 2, MaxAttempt = 2).* from "./provisioning"'
const tlc = (name, flags, o = {}) => ({ name, kind: 'tlc', flags, expect: 'ok', ...o })

const gw = (name, from, to) => ownTests(name, { patch: { 'request.qnt': [from, to] }, expect: 'fail' })

const X = {
  '1.1': { file: '01/direct.qnt', checks: [
    tests('serviceCallsProvider creates one resource and remembers it', 'run aTest = init.then(serviceCallsProvider).expect(memory == Created and created == 1)'),
    tests('serviceCallsProvider is impossible once the service instance remembers a create', 'run aTest = init.then(serviceCallsProvider).then(serviceCallsProvider.fail())'),
    tlc('TLC finishes', []) ] },
  '1.2': { file: '01/repair.qnt', checks: [
    tests('behaves like the lock of the lesson', 'run aTest = init.then(acquire).then(release).then(acquire).expect(phase == Held and uses == 2)\n run bTest = init.then(release.fail())'),
    reach('step reaches Held', 'phase == Held') ] },
  '1.3': { file: '01/restart.qnt', checks: [
    tests('serviceRestarts erases the memory and keeps the resource', 'run aTest = init.then(serviceCallsProvider).then(serviceRestarts).expect(memory == Idle and created == 1)'),
    tests('serviceRestarts is possible before any call', 'run aTest = init.then(serviceRestarts).expect(memory == Idle and created == 0)'),
    reach('serviceRestarts is part of step', 'created == 2') ] },
  '2.1': { file: '02/direct.qnt', checks: [
    inv('your invariant means: at most one resource', 'noDuplicateResource iff created <= 1', { step: 'probe', code: "action probe = all { created < 4, memory' = memory, created' = created + 1 }" }),
    tlc('TLC finds the duplicate', ['--invariant=noDuplicateResource'], { expect: 'violation', afterPass: true }) ] },
  '2.2': { file: '02/naming.qnt', checks: [
    inv('the given invariant means: at most one resource', 'noDuplicateResource iff created <= 1', { step: 'probe', code: "action probe = all { created < 4, listed' = listed, created' = created + 1 }" }),
    tlc('TLC finds the duplicate', ['--invariant=noDuplicateResource'], { expect: 'violation', afterPass: true }) ] },
  '2.3': { file: '02/token.qnt', checks: [
    inv('the given invariant means: at most one resource', 'noDuplicateResource iff created <= 1', { step: 'probe', code: "action probe = all { created < 4, memory' = memory, tokenKnown' = tokenKnown, created' = created + 1 }" }),
    tlc('TLC: a provider that keeps the token creates one resource', ['--invariant=noDuplicateResource', '--step=tokenKeptStep']),
    tlc('TLC finds the duplicate', ['--invariant=noDuplicateResource'], { expect: 'violation', afterPass: true }) ] },
  '2.4': { file: '02/lifecycle.qnt', checks: [
    tests('serviceReserves moves Idle to Busy and creates nothing', 'run aTest = init.then(serviceReserves).expect(phase == Busy and created == 0)'),
    tests('providerCreates is impossible before serviceReserves', 'run aTest = init.then(providerCreates.fail())'),
    tests('providerCreates after serviceReserves makes exactly one resource', 'run aTest = init.then(serviceReserves).then(providerCreates).expect(phase == Created and created == 1)'),
    tests('serviceReserves is impossible once Created', 'run aTest = init.then(serviceReserves).then(providerCreates).then(serviceReserves.fail())'),
    inv('the given invariant means: at most one resource', 'noDuplicateResource iff created <= 1', { step: 'probe', code: "action probe = all { created < 4, phase' = phase, created' = created + 1 }" }),
    inv('no duplicates', 'noDuplicateResource') ] },
  '2.5': { file: '02/retry.qnt', checks: [
    inv('the given invariant means: at most one resource', 'noDuplicateResource iff created <= 1', { step: 'probe', code: 'action probe = all { created < 4, phase\' = phase, waiting\' = waiting, created\' = created + 1 }' }) ] },
  '2.6': { file: '02/retry.qnt', checks: [
    inv('no duplicates any more', 'created <= 1'),
    reach('success is still possible', 'phase == Created'),
    reach('the timeout still happens, and parks in Unknown', 'phase == Unknown'),
    reach('Unknown can hide a real resource', 'phase == Unknown and created == 1') ] },
  '2.7': { file: '02/mutants.qnt', checks: [
    inv('holds for the correct protocol', 'honest'),
    ...['A', 'B', 'C'].map(m => broken(`catches mutant ${m}`, 'honest', { step: `mutant${m}` })) ] },
  '3.1': { file: '03/provision.qnt', checks: [
    inv('provisioned means phase is Created', 'provisioned iff phase == Created', { step: 'any { step, all { phase\' = Created, attempts\' = attempts, created\' = created } }' }),
    reach('Created is reachable', 'phase == Created'),
    inv('still no duplicates', 'created <= 1') ] },
  '3.2': { file: '03/stories.qnt', checks: [
    ['orphan', 'phase == Unknown and created == 1'], ['gaveUpEmpty', 'phase == Unknown and created == 0'],
    ['createdWhileBusy', 'phase == Busy and created == 1'] ].flatMap(([n, e]) => [
      inv(`${n} says what the sentence says`, `${n} iff (${e})`), reach(`${n} is reachable`, n)]) },
  '4.1': { file: '04/requestTest.qnt', checks: [
    ownTests('all three tests exist and pass', { names: ['happyPathTest', 'lateEffectTest', 'noRetryTest'] }),
    gw('a test fails if timeoutFires returns to Idle', "phase' = Unknown", "phase' = Idle"),
    gw('a test fails if timeoutFires cancels the request', "phase' = Unknown,\n    inFlight' = inFlight", "phase' = Unknown,\n    inFlight' = false"),
    gw('a test fails if serviceReadsSuccess forgets the phase', "phase' = Created", "phase' = phase"),
    gw('a test fails if providerCreates makes nothing', "created' = created + 1", "created' = created") ] },
  '5.1': { file: '05/spots.qnt', checks: [
    tests('init frees spots 1 to 3', 'run aTest = init.expect(free == Set(1, 2, 3) and taken == Set())'),
    tests('parkIn2 moves spot 2, once', 'run aTest = init.then(parkIn2).expect(free == Set(1, 3) and taken == Set(2)).then(parkIn2.fail())'),
    inv('noSpotTwice means: no spot in both sets', 'noSpotTwice iff free.intersect(taken) == Set()', { step: 'probe', code: "action probe = { nondet a = 1.to(3).powerset().oneOf() nondet b = 1.to(3).powerset().oneOf() all { free' = a, taken' = b } }" }),
    inv('spot3Free means: spot 3 is free', 'spot3Free iff free.contains(3)', { step: 'probe', code: "action probe = { nondet a = 1.to(3).powerset().oneOf() nondet b = 1.to(3).powerset().oneOf() all { free' = a, taken' = b } }" }),
    inv('twoTaken means: exactly two spots taken', 'twoTaken iff taken.size() == 2', { step: 'probe', code: "action probe = { nondet a = 1.to(3).powerset().oneOf() nondet b = 1.to(3).powerset().oneOf() all { free' = a, taken' = b } }" }),
    reach('two spots can be taken', 'twoTaken'),
    tlc('both invariants hold', ['--invariant=noSpotTwice and spot3Free']) ] },
  '5.2': { file: '05/garage.qnt', checks: [
    tests('init writes every field', 'run aTest = init.expect(s == { open: true, free: Set(1, 2, 3), taken: Set(), parked: 0 })'),
    tests('parkIn1 moves spot 1, counts, and keeps open', 'run aTest = init.then(parkIn1).expect(s == { open: true, free: Set(2, 3), taken: Set(1), parked: 1 })\n run bTest = init.then(close).then(parkIn1.fail())'),
    reach('a car parks before the garage closes', 's.parked == 1 and not(s.open)') ] },
  '5.3': { file: '05/queue.qnt', checks: [
    tests('Tickets is 1 to 3', 'run aTest = init.expect(Tickets == Set(1, 2, 3) and s.queued == Set(1, 2, 3))'),
    tests('serve moves the ticket and counts', 'run aTest = init.then(serve(2)).expect(s.queued == Set(1, 3) and s.served == Set(2) and s.total == 1)\n run bTest = init.then(serve(2)).then(serve(2).fail())'),
    inv('everyTicketKept means: every ticket is queued or served', 'everyTicketKept iff s.queued.union(s.served) == Tickets', { step: 'probe', code: "action probe = { nondet a = Tickets.powerset().oneOf() nondet b = Tickets.powerset().oneOf() s' = { ...s, queued: a, served: b } }" }),
    reach('step serves all three tickets', 's.total == 3'),
    tlc('everyTicketKept holds', ['--invariant=everyTicketKept']) ] },
  '5.4': { file: '05/queue.qnt', checks: [
    tests('requeue moves the ticket back and does not count', 'run aTest = init.then(serve(1)).then(requeue(1)).expect(s.queued == Tickets and s.served == Set() and s.total == 1)\n run bTest = init.then(requeue(1).fail())'),
    reach('step serves a ticket a second time', 'servedAgain'),
    tlc('both invariants hold with requeue', ['--invariant=everyTicketKept and noTicketTwice']) ] },
  '6.1': { file: '06/soup.qnt', checks: [
    tests('serviceSends moves the token', 'run aTest = init.then(databaseIssuesToken).then(serviceSends(1)).expect(service.ready == Set() and network.inFlight == Set(1) and provider.created == 0)'),
    tests('a token is sent only once', 'run aTest = init.then(databaseIssuesToken).then(serviceSends(1)).then(serviceSends(1).fail())'),
    tests('providerCreates creates and replies', 'run aTest = init.then(databaseIssuesToken).then(serviceSends(1)).then(providerCreates(1)).expect(network.inFlight == Set() and network.ok == Set(1) and provider.created == 1)'),
    tests('no providerCreates without serviceSends', 'run aTest = init.then(databaseIssuesToken).then(providerCreates(1).fail())'),
    inv('singleUse holds', 'singleUse'),
    ...[['ready', 'inFlight', "service' = { ready: Set(1) }, network' = { ...network, inFlight: Set(1) }"],
        ['ready', 'ok', "service' = { ready: Set(1) }, network' = { ...network, ok: Set(1) }"],
        ['inFlight', 'ok', "service' = service, network' = { inFlight: Set(1), ok: Set(1) }"]].map(([a, b, put]) => broken(`singleUse notices a token in both ${a} and ${b}`, 'singleUse', {
      step: 'corrupt', code: `action corrupt = all { database' = database, ${put}, provider' = provider }` })) ] },
  '6.2': { file: '06/atomic.qnt', checks: [
    tests('serviceSends, providerCreates and serviceReadsSuccess are three steps', 'run aTest = init.then(serviceReserves).then(serviceSends(1)).expect(network.inFlight == Set(1) and provider.created == 0).then(providerCreates(1)).expect(provider.created == 1 and database.phase == Busy).then(serviceReadsSuccess(1)).expect(database.phase == Created)'),
    tests('timeoutFiresAndResets was left alone', 'run aTest = init.then(serviceReserves).then(serviceSends(1)).then(timeoutFiresAndResets).expect(network.inFlight == Set(1) and database.phase == Idle)'),
    broken('the duplicate is now visible', 'provider.created <= 1') ] },
  '7.1': { file: '07/faults.qnt', checks: [
    tests('serviceCrashesBeforeSend removes only the token', 'run aTest = init.then(serviceReserves).then(serviceCrashesBeforeSend(1)).expect(service.ready == Set() and network.inFlight == Set() and database.phase == Busy and provider.created == 0)'),
    tests('replyLost removes the reply, not the resource', 'run aTest = init.then(serviceReserves).then(serviceSends(1)).then(providerCreates(1)).then(replyLost(1)).expect(network.ok == Set() and provider.created == 1 and database.phase == Busy)'),
    tests('timeoutFires only changes the phase', 'run aTest = init.then(serviceReserves).then(serviceSends(1)).then(timeoutFires).expect(database.phase == Unknown and network.inFlight == Set(1) and database.counter == 1)'),
    reach('Unknown with a resource', 'database.phase == Unknown and provider.created == 1'),
    reach('Unknown without a resource and nothing under way', 'database.phase == Unknown and provider.created == 0 and service.ready.union(network.inFlight) == Set()'),
    inv('still safe', 'provider.created <= 1') ] },
  '7.2': { file: '07/faults.qnt', checks: [
    tests('a refusal creates nothing', 'run aTest = init.then(serviceReserves).then(serviceSends(1)).then(providerRefuses(1)).expect(network.failed == Set(1) and network.inFlight == Set() and provider.created == 0 and database.phase == Busy)'),
    tests('a confirmed refusal returns to Idle, even from Unknown, and stays in failed', 'run aTest = init.then(serviceReserves).then(serviceSends(1)).then(providerRefuses(1)).then(timeoutFires).then(serviceReadsRefusal(1)).expect(database.phase == Idle and network.failed == Set(1))'),
    tests('no return to Idle without a refusal', 'run aTest = init.then(serviceReserves).then(timeoutFires).then(serviceReadsRefusal(1).fail())'),
    tests('an old refusal releases nothing', 'run aTest = init.then(all { database\' = { phase: Created, counter: 1 }, service\' = service, network\' = { ...network, failed: Set(1) }, provider\' = { created: 1 } }).then(serviceReadsRefusal(1).fail())\n run bTest = init.then(serviceReserves).then(serviceSends(1)).then(providerRefuses(1)).then(serviceReadsRefusal(1)).then(serviceReserves).then(serviceReadsRefusal(1).fail())'),
    reach('second attempt can succeed', 'database.phase == Created and database.counter == 2'),
    inv('still safe with retries', 'provider.created <= 1') ] },
  '8.1': { file: '08/votes.qnt', checks: [
    tests('init gives every voter 0 and opens the vote', 'run aTest = init.expect(s.ballot == Map(1 -> 0, 2 -> 0, 3 -> 0) and s.open)'),
    tests('castVote records the option, once per voter', 'run aTest = init.then(castVote(1, 2)).expect(s.ballot.get(1) == 2 and hasVoted(1) and not(hasVoted(2)))\n run bTest = init.then(castVote(1, 2)).then(castVote(1, 1).fail())'),
    reach('every voter can vote', 'Voters.forall(v => s.ballot.get(v) != 0)'),
    tlc('ballots hold only known values', ['--invariant=validBallots']) ] },
  '8.2': { file: '08/votes.qnt', checks: [
    tests('close waits for every voter', 'run aTest = init.then(castVote(1, 1)).then(close.fail())\n run bTest = init.then(castVote(1, 1)).then(castVote(2, 1)).then(castVote(3, 2)).then(close).expect(not(s.open))'),
    inv('unanimous means: one option got every vote', 'unanimous iff (Voters.forall(v => s.ballot.get(v) == 1) or Voters.forall(v => s.ballot.get(v) == 2))', { step: 'probe', code: "action probe = { nondet m = Voters.setOfMaps(Set(0, 1, 2)).oneOf() s' = { ...s, ballot: m } }" }),
    reach('a unanimous vote is reachable', 'unanimous'),
    tlc('the vote closes only when everyone voted', ['--invariant=closedMeansAllVoted']) ] },
  '8.3': { file: '08/votes.qnt', checks: [
    tests('fresh is a new open vote with every ballot 0', 'run aTest = init.then(castVote(1, 2)).expect(fresh == { ballot: Map(1 -> 0, 2 -> 0, 3 -> 0), open: true })'),
    tests('reopen works only on a closed vote, and starts fresh', 'run aTest = init.then(reopen.fail())\n run bTest = init.then(castVote(1, 1)).then(castVote(2, 2)).then(castVote(3, 1)).then(close).then(reopen).expect(s.open and s.ballot == Map(1 -> 0, 2 -> 0, 3 -> 0))'),
    tlc('with reopen, the vote still closes only when everyone voted', ['--invariant=closedMeansAllVoted and validBallots']) ] },
  '9.1': { file: '09/lease.qnt', checks: [
    tests('a free lease goes to the service instance that requests it', 'run aTest = init.then(instanceRequestsLease(1)).expect(coordination.leaseOwner == 1 and instances == Map(1 -> { believesLeader: true }, 2 -> { believesLeader: false }))'),
    tests('the owner renews: nothing changes', 'run aTest = init.then(instanceRequestsLease(1)).then(instanceRequestsLease(1)).expect(coordination.leaseOwner == 1 and instances.get(1).believesLeader)'),
    tests('a request for a held lease is refused, and the requester is not leader', 'run aTest = init.then(instanceRequestsLease(1)).then(instanceRequestsLease(2)).expect(coordination.leaseOwner == 1 and not(instances.get(2).believesLeader))'),
    tests('a refused zombie learns that it lost', 'run aTest = init.then(instanceRequestsLease(1)).then(leaseExpires).then(instanceRequestsLease(2)).then(instanceRequestsLease(1)).expect(coordination.leaseOwner == 2 and not(instances.get(1).believesLeader))'),
    tests('the expired leader is not told', 'run aTest = init.then(instanceRequestsLease(1)).then(leaseExpires).expect(coordination.leaseOwner == 0 and instances.get(1).believesLeader)'),
    tests('zombieExists sees the zombie', 'run aTest = init.then(instanceRequestsLease(1)).expect(not(zombieExists)).then(leaseExpires).then(instanceRequestsLease(2)).expect(zombieExists).then(instanceRequestsLease(1)).expect(not(zombieExists))'),
    reach('two service instances can believe they lead at once', 'ServiceInstances.forall(p => instances.get(p).believesLeader)'),
    inv('ownerKnows holds', 'ownerKnows'),
    broken('ownerKnows notices an owner that does not know', 'ownerKnows', { step: 'corrupt', code: "action corrupt = all { coordination' = { leaseOwner: 1 }, instances' = Map(1 -> { believesLeader: false }, 2 -> { believesLeader: false }) }" }),
    tlc('ownerKnows holds in every reachable state', ['--invariant=ownerKnows']) ] },
  '9.2': { file: '09/podcheck.qnt', checks: [
    tests('the pod check waits while the object exists', 'run aTest = init.then(instanceAcquiresLeaseFirst(1)).then(leaseExpires).then(serviceBecomesLeaderAfterCheck(2).fail())'),
    tests('after a graceful delete, the pod check lets one new leader in', 'run aTest = init.then(instanceAcquiresLeaseFirst(1)).then(leaseExpires).then(kubeletStopsPod(1)).then(serviceBecomesLeaderAfterCheck(2)).expect(coordination.leaseOwner == 2 and oneActingLeader)'),
    tests('after a force delete, the pod check lets a second leader in', 'run aTest = init.then(instanceAcquiresLeaseFirst(1)).then(leaseExpires).then(operatorForceDeletes(1)).then(serviceBecomesLeaderAfterCheck(2)).expect(coordination.leaseOwner == 2 and not(oneActingLeader))'),
    tlc('with the pod check, TLC finds two acting leaders', ['--invariant=oneActingLeader'], { expect: 'violation' }) ] },
  '9.3': { file: '09/poweroff.qnt', checks: [
    tests('a 404 is not enough for the power-off version', 'run aTest = init.then(instanceAcquiresLeaseFirst(1)).then(leaseExpires).then(operatorForceDeletes(1)).then(serviceBecomesLeaderAfterPowerOff(2).fail())'),
    tests('a confirmed power-off lets a new leader in', 'run aTest = init.then(instanceAcquiresLeaseFirst(1)).then(leaseExpires).then(hypervisorPowersOff(1)).then(serviceBecomesLeaderAfterPowerOff(2)).expect(coordination.leaseOwner == 2 and leaderAfterPowerOff)'),
    reach('a new leader after power-off is reachable', 'leaderAfterPowerOff'),
    tlc('with confirmed power-off, one leader acts in every state', ['--invariant=oneActingLeader']),
    tlc('with an early confirmation, TLC finds two acting leaders', ['--invariant=oneActingLeader', '--step=earlyConfirmStep'], { expect: 'violation' }) ] },
  '10.1': { file: '10/chat.qnt', checks: [
    tests('reply appends, and only after the other person', 'run aTest = init.then(start(1)).then(reply(2)).then(reply(1)).expect(s.log == List(1, 2, 1))\n run bTest = init.then(start(1)).then(reply(1).fail())\n run cTest = init.then(reply(1).fail())'),
    inv('turnsAlternate means: no two neighbours are equal', 'turnsAlternate iff s.log.indices().forall(i => s.log.indices().forall(j => j == i + 1 implies s.log[i] != s.log[j]))', { step: 'probe', code: "action probe = { nondet l = Set(List(), List(1), List(1, 1), List(1, 2), List(2, 1, 1), List(1, 2, 1), List(2, 2, 1, 2), List(1, 2, 1, 2)).oneOf() s' = { log: l } }" }),
    reach('the chat reaches 4 messages', 'longChat'),
    tlc('turns alternate in every state', ['--invariant=turnsAlternate']) ] },
  '11.1': { file: '11/courier.qnt', checks: [
    tests('take fills the van up to VanSize', 'run aTest = init.then(take(1)).then(take(2)).expect(van == Set(1, 2)).then(take(3).fail())'),
    tests('VanSize comes from the module types', 'run aTest = init.then(take(1)).then(take(2).fail())', { patch: { 'types.qnt': ['pure val VanSize = 2', 'pure val VanSize = 1'] } }),
    tests('deliver moves a parcel out of the van', 'run aTest = init.then(take(1)).then(deliver(1)).expect(van == Set() and delivered == Set(1)).then(deliver(1).fail())') ] },
  '11.2': { file: '11/system.qnt', checks: [
    tests('the names of types are exported', 'run aTest = init.expect(Parcels.size() == 3 and VanSize == 2)'),
    tests('load moves p from the depot into the van', 'run aTest = init.then(load(1)).expect(atDepot == Set(2, 3) and onVan == Set(1) and done == Set())'),
    tests('drop delivers p and keeps the stock', 'run aTest = init.then(load(1)).then(drop(1)).expect(atDepot == Set(2, 3) and onVan == Set() and done == Set(1))'),
    broken('everyParcelKept catches a lost parcel', 'everyParcelKept', { patch: { 'depot.qnt': ["stock' = stock.exclude(Set(p)),", "stock' = stock.exclude(Set(p, p + 1)),"] } }),
    tlc('both invariants hold', ['--invariant=everyParcelKept and vanFits']) ] },
  '11.3': { file: '11/system.qnt', main: 'systemTest', checks: [
    ownTests('your tests pass', { names: ['loadTest', 'dropTest'] }),
    ownTests('your tests fail when the depot keeps a parcel it handed over', { names: ['loadTest', 'dropTest'], expect: 'fail', patch: { 'depot.qnt': ["stock' = stock.exclude(Set(p)),", "stock' = stock,"] } }) ] },
  '12.1': { file: '12/fencing.qnt', checks: [
    inv('no stale write', 'noStaleWrite'),
    tests('the stale leader is rejected', 'run aTest = init.then(instanceRequestsLease(1)).then(leaseExpires).then(instanceRequestsLease(2)).then(serviceWrites(2)).then(serviceWrites(1).fail())'),
    tests('a leader may write twice', 'run aTest = init.then(instanceRequestsLease(1)).then(serviceWrites(1)).then(serviceWrites(1)).expect(log == List(1, 1))'),
    tests('storage cannot know about a new leader that has not written', 'run aTest = init.then(instanceRequestsLease(1)).then(leaseExpires).then(instanceRequestsLease(2)).then(serviceWrites(1)).expect(log == List(1))') ] },
  '12.2': { file: '12/toctou.qnt', checks: [
    tests('proxyChecks and proxyForwards are separate steps', 'run aTest = init.then(proxyChecks(1)).expect(proxy.checked == Set(1) and provider.log == List()).then(proxyForwards(1)).expect(proxy.checked == Set() and provider.log == List(1))'),
    tests('proxyChecks rejects an old epoch', 'run aTest = init.then(leaderChanges).then(proxyChecks(1).fail())'),
    tests('nothing is forwarded without a check', 'run aTest = init.then(proxyForwards(1).fail())'),
    broken('the stale effect is now visible', 'noStaleEffect') ] },
  '13.1': { file: '13/system.qnt', checks: [
    tests('with VanSize = 1 the van takes one parcel', 'run aTest = init.then(load(1)).then(load(2).fail())', { imports: 'import system(Parcels = Set(1, 2, 3), VanSize = 1).* from "./system"' }),
    tests('with VanSize = 3 the van takes three parcels', 'run aTest = init.then(load(1)).then(load(2)).then(load(3)).expect(onVan == Set(1, 2, 3) and atDepot == Set())', { imports: 'import system(Parcels = Set(1, 2, 3), VanSize = 3).* from "./system"' }),
    tests('the parcels come from the configuration', 'run aTest = init.expect(atDepot == Set(7, 8))', { imports: 'import system(Parcels = Set(7, 8), VanSize = 2).* from "./system"' }) ] },
  '13.2': { file: '13/configs.qnt', checks: [
    tlc('p4v2 has parcels 1 to 4 and a van for 2', ['--invariant=Parcels == Set(1, 2, 3, 4) and VanSize == 2'], { main: 'p4v2' }),
    tlc('p2v2 has parcels 1 and 2 and a van for 2', ['--invariant=Parcels == Set(1, 2) and VanSize == 2'], { main: 'p2v2' }),
    tlc('neverAllOnVan holds in p4v2', ['--invariant=neverAllOnVan'], { main: 'p4v2' }),
    tlc('neverAllOnVan fails in p2v2', ['--invariant=neverAllOnVan'], { main: 'p2v2', expect: 'violation' }) ] },
  '13.3': { file: '13/fleet.qnt', checks: [
    tests('the bike holds one parcel, the truck three', 'run aTest = init.then(toBike(1)).then(toBike(2).fail())\n run bTest = init.then(toTruck(1)).then(toTruck(2)).then(toTruck(3)).expect(onTruck == Set(1, 2, 3) and onBike == Set() and atDepot == Set())'),
    tests('each vehicle delivers only its own parcels', 'run aTest = init.then(toBike(1)).then(toTruck(2)).then(truckDelivers(1).fail())\n run bTest = init.then(toBike(1)).then(toTruck(2)).then(bikeDelivers(1)).expect(onBike == Set() and onTruck == Set(2) and done == Set(1))'),
    tlc('every parcel is kept, in one place, and the bike never holds two', ['--invariant=everyParcelKept and bikeFits and parcelInOnePlace']) ] },
  '14.1': { file: '14/needle.qnt', checks: [
    tests('culprit really breaks the cluster of 10 nodes', 'run aTest = init.then(10.reps(i => upgrade(culprit[i]))).expect(not(clusterSurvives))', { imports: 'import needle(Nodes = 1.to(10)).* from "./needle"' }) ] },
  '14.2': { file: '14/bounded.qnt', checks: [
    tlc('TLC visits every state and finishes', ['--invariant=neverAhead'], { main: 'bounded3', timeout: 60000 }),
    reach('all MaxEpoch epochs are still possible', 'coordination.leaseEpoch == 3', { imports: 'import bounded(MaxEpoch = 3).* from "./bounded"' }) ] },
  '14.3': { file: '14/bounded.qnt', checks: [
    tlc('bounded4 allows up to four epochs', ['--invariant=MaxEpoch == 4 and neverAhead'], { main: 'bounded4', timeout: 60000 }),
    reach('four epochs are reachable', 'coordination.leaseEpoch == 4', { imports: 'import bounded(MaxEpoch = 4).* from "./bounded"' }) ] },
  '15.1': { file: '15/dblock.qnt', checks: [
    broken('the row lock fails when the session ends', 'noDuplicateResource', { step: 'lockStep' }),
    tlc('TLC finds the second request of the row lock', ['--invariant=noDuplicateResource', '--step=lockStep'], { expect: 'violation' }) ] },
  '15.2': { file: '15/dblock.qnt', checks: [
    tests('serviceReserves commits Busy and releases the lock', 'run aTest = init.then(serviceBeginsReservation(1)).then(serviceReserves(1)).expect(database.phase == Busy and database.lockedBy == 0 and instances == Map(1 -> { maySend: true }, 2 -> { maySend: false }))'),
    tests('only the open transaction of p can commit', 'run aTest = init.then(serviceBeginsReservation(1)).then(serviceReserves(2).fail())\n run bTest = init.then(serviceBeginsReservation(1)).then(sessionEnds).then(serviceReserves(1).fail())'),
    tests('a rolled-back reservation lets the other service instance claim', 'run aTest = init.then(serviceBeginsReservation(1)).then(sessionEnds).then(serviceBeginsReservation(2)).then(serviceReserves(2)).expect(database.phase == Busy and instances.get(1).maySend == false and instances.get(2).maySend)'),
    tests('Busy keeps the other service instance out', 'run aTest = init.then(serviceBeginsReservation(1)).then(serviceReserves(1)).then(serviceBeginsReservation(2).fail())'),
    tests('serviceCompletes needs the reply', 'run aTest = init.then(serviceBeginsReservation(1)).then(serviceReserves(1)).then(serviceCompletes(1).fail())'),
    reach('Created is reachable', 'database.phase == Created'),
    tlc('the two short transactions are safe in every state', ['--invariant=noDuplicateResource']) ] },
  '16.1': { file: '16/tickets.qnt', checks: [
    tests('book rejects an empty name, even when sold out', 'run aTest = init.expect(book(0, Set(), "") == Rejected("no name") and book(3, Set("ana"), "") == Rejected("no name"))'),
    tests('book rejects a holder before it checks capacity', 'run aTest = init.expect(book(1, Set("ana"), "ana") == Rejected("has a ticket") and book(3, Set("ana", "bo", "cy"), "ana") == Rejected("has a ticket"))'),
    tests('book says SoldOut at capacity', 'run aTest = init.expect(book(3, Set("ana", "bo", "cy"), "dee") == SoldOut)'),
    tests('book gives the next seat number', 'run aTest = init.expect(book(0, Set(), "ana") == Ticket(1) and book(2, Set("ana", "bo"), "cy") == Ticket(3))') ] },
  '16.2': { file: '16/tickets.qnt', checks: [
    tests('a ticket records the sale', 'run aTest = init.then(buy("ana")).expect(s.sold == 1 and s.holders == Set("ana") and s.last == Ticket(1))'),
    tests('a refusal changes nothing but the reply', 'run aTest = init.then(buy("")).expect(s.sold == 0 and s.holders == Set() and s.last == Rejected("no name"))\n run bTest = init.then(buy("ana")).then(buy("ana")).expect(s.sold == 1 and s.last == Rejected("has a ticket"))\n run cTest = init.then(buy("ana")).then(buy("bo")).then(buy("cy")).then(buy("dee")).expect(s.sold == 3 and s.last == SoldOut and not(s.holders.contains("dee")))'),
    reach('all three seats can be sold', 's.sold == 3'),
    tlc('seats and holders match in every state', ['--invariant=seatsCounted'], { afterPass: true }) ] },
  '16.3': { file: '16/tickets.qnt', checks: [
    tests('lastSeat reads the seat of a Ticket, else 0', 'run aTest = init.expect(lastSeat == 0).then(buy("ana")).expect(lastSeat == 1).then(buy("bo")).expect(lastSeat == 2).then(buy("")).expect(lastSeat == 0)'),
    tests('sameNameTwice means: the last reply is the "has a ticket" refusal', 'run aTest = init.then(buy("ana")).expect(not(sameNameTwice)).then(buy("ana")).expect(sameNameTwice).then(buy("")).expect(not(sameNameTwice))'),
    reach('a second request with the same name is reachable', 'sameNameTwice') ] },
  '17.1': { file: '17/gate.qnt', checks: [
    tests('with the counter only, a leader whose lease expired still gets a token', 'run aTest = init.then(instanceRequestsLease(1)).then(serviceReads(1)).then(leaseExpires).then(instanceRequestsLease(2)).then(serviceRequestsTokenCounterOnly(1)).expect(database.lastGrantEpoch == 1 and database.record.phase == Busy)'),
    tests('a grant makes the reads of the other service instances stale', 'run aTest = init.then(instanceRequestsLease(1)).then(serviceReads(1)).then(leaseExpires).then(instanceRequestsLease(2)).then(serviceReads(2)).then(serviceRequestsTokenCounterOnly(1)).expect(not(database.staleReadGrant) and instances.get(2).staleRead).then(requestCompletes).then(serviceRequestsTokenCounterOnly(2)).expect(not(noGrantOnStaleRead))'),
    tlc('TLC checks noGrantOnStaleRead for the single counter', ['--invariant=noGrantOnStaleRead', '--step=counterOnlyStep'], { expect: 'violation' }),
    tlc('TLC checks noStaleGrant for the single counter', ['--invariant=noStaleGrant', '--step=counterOnlyStep'], { expect: 'violation' }) ] },
  '17.2': { file: '17/gate.qnt', checks: [
    tests('a service instance asks only after a comparison with the counter it read', 'run aTest = init.then(instanceRequestsLease(1)).then(serviceReads(1)).then(serviceRequestsTokenIfUnchanged(1).fail())\n run bTest = init.then(instanceRequestsLease(1)).then(serviceReads(1)).then(serviceComparesCounter(1)).then(serviceRequestsTokenIfUnchanged(1)).then(requestCompletes).then(serviceRequestsTokenIfUnchanged(1).fail())\n run cTest = init.then(instanceRequestsLease(1)).then(serviceReads(1)).then(serviceComparesCounter(1)).then(serviceRequestsTokenIfUnchanged(1)).then(requestCompletes).then(serviceComparesCounter(1).fail())'),
    tlc('TLC checks noGrantOnStaleRead for the comparison with the last value seen', ['--invariant=noGrantOnStaleRead', '--step=lastSeenStep'], { expect: 'violation' }),
    tlc('TLC checks noStaleGrant for the comparison with the last value seen', ['--invariant=noStaleGrant', '--step=lastSeenStep'], { expect: 'violation' }) ] },
  '17.3': { file: '17/gate.qnt', checks: [
    tests('the four answers', 'run aTest = init.expect(and { answer({ epoch: 2, counter: 7, phase: Idle }, 1) == StaleLeader, answer({ epoch: 2, counter: 7, phase: Idle }, 3) == NotActivated, answer({ epoch: 2, counter: 7, phase: Busy }, 2) == RecordBusy, answer({ epoch: 2, counter: 7, phase: Idle }, 2) == Granted(8) })'),
    tests('a stale leader hears StaleLeader even while Busy', 'run aTest = init.expect(answer({ epoch: 2, counter: 7, phase: Busy }, 1) == StaleLeader and answer({ epoch: 2, counter: 7, phase: Busy }, 3) == NotActivated)') ] },
  '17.4': { file: '17/gate.qnt', checks: [
    tests('serviceActivates registers the epoch and keeps a running request', 'run aTest = init.then(instanceRequestsLease(1)).then(serviceActivates(1)).then(serviceReadsAfterActivation(1)).then(serviceRequestsToken(1)).then(leaseExpires).then(instanceRequestsLease(2)).then(serviceActivates(2)).expect(database.record == { epoch: 2, counter: 1, phase: Busy })'),
    tests('serviceActivates never goes backwards', 'run aTest = init.then(instanceRequestsLease(1)).then(leaseExpires).then(instanceRequestsLease(2)).then(serviceActivates(2)).then(serviceActivates(1).fail())'),
    tests('grantInGap is precise', 'run aTest = init.then(instanceRequestsLease(1)).then(serviceActivates(1)).then(serviceReadsAfterActivation(1)).then(leaseExpires).then(instanceRequestsLease(2)).expect(not(grantInGap)).then(serviceRequestsToken(1)).expect(grantInGap)\n run bTest = init.then(instanceRequestsLease(1)).then(serviceActivates(1)).then(serviceReadsAfterActivation(1)).then(serviceRequestsToken(1)).then(leaseExpires).then(instanceRequestsLease(2)).expect(not(grantInGap)).then(serviceActivates(2)).then(serviceReadsAfterActivation(2)).then(requestCompletes).then(serviceRequestsToken(2)).expect(not(grantInGap))'),
    reach('step 3: random traces search for grantInGap', 'grantInGap', { afterPass: true }),
    tlc('onlyIssuedEpochs holds in every state', ['--invariant=onlyIssuedEpochs']),
    tlc('step 4: TLC run of noGrantOnStaleRead and noStaleGrant', ['--invariant=noGrantOnStaleRead and noStaleGrant'], { afterPass: true }),
    broken('step 5: random traces of onlyIssuedEpochs with selfPromoteStep', 'onlyIssuedEpochs', { step: 'selfPromoteStep', afterPass: true }),
    tlc('one holder per epoch with the coordination service alone', ['--invariant=epochHasOneHolder']),
    tlc('step 5: TLC run of epochHasOneHolder with selfPromoteStep', ['--invariant=epochHasOneHolder', '--step=selfPromoteStep'], { expect: 'violation', afterPass: true }) ] },
  '17.5': { file: '17/gate.qnt', checks: [
    tests('serviceReads works before the activation, serviceReadsAfterActivation does not', 'run aTest = init.then(instanceRequestsLease(1)).then(serviceReads(1)).expect(instances.get(1).readEpoch == 1)\n run bTest = init.then(instanceRequestsLease(1)).then(serviceReadsAfterActivation(1).fail())'),
    tlc('TLC checks noGrantOnStaleRead with reads at any time', ['--invariant=noGrantOnStaleRead', '--step=readAnyTimeStep'], { expect: 'violation', afterPass: true }),
    tlc('TLC checks noStaleGrant with reads at any time', ['--invariant=noStaleGrant', '--step=readAnyTimeStep'], { afterPass: true }) ] },
  '18.1': { file: '18/drain.qnt', checks: [
    tests('gatewayAdmits: open, current epoch, one at a time', 'run aTest = init.then(gatewayAdmits(1)).then(gatewayAdmits(1).fail())\n run bTest = init.then(gatewayAdmits(2).fail())\n run cTest = init.then(gatewayFreezes).then(gatewayAdmits(1).fail())'),
    tests('gatewayActivates waits for the books to be empty', 'run aTest = init.then(gatewayAdmits(1)).then(gatewayFreezes).then(providerExecutes(1)).then(gatewayActivates.fail())\n run bTest = init.then(gatewayAdmits(1)).then(gatewayFreezes).then(providerExecutes(1)).then(gatewayConfirms(1)).then(gatewayActivates).expect(gateway.mode == Open and gateway.active == 2)'),
    tests('stuck is precise', 'run aTest = init.then(gatewayAdmits(1)).then(gatewayFreezes).then(providerExecutes(1)).expect(not(stuck)).then(replyLost(1)).expect(stuck)'),
    tlc('draining is safe in every state', ['--invariant=noStaleEffect'], { afterPass: true }),
    tlc('step 5: TLC run of noStaleEffect with impatientStep', ['--invariant=noStaleEffect', '--step=impatientStep'], { expect: 'violation', afterPass: true }) ] },
  '19.1': { file: '19/protocol.qnt', checks: [
    tests('serviceReserves persists Busy and issues one token', 'run aTest = init.then(instanceRequestsLease(1)).then(serviceReserves(1)).expect(database.phase == Busy and database.counter == 1 and database.grantEpoch == 1 and service.ready == Set(1))'),
    tests('a service instance that was never leader cannot reserve', 'run aTest = init.then(serviceReserves(1).fail())'),
    tests('a stale leader cannot reserve', 'run aTest = init.then(instanceRequestsLease(1)).then(leaseExpires).then(instanceRequestsLease(2)).then(serviceReserves(1).fail())'),
    tests('a new leader cannot reserve while Busy', 'run aTest = init.then(instanceRequestsLease(1)).then(serviceReserves(1)).then(leaseExpires).then(instanceRequestsLease(2)).then(serviceReserves(2).fail())'),
    tests('a zombie can still send its old token', 'run aTest = init.then(instanceRequestsLease(1)).then(serviceReserves(1)).then(leaseExpires).then(instanceRequestsLease(2)).then(serviceSends(1)).expect(network.inFlight == Set(1))'),
    tests('late success is accepted in Unknown', 'run aTest = init.then(instanceRequestsLease(1)).then(serviceReserves(1)).then(serviceSends(1)).then(timeoutFires).then(providerCreates(1)).then(serviceReadsSuccess(1)).expect(database.phase == Created)'),
    tests('a confirmed failure releases the resource record', 'run aTest = init.then(instanceRequestsLease(1)).then(serviceReserves(1)).then(serviceSends(1)).then(providerRefuses(1)).then(serviceReadsRefusal(1)).expect(database.phase == Idle)'),
    reach('Created after a retry', 'database.phase == Created and database.counter > 1'),
    tlc('every reachable state is safe', ['--invariant=noDuplicateResource']) ] },
  '19.2': { file: '19/protocol.qnt', checks: [
    tests('effectBudget counts everything that can create', "run aTest = init.then(all { coordination' = coordination, database' = database, instances' = instances, service' = { ready: Set(1) }, network' = { ...network, inFlight: Set(2) }, provider' = provider }).expect(not(effectBudget)).then(all { coordination' = coordination, database' = database, instances' = instances, service' = { ready: Set() }, network' = network, provider' = { created: 1 } }).expect(not(effectBudget)).then(all { coordination' = coordination, database' = database, instances' = instances, service' = service, network' = { ...network, inFlight: Set() }, provider' = provider }).expect(effectBudget)"),
    tests('blockedAfterFailover is precise', 'run aTest = init.then(instanceRequestsLease(1)).then(serviceReserves(1)).then(timeoutFires).expect(not(blockedAfterFailover)).then(leaseExpires).then(instanceRequestsLease(2)).expect(blockedAfterFailover)\n run bTest = init.then(instanceRequestsLease(1)).then(leaseExpires).then(instanceRequestsLease(2)).then(serviceReserves(2)).then(timeoutFires).expect(not(blockedAfterFailover))'),
    tests('operatorResets goes from Unknown to Idle', 'run aTest = init.then(instanceRequestsLease(1)).then(serviceReserves(1)).then(timeoutFires).then(operatorResets).expect(database.phase == Idle and service.ready == Set(1))\n run bTest = init.then(operatorResets.fail())'),
    tlc('TLC run of effectBudget with the normal step', ['--invariant=effectBudget']),
    tlc('step 3: TLC run of noDuplicateResource with resetStep', ['--invariant=noDuplicateResource', '--step=resetStep'], { expect: 'violation' }) ] },
  '19.3': { file: '19/monitor.qnt', checks: [
    reach('prev follows the protocol', 'prevDatabase.epoch == 1'),
    tlc('both transition rules hold in every step', ['--invariant=epochNeverDecreases and leavesUnknownOnlyOnFailure']),
    tlc('with resetStep, TLC finds a reset without evidence', ['--invariant=leavesUnknownOnlyOnFailure', '--step=resetStep'], { expect: 'violation' }) ] },
  '20.1': { file: '20/commit.qnt', checks: [
    tests('effectBudget counts requests in flight and permissions', "run aTest = init.then(all { database' = database, instances' = instances, service' = service, network' = { inFlight: 1 }, provider' = { created: 1 } }).expect(not(effectBudget)).then(all { database' = database, instances' = instances, service' = service, network' = { inFlight: 0 }, provider' = provider }).expect(effectBudget).then(all { database' = database, instances' = remember(2, MaySend), service' = service, network' = network, provider' = provider }).expect(not(effectBudget))"),
    tlc('sending while unsure is not safe', ['--invariant=effectBudget', '--step=unsureSendStep'], { expect: 'violation' }) ] },
  '20.2': { file: '20/commit.qnt', checks: [
    tests('re-reading recovers a lost acknowledgement', 'run aTest = init.then(serviceCommits(1)).then(commitAckLost(1)).then(serviceFindsOwnRecord(1)).then(serviceSends(1)).expect(network.inFlight == 1)'),
    tests('no permission if the commit never happened', 'run aTest = init.then(serviceCommits(1)).then(commitNeverHappened(1)).then(serviceFindsOwnRecord(1).fail())\n run bTest = init.then(serviceCommits(1)).then(commitNeverHappened(1)).then(serviceFindsOtherRecord(1)).expect(instances.get(1).memory == Nothing)'),
    tests('only an unsure service instance may recheck', 'run aTest = init.then(serviceCommits(1)).then(commitAcknowledged(1)).then(serviceSends(1)).then(serviceFindsOwnRecord(1).fail())\n run bTest = init.then(serviceCommits(1)).then(commitAcknowledged(1)).then(serviceRestarts(1)).then(serviceFindsOwnRecord(1).fail())'),
    tlc('safe in every state', ['--invariant=effectBudget']) ] },
  '20.3': { file: '20/commit.qnt', checks: [
    tlc('resuming after a restart is not safe', ['--invariant=effectBudget', '--step=resumeStep'], { expect: 'violation' }) ] },
  '21.1': { file: '21/evidence.qnt', checks: [
    broken('the reset after looking creates a duplicate', 'noDuplicateResource', { step: 'lookStep' }),
    tlc('TLC finds the duplicate of the reset after an empty console', ['--invariant=noDuplicateResource', '--step=lookStep'], { expect: 'violation' }) ] },
  '21.2': { file: '21/evidence.qnt', checks: [
    tests('a quiet provider means little while a service instance may still send', 'run aTest = init.then(serviceReserves).then(timeoutFires).then(operatorSeesQuietProvider.fail())'),
    tests('the full procedure releases the resource record', 'run aTest = init.then(serviceReserves).then(timeoutFires).then(operatorKillsInstance).then(operatorSeesQuietProvider).then(operatorResetsCarefully).expect(database.phase == Idle)'),
    tests('no reset without both pieces of evidence', 'run aTest = init.then(serviceReserves).then(timeoutFires).then(operatorResetsCarefully.fail())\n run bTest = init.then(serviceReserves).then(timeoutFires).then(operatorKillsInstance).then(operatorResetsCarefully.fail())'),
    reach('recovery leads to a resource', 'database.phase == Created and database.counter > 1', { steps: 40 }),
    tlc('the careful procedure is safe in every state', ['--invariant=noDuplicateResource']) ] },
  '22.1': { file: '22/liveness.qnt', checks: [
    tlc('settles holds', ['--no-invariant', '--temporal=settles']),
    tlc('settles is not trivially true', ['--no-invariant', '--temporal=settles'], { expect: 'violation', patch: { 'liveness.qnt': ["phase == Busy,\n    phase' = Unknown", "phase == Busy,\n    phase' = Idle"] } }),
    tlc('hopeful is refuted', ['--no-invariant', '--temporal=hopeful'], { expect: 'violation' }),
    tlc('hopeful would hold if serviceReadsSuccess were guaranteed', ['--no-invariant', '--temporal=hopeful'], { patch: { 'liveness.qnt': ['action progress = any {\n    serviceReserves,\n    timeoutFires,', 'action progress = any {\n    serviceReserves,\n    serviceReadsSuccess,'] } }),
    tlc('createdIsFinal holds', ['--no-invariant', '--temporal=createdIsFinal']),
    tlc('createdIsFinal notices a reset', ['--no-invariant', '--temporal=createdIsFinal'], { expect: 'violation', patch: { 'liveness.qnt': ["action stutter = phase' = phase", "action stutter = phase' = Idle"] } }),
    tlc('step 4: TLC run of hopefulWithTimer with timerStep', ['--no-invariant', '--temporal=hopefulWithTimer', '--step=timerStep'], { expect: 'violation' }) ] },
  '23.1': { file: '23/idempotent.qnt', checks: [
    tests('serviceRetries re-sends and counts', 'run aTest = init.then(serviceSends).then(timeoutFires).then(serviceRetries).expect(database.phase == Busy and database.attempt == 2 and network.inFlight.contains(key))\n run bTest = init.then(serviceSends).then(serviceRetries.fail())'),
    reach('automatic recovery after a timeout', 'database.phase == Created and database.attempt > 1'),
    reach('recovery by a different leader epoch', 'database.phase == Created and database.epoch > 1 and database.attempt > 1') ] },
  '23.2': { file: '23/idempotent.qnt', checks: [
    tests('the key is stable across attempts and epochs', 'run aTest = init.expect(keyFor("a", 1, 1) == keyFor("a", 2, 3))'),
    tests('different operations get different keys', 'run aTest = init.expect(keyFor("a", 1, 1) != keyFor("b", 1, 1))'),
    tlc('never two resources, whatever is retried', ['--invariant=noDuplicateResource']) ] },
  '23.3': { file: '23/msgs.qnt', checks: [
    tests('a repeated delivery creates nothing', 'run aTest = init.then(serviceSends).then(providerCreates(key)).then(providerCreates(key)).expect(provider.created == 1 and provider.deliveries == 2 and provider.keys == Set(key))'),
    tests('two different keys still create two resources', 'run aTest = init.then(providerCreates("a")).then(providerCreates("b")).expect(provider.created == 2)'),
    tests('receiving keeps the request on the network', 'run aTest = init.then(serviceSends).then(providerCreates(key)).expect(network.msgs == Set(CreateRequest(key), CreateOk(key)))'),
    tlc('never two resources, whatever is delivered again', ['--invariant=noDuplicateResource']),
    tlc('a second delivery is reachable', ['--no-invariant', '--observation=deliveredTwice']) ] },
  '24.1': { file: '24/desired.qnt', checks: [
    inv('the provider never goes back', 'neverGoesBack'),
    tests('an old version is rejected', 'run aTest = init.then(workerReadsDesired(1)).then(userEdits).then(workerReadsDesired(2)).then(workerApplies(2)).then(workerApplies(1).fail())'),
    tests('repeating the same version is still allowed', 'run aTest = init.then(workerReadsDesired(1)).then(workerApplies(1)).then(workerApplies(1)).expect(provider.applied == 1)'),
    tests('a version read before an edit is still accepted', 'run aTest = init.then(workerReadsDesired(1)).then(userEdits).then(workerApplies(1)).expect(provider.applied == 1)'),
    reach('new versions still arrive', 'provider.applied == 4', { steps: 40 }) ] },
  '24.2': { file: '24/leaderless.qnt', checks: [
    tests('only one worker wins the resource record', 'run aTest = init.then(workerReserves(1)).expect(database.phase == Busy and database.worker == 1 and service.ready == Set(1)).then(workerReserves(2).fail())'),
    reach('worker 2 can finish the work after an earlier attempt', 'worker2FinishesRetry'),
    tlc('safe in every state, without a leader', ['--invariant=effectBudget']) ] },
  '25.1': { file: '25/failover.qnt', checks: [
    inv('at most one effect after a failover', 'effectBudget'),
    inv('no duplicate after a failover', 'noDuplicateResource'),
    inv('numbers never go back', 'numbersNeverGoBack'),
    tlc('effectBudget holds in every reachable state', ['--invariant=effectBudget and numbersNeverGoBack']),
    tests('no acknowledgement before replication', 'run aTest = init.then(serviceReserves).then(databaseAcknowledges.fail())'),
    tests('acknowledgement after replication', 'run aTest = init.then(serviceReserves).then(databaseReplicates).then(databaseAcknowledges).expect(service.grants == 1)'),
    reach('work continues after a failover', 'provider.created == 1 and database.failovers > 0') ] },
  '26.1': { file: '26/inventory.qnt', checks: [
    tests('Orders holds the four orders', 'run aTest = init.expect(Orders == Set({ item: "apple", qty: 1 }, { item: "apple", qty: 2 }, { item: "pear", qty: 1 }, { item: "pear", qty: 2 }))'),
    tests('ship takes the quantity from that item only', 'pure val a2 = { item: "apple", qty: 2 }\n pure val a1 = { item: "apple", qty: 1 }\n run aTest = init.then(order(a2)).then(ship(a2)).expect(s.stock == Map("apple" -> 0, "pear" -> 2) and s.pending == Set())\n run bTest = init.then(order(a2)).then(ship(a2)).then(order(a1)).then(ship(a1).fail())\n run cTest = init.then(ship(a1).fail())'),
    tlc('the stock never goes negative', ['--invariant=stockNeverNegative']) ] },
  '26.2': { file: '26/inventory.qnt', checks: [
    tests('waitingFor keeps only the orders for that item', 'pure val a1 = { item: "apple", qty: 1 }\n pure val p1 = { item: "pear", qty: 1 }\n run aTest = init.then(order(a1)).then(order(p1)).expect(waitingFor("apple") == Set(a1) and waitingFor("pear") == Set(p1))'),
    tests('appleBacklog means: two apple orders wait and no apples are left', 'pure val a1 = { item: "apple", qty: 1 }\n pure val a2 = { item: "apple", qty: 2 }\n run aTest = init.then(order(a2)).then(ship(a2)).then(order(a1)).expect(not(appleBacklog)).then(order(a2)).expect(appleBacklog)\n run bTest = init.then(order(a1)).then(order(a2)).expect(not(appleBacklog))'),
    reach('an apple backlog is reachable', 'appleBacklog') ] },
  '27.1': { file: '27/provisioning.qnt', checks: [
    tests('R1 instanceRequestsLease does not touch the database, and a held lease is refused', 'run aTest = init.then(instanceRequestsLease(1)).expect(coordination.leaseEpoch == 1 and instances.get(1).localEpoch == 1 and database.dbEpoch == 0).then(instanceRequestsLease(2)).expect(coordination.leaseOwner == 1 and instances.get(2).localEpoch == 0)', { imports: CAP }),
    tests('R2 activation is required before reserving, and never goes back', 'run aTest = init.then(instanceRequestsLease(1)).then(serviceReserves(1, "vm").fail())\n run bTest = init.then(instanceRequestsLease(1)).then(leaseExpires).then(instanceRequestsLease(2)).then(serviceActivates(2)).expect(database.dbEpoch == 2).then(serviceActivates(1).fail())', { imports: CAP }),
    tests('R3 serviceReserves is per resource', 'run aTest = init.then(instanceRequestsLease(1)).then(serviceActivates(1)).then(serviceReserves(1, "vm")).then(serviceReserves(1, "disk")).expect(database.records.get("vm") == { phase: Busy, attempt: 1 } and service.ready.size() == 2)\n run bTest = init.then(instanceRequestsLease(1)).then(serviceActivates(1)).then(serviceReserves(1, "vm")).then(serviceReserves(1, "vm").fail())', { imports: CAP }),
    tests('R3 fenced leaders cannot reserve, unfenced ones still can', 'run aTest = init.then(instanceRequestsLease(1)).then(serviceActivates(1)).then(leaseExpires).then(instanceRequestsLease(2)).then(serviceReserves(1, "vm")).expect(database.records.get("vm").phase == Busy)\n run bTest = init.then(instanceRequestsLease(1)).then(serviceActivates(1)).then(leaseExpires).then(instanceRequestsLease(2)).then(serviceActivates(2)).then(serviceReserves(1, "vm").fail())', { imports: CAP }),
    tests('R4 R5 success, also after a timeout', 'pure val t1 = { resource: "vm", attempt: 1 }\n run aTest = init.then(instanceRequestsLease(1)).then(serviceActivates(1)).then(serviceReserves(1, "vm")).then(serviceSends(t1)).then(timeoutFires("vm")).then(providerCreates(t1)).expect(provider.created.get("vm") == 1).then(serviceReadsSuccess(t1)).expect(database.records.get("vm").phase == Created and database.records.get("disk").phase == Idle)', { imports: CAP }),
    tests('R5 confirmed failure allows a second attempt', 'pure val t1 = { resource: "vm", attempt: 1 }\n run aTest = init.then(instanceRequestsLease(1)).then(serviceActivates(1)).then(serviceReserves(1, "vm")).then(serviceSends(t1)).then(providerRefuses(t1)).then(serviceReadsRefusal(t1)).then(serviceReserves(1, "vm")).expect(database.records.get("vm") == { phase: Busy, attempt: 2 })', { imports: CAP }),
    tests('R6 faults', 'pure val t1 = { resource: "vm", attempt: 1 }\n run aTest = init.then(instanceRequestsLease(1)).then(serviceActivates(1)).then(serviceReserves(1, "vm")).then(serviceCrashesBeforeSend(t1)).expect(service.ready == Set() and database.records.get("vm").phase == Busy)\n run bTest = init.then(instanceRequestsLease(1)).then(serviceActivates(1)).then(serviceReserves(1, "vm")).then(serviceSends(t1)).then(providerCreates(t1)).then(replyLost(t1)).expect(network.ok == Set() and provider.created.get("vm") == 1)', { imports: CAP }),
    reach('step: both resources get created', 'Resources.forall(r => database.records.get(r).phase == Created)', { imports: CAP, steps: 40 }),
    reach('R8 activationGap is reachable', 'activationGap', { imports: CAP }),
    reach('R8 isolatedFailure is reachable', 'isolatedFailure', { imports: CAP, steps: 40 }),
    tests('R7 invariants are strict enough', "run aTest = init.then(all { coordination' = coordination, instances' = instances, database' = database, service' = service, network' = network, provider' = { created: provider.created.set(\"disk\", 2) } }).expect(not(noDuplicateResource) and not(effectBudget))\n run bTest = init.then(all { coordination' = coordination, instances' = instances, database' = database, service' = { ready: Set({ resource: \"vm\", attempt: 1 }) }, network' = { ...network, inFlight: Set({ resource: \"vm\", attempt: 2 }) }, provider' = provider }).expect(noDuplicateResource and not(effectBudget))\n run cTest = init.then(all { coordination' = coordination, instances' = instances, database' = database, service' = { ready: Set({ resource: \"vm\", attempt: 1 }, { resource: \"disk\", attempt: 1 }) }, network' = network, provider' = provider }).expect(effectBudget)", { imports: CAP }),
    tests('R3 serviceReserves records the epoch of each grant', 'run aTest = init.then(instanceRequestsLease(1)).then(serviceActivates(1)).then(serviceReserves(1, "vm")).expect(database.lastGrantEpoch == 1 and database.highestGrantEpoch == 1).then(leaseExpires).then(instanceRequestsLease(2)).then(serviceActivates(2)).then(serviceReserves(2, "disk")).expect(database.lastGrantEpoch == 2 and database.highestGrantEpoch == 2)', { imports: CAP }),
    tests('R7 noStaleGrant is strict enough', "run aTest = init.then(all { coordination' = coordination, instances' = instances, database' = { ...database, lastGrantEpoch: 1, highestGrantEpoch: 2 }, service' = service, network' = network, provider' = provider }).expect(not(noStaleGrant)).then(all { coordination' = coordination, instances' = instances, database' = { ...database, lastGrantEpoch: 2 }, service' = service, network' = network, provider' = provider }).expect(noStaleGrant)", { imports: CAP }),
    tlc('R7 TLC: safe in every reachable state', ['--invariant=noDuplicateResource and effectBudget and noStaleGrant'], { main: 'p2r2', timeout: 600000 }),
    tlc('R9 TLC: resetStep creates a duplicate', ['--invariant=noDuplicateResource', '--step=resetStep'], { main: 'p2r2', expect: 'violation', timeout: 600000 }) ,
    tlc('R10 p2r1 has one resource and is safe', ['--invariant=Resources == Set("vm") and noDuplicateResource and effectBudget and noStaleGrant'], { main: 'p2r1', timeout: 600000 }) ] },
  '27.2': { file: '27/monitor.qnt', checks: [
    reach('prevDatabase follows the protocol', 'prevDatabase.dbEpoch == 1'),
    tlc('R11 R12 TLC: both rules hold in every step', ['--invariant=createdIsFinal and leavesUnknownOnlyOnFailure'], { timeout: 600000 }),
    tlc('R12 TLC: resetStep resets a resource record without evidence', ['--invariant=leavesUnknownOnlyOnFailure', '--step=resetStep'], { expect: 'violation', timeout: 600000 }) ] },
}

// --- running ---------------------------------------------------------------
class Slow extends Error {}
// quint starts TLC as a child Java process. A timeout kills only quint, and the
// Java process would keep running on all cores. Each run therefore carries a
// unique environment variable, which its children inherit; after a timeout every
// process with that variable is killed. (Ctrl+C still reaches all of them, because
// they stay in the terminal's process group.)
let runNo = 0
function killTagged(tag) {
  let pids
  try { pids = fs.readdirSync('/proc').filter(d => /^\d+$/.test(d)) } catch { return }
  for (const pid of pids) {
    try {
      if (fs.readFileSync(`/proc/${pid}/environ`, 'latin1').split('\0').includes(tag)) process.kill(Number(pid), 'SIGKILL')
    } catch {}
  }
}
const quint = (argv, cwd, timeout = 180000) => {
  const tag = `QUINT_CHECK_RUN=${process.pid}-${++runNo}`
  const env = { ...process.env, QUINT_CHECK_RUN: tag.split('=')[1] }
  const r = spawnSync('quint', argv, { cwd, timeout, env, encoding: 'utf8', input: '' })
  const timedOut = r.error?.code === 'ETIMEDOUT'
  if (timedOut) killTagged(tag)
  if (timedOut && argv[0] !== 'verify') throw new Slow()
  if (r.error?.code === 'ENOENT') { console.error('quint is not on your PATH'); process.exit(2) }
  return { code: r.status, timedOut, out: (r.stdout ?? '') + (r.stderr ?? '') }
}
// Failure explanations: say what the checker ran, in the reader's terms, then the essential output.
const ind = (t, n = 6) => t.split('\n').map(l => ' '.repeat(n) + l).join('\n')
// A quint run trace without the checker's module names and without the summary lines.
const trace = out => out.split('\n')
  .filter(l => /^\s*(\[State \d+\]|An example execution)/.test(l) || /^\s{2,}\S/.test(l) && !/❌|✅|observed in|Use --|Further debug|You may increase/.test(l))
  .map(l => l.replace(/\bgrader::/g, '')).slice(0, 30).map(l => '      ' + l.trimEnd()).join('\n')
const patched = c => Object.entries(c.patch ?? {}).map(([f, [a, b]]) => `The checker first changes, in ${f},\n${ind(a, 2)}\ninto\n${ind(b, 2)}\n`).join('')
const stepText = c => {
  if (!c.step || c.step === 'step') return 'random traces of your init and step'
  const own = c.code && new RegExp(`action\\s+${c.step}\\b`).test(c.code)
  if (own) return `random traces of a test step of the checker (it sets the variables directly, so the definition is tested in states your step may never reach):\n${ind(c.code, 2)}`
  if (/[^\w]/.test(c.step)) return `random traces with this test step of the checker in place of your step (it may jump to states your actions never reach: the check is about what your definition says):\n${ind(c.step, 2)}`
  return `random traces with --step=${c.step}${c.code ? `, using the checker's definitions\n${ind(c.code, 2)}` : ''}`
}
const why = (c, ...lines) => ind(patched(c) + lines.filter(Boolean).join('\n'))
// Quint's own error, said in the reader's terms; the raw line follows for reference.
const reason = out => {
  const tr = [
    [/QNT508|Cannot continue to "expect"/, 'The test ran, but in the state it reached the expectation after .expect(...) is false.'],
    [/QNT513|highlighted expression evaluated to false/, 'An action in the test was not possible at that point, or an action marked .fail() was still possible.'],
    [/typechecking failed|QNT000|QNT404/, 'The test does not typecheck against your file: a name, a parameter or a type differs from what the exercise asks for.'],
    [/QNT500|Runtime error/, 'Running your model stopped with a runtime error: an expression has no value in some state (often a field or variable that init leaves unset).'],
    [/parsing failed/, 'Your file does not parse.'] ]
  const t = tr.find(([re]) => re.test(out))
  const first = out.split('\n').find(l => /Error \[QNT\d+\]|error: \[QNT/.test(l))?.trim().replace(/^Error /, '')
  return [t ? t[1] : 'Quint says:', first && ('Quint: ' + first)].filter(Boolean).join('\n')
}
const clean = s => s.split('\n').filter(l => l.trim() && !/Use --|Further debug|You may increase/.test(l)).slice(0, 12).map(l => '      ' + l).join('\n')

const checked = new Map()   // typecheck each version of a file only once
let javaOk
function needJava() {
  if (javaOk === undefined) {
    const r = spawnSync('java', ['-version'], { encoding: 'utf8' })
    javaOk = Number((r.stderr ?? '').match(/version "(\d+)/)?.[1] ?? 0) >= 21
  }
  return javaOk
}

function runCheck(ex, c) {
  const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'quint-check-'))
  try {
    const src = path.join(root, base, path.dirname(ex.file))
    fs.cpSync(src, dir, { recursive: true })
    const file = path.basename(ex.file), mod = c.main ?? ex.main ?? file.replace('.qnt', '')
    for (const [f, [from, to]] of Object.entries(c.patch ?? {})) {
      const p = path.join(dir, f), text = fs.readFileSync(p, 'utf8')
      if (!text.includes(from)) return { ok: false, why: `      This check changes a line of ${f} to test your work, and it looks for this text,\n      which is no longer in the file (restore it as the starter had it):\n${ind(from, 8)}` }
      fs.writeFileSync(p, text.replace(from, to))
    }
    const version = ex.file + JSON.stringify(c.patch ?? '')
    if (!checked.has(version)) checked.set(version, quint(['typecheck', file], dir))
    const tc = checked.get(version)
    if (tc.code !== 0) return { ok: false, why: (c.patch ? why(c, 'With this change the file does not typecheck. Quint says:') + '\n' : '      Your file does not typecheck. Quint says:\n') + clean(tc.out), fatal: true }

    const step = c.step ?? 'step'
    const inline = /[^\w]/.test(step)
    const grader = code => fs.writeFileSync(path.join(dir, 'grader.qnt'),
      `module grader {\n ${c.imports ?? `import ${mod}.* from "./${mod === file.replace('.qnt', '') ? mod : file.replace('.qnt', '')}"`}\n ${code ?? ''}\n ${inline ? `action gradeStep = ${step}` : ''}\n}\n`)
    const stepFlag = `--step=${inline ? 'gradeStep' : step}`, initFlag = `--init=${c.init ?? 'init'}`

    if (c.kind === 'test') {
      grader(c.code)
      const r = quint(['test', 'grader.qnt', '--main=grader', '--match=^[a-z]Test$'], dir)
      return { ok: r.code === 0, why: why(c, 'The checker runs this test against your file:', ind(c.code.trim().replace(/\n\s*/g, '\n'), 2), reason(r.out)) }
    }
    if (c.kind === 'own') {
      for (const n of c.names ?? [])
        if (!new RegExp(`run\\s+${n}\\b`).test(fs.readFileSync(path.join(dir, file), 'utf8'))) return { ok: false, why: `      Your file has no test named ${n} (a line \`run ${n} = ...\`).` }
      const r = quint(['test', file, `--main=${mod}`], dir)
      const pass = r.code === 0
      return c.expect === 'fail' ? { ok: !pass, why: why(c, 'All your tests still pass on the model with this change, so none of them notices it.', `Run: quint test ${file} after making the same change by hand, then undo it.`) } : { ok: pass, why: '      quint test reports:\n' + clean(r.out) }
    }
    if (c.kind === 'run' || c.kind === 'reach') {
      grader(c.code)
      const prop = c.kind === 'run' ? [`--invariant=${c.expr}`] : ['--no-invariant', `--observation=${c.expr}`]
      const r = quint(['run', 'grader.qnt', '--main=grader', initFlag, stepFlag, `--max-steps=${c.steps ?? 25}`, ...prop], dir)
      const ran = /\[(ok|violation|warning|not observed|observed)\]/.test(r.out)
      if (!ran) return { ok: false, why: why(c, `The checker could not run ${stepText(c)}`, reason(r.out)) + '\n' + trace(r.out) }
      if (c.kind === 'reach') return { ok: r.code === 0, why: why(c, `The checker ran ${stepText(c)}`, `and no trace reached a state where this holds:`, ind(c.expr, 2), 'Is the action that leads there part of step, and enabled?') }
      const violated = r.out.includes('[violation]')
      if (c.expect === 'violation') return { ok: violated, why: why(c, `The checker ran ${stepText(c)}`, 'and this stayed true in every state, but it should become false:', ind(c.expr, 2)) }
      return { ok: !violated, why: why(c, `The checker ran ${stepText(c)}`, 'and this became false in the last state of the trace below:', ind(c.expr, 2)) + '\n' + trace(r.out) }
    }
    if (c.kind === 'tlc') {
      if (!needJava()) return { skip: true }
      const r = quint(['verify', file, `--main=${mod}`, '--backend=tlc', ...c.flags], dir, c.timeout ?? 180000)
      const cmd = `The checker runs: quint verify ${ex.file.replace(/.*\//, '')}${(c.main ?? ex.main) ? ` --main=${mod}` : ''} --backend=tlc ${c.flags.map(f => /[\s()]/.test(f) ? f.replace('=', "='") + "'" : f).join(' ')}`.trimEnd()
      if (r.timedOut) return { ok: false, why: why(c, cmd, 'TLC did not finish in time. Is the state space finite?') }
      const violated = r.out.includes('[violation]')
      if (c.expect === 'violation') return { ok: violated, why: why(c, cmd, 'TLC found no violation, but there should be one.') }
      return { ok: r.code === 0, why: why(c, cmd, 'TLC reports:') + '\n' + r.out.split('\n').filter(l => /rror|State \d|violat|eadlock|Stutter/.test(l)).slice(0, 14).map(l => '      ' + l).join('\n') }
    }
  } catch (e) {
    if (e instanceof Slow) return { ok: false, why: '      Quint took longer than 3 minutes. This says nothing about your answer: try again when the machine is less busy.' }
    throw e
  } finally { fs.rmSync(dir, { recursive: true, force: true }) }
}

const ids = Object.keys(X).filter(id => want === 'all' || id === want || id.startsWith(want + '.'))
if (!want || !ids.length) {
  console.log('Usage: ./check <exercise>   e.g. ./check 2.1, ./check 2, ./check all\n\nExercises: ' + Object.keys(X).join('  '))
  process.exit(want ? 2 : 0)
}
let failed = 0, skipped = 0
for (const id of ids) {
  const ex = X[id]
  console.log(`\n${id}  ${base}/${ex.file}`)
  let entryFailed = false
  for (const c of ex.checks) {
    // A TLC run on an unfinished model can run until the timeout (an invariant that is still
    // `true` on an infinite model): such checks run only once the checks above pass.
    if (c.afterPass && entryFailed) { failed++; console.log(`  ✗ ${c.name}\n      Not run yet: make the checks above pass first.`); continue }
    const r = runCheck(ex, c)
    if (r.skip) { skipped++; console.log(`  - ${c.name} (skipped: needs Java 21, see lesson 14)`); continue }
    console.log(`  ${r.ok ? '✓' : '✗'} ${c.name}`)
    if (!r.ok) { failed++; entryFailed = true; if (r.why) console.log(r.why); if (r.fatal) break }
  }
}
console.log(failed ? `\n${failed} check(s) not passing yet.` : skipped ? `\nEverything that ran passes; ${skipped} skipped.` : '\nAll checks pass.')
process.exit(failed ? 1 : 0)
