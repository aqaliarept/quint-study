// Exercise 4.1: write three scenarios. Run: ./check 4.1
// The checker also runs your tests against broken versions of request.qnt. They must fail there.
module requestTest {
  import request.* from "./request"

  // serviceReserves, providerCreates, serviceReadsSuccess. Expect phase Created and created == 1.
//S
  run happyPathTest =
    init.then(serviceReserves).then(providerCreates).then(serviceReadsSuccess)
      .expect(phase == Created and created == 1)
//T
//~  run happyPathTest = init // TODO
//E

  // The timeout fires first, then the provider creates the resource.
  // Expect phase Unknown and created == 1.
//S
  run lateEffectTest =
    init.then(serviceReserves).then(timeoutFires).then(providerCreates)
      .expect(phase == Unknown and created == 1)
//T
//~  run lateEffectTest = init // TODO
//E

  // After a timeout, a second serviceReserves must be impossible. End with .fail()
//S
  run noRetryTest = init.then(serviceReserves).then(timeoutFires).then(serviceReserves.fail())
//T
//~  run noRetryTest = init // TODO
//E
}
