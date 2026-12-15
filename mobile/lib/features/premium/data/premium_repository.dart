import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';

/// Where the user opened the Premium screen from; the server counts which one brings more interest.
enum PremiumSource {
  profile('profile'),
  dailyLimit('daily_limit');

  const PremiumSource(this.apiName);

  final String apiName;

  static PremiumSource? fromApiName(String? name) {
    for (final source in values) {
      if (source.apiName == name) {
        return source;
      }
    }
    return null;
  }
}

/// The Premium waiting list. Nothing is sold yet; an account can join to be told when Premium launches.
class PremiumRepository {
  PremiumRepository(this._dio);

  final Dio _dio;

  /// Whether the user is on the list.
  Future<bool> interested() async {
    try {
      final response = await _dio.get<Map<String, dynamic>>('/api/v1/premium');
      return response.data?['interested'] == true;
    } catch (e) {
      throw ApiException.from(e);
    }
  }

  Future<void> join(PremiumSource? source) async {
    try {
      await _dio.post<Map<String, dynamic>>('/api/v1/premium/interest', data: {'source': ?source?.apiName});
    } catch (e) {
      throw ApiException.from(e);
    }
  }

  Future<void> leave() async {
    try {
      await _dio.delete<void>('/api/v1/premium/interest');
    } catch (e) {
      throw ApiException.from(e);
    }
  }
}

final premiumRepositoryProvider = Provider<PremiumRepository>((ref) => PremiumRepository(ref.watch(dioProvider)));
