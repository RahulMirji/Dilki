import 'package:dilki_mobile/core/network/json.dart';
import 'package:dio/dio.dart';

/// Missing support on an older backend preserves the existing free-test path.
/// A paid backend still rejects a start without its current pricing version.
Future<Json?> paidPricing(Dio dio, {String? mode, String? accountId}) async {
  try {
    final response = await dio.get<Object?>(
      '/wallet/pricing',
      queryParameters: mode == null ? null : {'mode': mode},
      options: Options(extra: {'expectedAccountId': ?accountId}),
    );
    final data = Json.of(response.data);
    return data.raw['enabled'] == true ? data : null;
  } on Object {
    return null;
  }
}
