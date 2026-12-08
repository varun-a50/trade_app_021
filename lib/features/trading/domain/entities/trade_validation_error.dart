import '../../../../core/value_objects/money.dart';
import 'order_record.dart';

/// Result of validating an order ticket form before or at submission.
class OrderValidationResult {
  const OrderValidationResult._({
    required this.isValid,
    this.quantity,
    this.projectedValue,
    this.errorMessage,
  });

  const OrderValidationResult.valid({
    required int quantity,
    required Money projectedValue,
  }) : this._(
          isValid: true,
          quantity: quantity,
          projectedValue: projectedValue,
        );

  const OrderValidationResult.invalid(String message)
      : this._(
          isValid: false,
          errorMessage: message,
        );

  final bool isValid;
  final int? quantity;
  final Money? projectedValue;
  final String? errorMessage;
}

/// Outcome returned after attempting to submit a simulated market order.
class PlaceOrderOutcome {
  const PlaceOrderOutcome.success(this.order)
      : isSuccess = true,
        errorMessage = null;

  const PlaceOrderOutcome.failure(this.errorMessage)
      : isSuccess = false,
        order = null;

  final bool isSuccess;
  final OrderRecord? order;
  final String? errorMessage;
}
