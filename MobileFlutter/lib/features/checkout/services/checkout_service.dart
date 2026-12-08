import '../../../core/network/api_client.dart';

class CheckoutConfig {
  const CheckoutConfig({
    required this.deliveryFee,
    required this.freeDeliveryThreshold,
    required this.paymentMethods,
  });

  factory CheckoutConfig.fromJson(Map<String, dynamic> json) => CheckoutConfig(
    deliveryFee: (json['deliveryFee'] as num?)?.toInt() ?? 0,
    freeDeliveryThreshold:
        (json['freeDeliveryThreshold'] as num?)?.toInt() ?? 0,
    paymentMethods: (json['paymentMethods'] as List<dynamic>? ?? [])
        .whereType<Map<String, dynamic>>()
        .map((method) => method['label'] as String? ?? '')
        .where((label) => label.isNotEmpty)
        .toList(),
  );

  final int deliveryFee;
  final int freeDeliveryThreshold;
  final List<String> paymentMethods;
}

class CouponResult {
  const CouponResult({required this.code, required this.discountAmount});

  factory CouponResult.fromJson(Map<String, dynamic> json) => CouponResult(
    code: json['code'] as String? ?? '',
    discountAmount: (json['discountAmount'] as num?)?.toInt() ?? 0,
  );

  final String code;
  final int discountAmount;
}

class CheckoutService {
  CheckoutService({ApiClient? client}) : _client = client ?? ApiClient();

  final ApiClient _client;

  Future<CheckoutConfig> fetchConfig() async {
    final json = await _client.getJson('/checkout/config');
    return CheckoutConfig.fromJson(json as Map<String, dynamic>);
  }

  Future<CouponResult> applyCoupon(String code, int subtotal) async {
    final json = await _client.postJson('/checkout/coupon', {
      'code': code,
      'subtotal': subtotal,
    });
    return CouponResult.fromJson(json as Map<String, dynamic>);
  }
}
