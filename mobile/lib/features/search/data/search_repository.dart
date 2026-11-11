import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';
import '../domain/search_hit.dart';

class SearchRepository {
  SearchRepository(this._dio);

  final Dio _dio;

  /// Notes matching [query], best matches first.
  Future<List<SearchHit>> search(String query, {int size = 50}) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        '/api/v1/search',
        queryParameters: {'q': query, 'size': size},
      );
      return (response.data!['content'] as List).map((hit) => SearchHit.fromJson(hit as Map<String, dynamic>)).toList();
    } on DioException catch (e) {
      throw ApiException.from(e);
    }
  }
}

final searchRepositoryProvider = Provider<SearchRepository>((ref) => SearchRepository(ref.watch(dioProvider)));
