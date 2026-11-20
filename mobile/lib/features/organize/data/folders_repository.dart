import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';
import '../domain/folder.dart';
import '../../guest/data/guest_providers.dart';

class FoldersRepository {
  FoldersRepository(this._dio);

  final Dio _dio;

  Future<List<Folder>> list() => _call(() async {
    final response = await _dio.get<List<dynamic>>('/api/v1/folders');
    return response.data!.map((folder) => Folder.fromJson(folder as Map<String, dynamic>)).toList();
  });

  Future<Folder> create(String name) => _call(() async {
    final response = await _dio.post<Map<String, dynamic>>('/api/v1/folders', data: {'name': name});
    return Folder.fromJson(response.data!);
  });

  /// The API replaces the whole folder, so the color is sent back unchanged.
  Future<Folder> rename(Folder folder, String name) => _call(() async {
    final response = await _dio.put<Map<String, dynamic>>(
      '/api/v1/folders/${folder.id}',
      data: {'name': name, 'color': folder.color},
    );
    return Folder.fromJson(response.data!);
  });

  Future<void> delete(String id) => _call(() => _dio.delete<void>('/api/v1/folders/$id'));

  Future<T> _call<T>(Future<T> Function() request) async {
    try {
      return await request();
    } on DioException catch (e) {
      throw ApiException.from(e);
    }
  }
}

final accountFoldersRepositoryProvider = Provider<FoldersRepository>(
  (ref) => FoldersRepository(ref.watch(dioProvider)),
);

/// The account's folders, or a guest's on the device.
final foldersRepositoryProvider = Provider<FoldersRepository>(
  (ref) => ref.watch(isGuestProvider)
      ? ref.watch(localFoldersRepositoryProvider)
      : ref.watch(accountFoldersRepositoryProvider),
);
