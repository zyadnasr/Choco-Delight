import '../../../core/network/api_client.dart';

class OrderResult {
  const OrderResult({required this.orderNo, required this.total});

  factory OrderResult.fromJson(Map<String, dynamic> json) => OrderResult(
    orderNo: json['orderNo'] as String? ?? '',
    total: (json['total'] as num?)?.toInt() ?? 0,
  );

  final String orderNo;
  final int total;
}

class OrderDetails {
  const OrderDetails({
    required this.orderNo,
    required this.status,
    required this.address,
    required this.total,
    required this.items,
  });

  factory OrderDetails.fromJson(Map<String, dynamic> json) => OrderDetails(
    orderNo: json['orderNo'] as String? ?? '',
    status: json['status'] as String? ?? 'PENDING',
    address: json['address'] as String? ?? '',
    total: (json['total'] as num?)?.toInt() ?? 0,
    items: (json['items'] as List<dynamic>? ?? [])
        .whereType<Map<String, dynamic>>()
        .map(
          (item) => OrderLine(
            title:
                (item['product'] as Map<String, dynamic>?)?['title']
                    as String? ??
                'Product',
            quantity: (item['quantity'] as num?)?.toInt() ?? 0,
            unitPrice: (item['unitPrice'] as num?)?.toInt() ?? 0,
          ),
        )
        .toList(),
  );

  final String orderNo;
  final String status;
  final String address;
  final int total;
  final List<OrderLine> items;
}

class OrderLine {
  const OrderLine({
    required this.title,
    required this.quantity,
    required this.unitPrice,
  });

  final String title;
  final int quantity;
  final int unitPrice;
}

class OrderService {
  OrderService({ApiClient? client}) : _client = client ?? ApiClient();

  final ApiClient _client;

  Future<List<OrderDetails>> fetchOrders(String token) async {
    final json = await _client.getJson('/orders', token: token);
    return (json as List<dynamic>)
        .whereType<Map<String, dynamic>>()
        .map(OrderDetails.fromJson)
        .toList();
  }

  Future<OrderResult> placeOrder({
    required String address,
    required List<CartItemPayload> items,
    String? couponCode,
    String? token,
  }) async {
    final json = await _client.postJson('/orders', {
      'address': address,
      'paymentMethod': 'CASH_ON_DELIVERY',
      if (couponCode != null && couponCode.isNotEmpty) 'couponCode': couponCode,
      'items': items.map((item) => item.toJson()).toList(),
    }, token: token);
    return OrderResult.fromJson(json as Map<String, dynamic>);
  }
}

class CartItemPayload {
  const CartItemPayload({required this.productId, required this.quantity});

  final String productId;
  final int quantity;

  Map<String, dynamic> toJson() => {
    'productId': productId,
    'quantity': quantity,
  };
}
