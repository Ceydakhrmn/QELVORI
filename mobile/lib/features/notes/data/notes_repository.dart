import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';
import '../domain/note.dart';
import '../domain/notes_view.dart';

class NotesRepository {
  NotesRepository(this._dio);

  final Dio _dio;

  /// The most recently edited notes in [view].
  Future<List<Note>> list({NotesView view = NotesView.all, int size = 100}) => _call(() async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/api/v1/notes',
      queryParameters: {...view.query, 'size': size, 'sort': 'updatedAt,desc'},
    );
    return _notes(response.data!);
  });

  /// Notes in the trash, most recently deleted first.
  Future<List<Note>> listTrash({int size = 100}) => _call(() async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/api/v1/notes/trash',
      queryParameters: {'size': size, 'sort': 'deletedAt,desc'},
    );
    return _notes(response.data!);
  });

  Future<Note> get(String id) => _call(() async {
    final response = await _dio.get<Map<String, dynamic>>('/api/v1/notes/$id');
    return Note.fromJson(response.data!);
  });

  Future<Note> create({
    required String title,
    required String content,
    String? folderId,
    List<String> tagIds = const [],
  }) => _call(() async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/api/v1/notes',
      data: {'title': title, 'content': content, 'folderId': folderId, 'tagIds': tagIds},
    );
    return Note.fromJson(response.data!);
  });

  /// The API replaces the whole note, so the folder and tags are always sent.
  Future<Note> update(
    String id, {
    required String title,
    required String content,
    required String? folderId,
    required List<String> tagIds,
  }) => _call(() async {
    final response = await _dio.put<Map<String, dynamic>>(
      '/api/v1/notes/$id',
      data: {'title': title, 'content': content, 'folderId': folderId, 'tagIds': tagIds},
    );
    return Note.fromJson(response.data!);
  });

  Future<Note> setFavorite(String id, bool favorite) => _call(() async {
    final response = await _dio.patch<Map<String, dynamic>>('/api/v1/notes/$id/favorite', data: {'favorite': favorite});
    return Note.fromJson(response.data!);
  });

  Future<Note> setArchived(String id, bool archived) => _call(() async {
    final response = await _dio.patch<Map<String, dynamic>>('/api/v1/notes/$id/archive', data: {'archived': archived});
    return Note.fromJson(response.data!);
  });

  Future<void> moveToTrash(String id) => _call(() => _dio.delete<void>('/api/v1/notes/$id'));

  Future<Note> restore(String id) => _call(() async {
    final response = await _dio.post<Map<String, dynamic>>('/api/v1/notes/trash/$id/restore');
    return Note.fromJson(response.data!);
  });

  Future<void> deleteForever(String id) => _call(() => _dio.delete<void>('/api/v1/notes/trash/$id'));

  Future<void> emptyTrash() => _call(() => _dio.delete<void>('/api/v1/notes/trash'));

  List<Note> _notes(Map<String, dynamic> page) =>
      (page['content'] as List).map((note) => Note.fromJson(note as Map<String, dynamic>)).toList();

  Future<T> _call<T>(Future<T> Function() request) async {
    try {
      return await request();
    } on DioException catch (e) {
      throw ApiException.from(e);
    }
  }
}

final notesRepositoryProvider = Provider<NotesRepository>((ref) => NotesRepository(ref.watch(dioProvider)));
