// Exercise 4.1: write three scenarios. Run: ./check 4.1
// The checker also runs your tests against broken versions of gateway.qnt. They must fail there.
module gatewayTest {
  import gateway.* from "./gateway"

  // reserve, apiCreate, confirm. Expect phase Created and created == 1.
//S
  run happyPathTest =
    init.then(reserve).then(apiCreate).then(confirm)
      .expect(phase == Created and created == 1)
//T
  run happyPathTest = init // TODO
//E

  // The timeout fires first, then the provider creates the resource.
  // Expect phase Unknown and created == 1.
//S
  run lateEffectTest =
    init.then(reserve).then(timeout).then(apiCreate)
      .expect(phase == Unknown and created == 1)
//T
  run lateEffectTest = init // TODO
//E

  // After a timeout, a second reserve must be impossible. End with .fail()
//S
  run noRetryTest = init.then(reserve).then(timeout).then(reserve.fail())
//T
  run noRetryTest = init // TODO
//E
}
