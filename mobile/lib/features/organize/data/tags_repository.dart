import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';
import '../../notes/domain/note.dart';
import '../../guest/data/guest_providers.dart';

class TagsRepository {
  TagsRepository(this._dio);

  final Dio _dio;

  Future<List<NoteTag>> list() => _call(() async {
    final response = await _dio.get<List<dynamic>>('/api/v1/tags');
    return response.data!.map((tag) => NoteTag.fromJson(tag as Map<String, dynamic>)).toList();
  });

  Future<NoteTag> create(String name) => _call(() async {
    final response = await _dio.post<Map<String, dynamic>>('/api/v1/tags', data: {'name': name});
    return NoteTag.fromJson(response.data!);
  });

  Future<NoteTag> rename(String id, String name) => _call(() async {
    final response = await _dio.put<Map<String, dynamic>>('/api/v1/tags/$id', data: {'name': name});
    return NoteTag.fromJson(response.data!);
  });

  Future<void> delete(String id) => _call(() => _dio.delete<void>('/api/v1/tags/$id'));

  Future<T> _call<T>(Future<T> Function() request) async {
    try {
      return await request();
    } on DioException catch (e) {
      throw ApiException.from(e);
    }
  }
}

final accountTagsRepositoryProvider = Provider<TagsRepository>((ref) => TagsRepository(ref.watch(dioProvider)));

/// The account's tags, or a guest's on the device.
final tagsRepositoryProvider = Provider<TagsRepository>(
  (ref) =>
      ref.watch(isGuestProvider) ? ref.watch(localTagsRepositoryProvider) : ref.watch(accountTagsRepositoryProvider),
);
