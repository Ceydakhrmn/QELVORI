import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';
import '../../guest/data/guest_providers.dart';
import '../../notes/domain/note.dart';
import '../../organize/domain/folder.dart';
import '../domain/ghost_note.dart';

/// Ghost notes of a folder: list them, scan for new ones, turn one into a draft note, or dismiss it.
abstract class GhostRepository {
  /// The folder's open ghosts; no AI request.
  Future<GhostList> list(Folder folder);

  /// Looks for the topics the folder's notes never cover; one AI request.
  Future<GhostList> scan(Folder folder);

  /// Writes a draft note for [ghost] in [folder] from the [answers]; one AI request.
  Future<Note> draft(Folder folder, GhostNote ghost, List<String> answers);

  /// "Not relevant": the ghost goes and its topic is not suggested for the folder again.
  Future<void> dismiss(Folder folder, GhostNote ghost);
}

/// A signed-in user's ghosts, kept on the server.
class ApiGhostRepository implements GhostRepository {
  ApiGhostRepository(this._dio);

  final Dio _dio;

  Future<T> _call<T>(Future<T> Function() call) async {
    try {
      return await call();
    } on DioException catch (e) {
      throw ApiException.from(e);
    }
  }

  @override
  Future<GhostList> list(Folder folder) => _call(() async {
    final response = await _dio.get<Map<String, dynamic>>('/api/v1/folders/${folder.id}/ghosts');
    return GhostList.fromJson(response.data!);
  });

  @override
  Future<GhostList> scan(Folder folder) => _call(() async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/api/v1/ai/folders/${folder.id}/gaps',
      options: Options(receiveTimeout: ghostTimeout),
    );
    return GhostList.fromJson(response.data!);
  });

  @override
  Future<Note> draft(Folder folder, GhostNote ghost, List<String> answers) => _call(() async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/api/v1/ai/ghosts/${ghost.id}/draft',
      options: Options(receiveTimeout: ghostTimeout),
      data: {'answers': answers.map((a) => a.trim()).toList()},
    );
    return Note.fromJson(response.data!);
  });

  @override
  Future<void> dismiss(Folder folder, GhostNote ghost) =>
      _call(() => _dio.delete<void>('/api/v1/folders/${folder.id}/ghosts/${ghost.id}'));
}

/// The server for an account, the device for a guest.
final ghostRepositoryProvider = Provider<GhostRepository>(
  (ref) =>
      ref.watch(isGuestProvider) ? ref.watch(guestGhostRepositoryProvider) : ApiGhostRepository(ref.watch(dioProvider)),
);
