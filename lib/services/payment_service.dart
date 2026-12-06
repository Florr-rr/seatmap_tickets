/// Simulated payment, standing in for a mobile-money or card provider.
///
/// Swap the body of [charge] for the real provider call later. Everything
/// else in the app only cares about "did the money arrive: yes or no".
class PaymentService {
  /// Pretends to wait for the customer to approve on their phone.
  Future<bool> charge({
    required int amount,
    required String method,
  }) async {
    await Future<void>.delayed(const Duration(seconds: 2));
    return true;
  }
}
