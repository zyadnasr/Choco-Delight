import '../../../core/network/api_client.dart';

class LoyaltySummary {
  const LoyaltySummary({
    required this.totalSpent,
    required this.points,
    required this.target,
    required this.pointsPerUnit,
    required this.rewardLabel,
    required this.rewardDiscountPercent,
    required this.freeDeliveryEnabled,
    required this.memberOffersLabel,
  });

  factory LoyaltySummary.fromJson(Map<String, dynamic> json) => LoyaltySummary(
    totalSpent: (json['totalSpent'] as num?)?.toInt() ?? 0,
    points: (json['points'] as num?)?.toInt() ?? 0,
    target: (json['target'] as num?)?.toInt() ?? 0,
    pointsPerUnit: (json['pointsPerUnit'] as num?)?.toInt() ?? 1,
    rewardLabel: json['rewardLabel'] as String? ?? '',
    rewardDiscountPercent:
        (json['rewardDiscountPercent'] as num?)?.toInt() ?? 0,
    freeDeliveryEnabled: json['freeDeliveryEnabled'] as bool? ?? false,
    memberOffersLabel: json['memberOffersLabel'] as String? ?? '',
  );

  final int totalSpent;
  final int points;
  final int target;
  final int pointsPerUnit;
  final String rewardLabel;
  final int rewardDiscountPercent;
  final bool freeDeliveryEnabled;
  final String memberOffersLabel;
}

class LoyaltyService {
  LoyaltyService({ApiClient? client}) : _client = client ?? ApiClient();

  final ApiClient _client;

  Future<LoyaltySummary> fetchSummary(String token) async {
    final json = await _client.getJson('/me/loyalty', token: token);
    return LoyaltySummary.fromJson(json as Map<String, dynamic>);
  }

  Future<Map<String, dynamic>> redeem(String token) async {
    final json = await _client.postJson('/me/loyalty/redeem', {}, token: token);
    return Map<String, dynamic>.from(json as Map);
  }
}
