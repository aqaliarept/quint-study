// Exercise 4.1: write three scenarios. Run: ./check 4.1
// The checker also runs your tests against broken versions of gateway.qnt. They must fail there.
module gatewayTest {
  import gateway.* from "./gateway"

  // serviceReserves, providerCreates, serviceReadsSuccess. Expect phase Created and created == 1.
  run happyPathTest = init // TODO

  // The timeout fires first, then the provider creates the resource.
  // Expect phase Unknown and created == 1.
  run lateEffectTest = init // TODO

  // After a timeout, a second serviceReserves must be impossible. End with .fail()
  run noRetryTest = init // TODO
}
