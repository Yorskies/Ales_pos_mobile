import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mobile_pos/core/network/api_exception.dart';
import 'package:mobile_pos/features/auth/auth_provider.dart';
import 'package:mobile_pos/features/daily_recap/daily_recap_models.dart';

final dailyRecapProvider =
    FutureProvider.autoDispose.family<DailyRecapData, String>((ref, date) async {
  final client = ref.watch(apiClientProvider);
  final res = await client.getJson(
    '/reports/daily-recap',
    queryParameters: {'date': date},
  );
  final data = res['data'];
  if (data is! Map) {
    throw const ApiException(message: 'Data rekap harian tidak valid.');
  }
  return DailyRecapData.fromJson(Map<String, dynamic>.from(data));
});
