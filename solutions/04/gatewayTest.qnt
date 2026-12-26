// Exercise 4.1: write three scenarios. Run: ./check 4.1
// The checker also runs your tests against broken versions of gateway.qnt. They must fail there.
module gatewayTest {
  import gateway.* from "./gateway"

  // reserve, apiCreate, confirm. Expect phase Created and created == 1.
  run happyPathTest =
    init.then(reserve).then(apiCreate).then(confirm)
      .expect(phase == Created and created == 1)

  // The timeout fires first, then the provider creates the resource.
  // Expect phase Unknown and created == 1.
  run lateEffectTest =
    init.then(reserve).then(timeout).then(apiCreate)
      .expect(phase == Unknown and created == 1)

  // After a timeout, a second reserve must be impossible. End with .fail()
  run noRetryTest = init.then(reserve).then(timeout).then(reserve.fail())
}
