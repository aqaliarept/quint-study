// Exercise 4.1: write three scenarios. Run: ./check 4.1
// The checker also runs your tests against broken versions of gateway.qnt. They must fail there.
module gatewayTest {
  import gateway.* from "./gateway"

  // serviceReserves, providerCreates, serviceReadsSuccess. Expect phase Created and created == 1.
  run happyPathTest =
    init.then(serviceReserves).then(providerCreates).then(serviceReadsSuccess)
      .expect(phase == Created and created == 1)

  // The timeout fires first, then the provider creates the resource.
  // Expect phase Unknown and created == 1.
  run lateEffectTest =
    init.then(serviceReserves).then(timeoutFires).then(providerCreates)
      .expect(phase == Unknown and created == 1)

  // After a timeout, a second serviceReserves must be impossible. End with .fail()
  run noRetryTest = init.then(serviceReserves).then(timeoutFires).then(serviceReserves.fail())
}
