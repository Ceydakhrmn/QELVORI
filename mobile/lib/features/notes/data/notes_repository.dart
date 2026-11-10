import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';
import '../domain/note.dart';

class NotesRepository {
  NotesRepository(this._dio);

  final Dio _dio;

  /// The most recently edited active notes.
  Future<List<Note>> list({int size = 100}) => _call(() async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/api/v1/notes',
      queryParameters: {'size': size, 'sort': 'updatedAt,desc'},
    );
    return (response.data!['content'] as List).map((note) => Note.fromJson(note as Map<String, dynamic>)).toList();
  });

  Future<Note> get(String id) => _call(() async {
    final response = await _dio.get<Map<String, dynamic>>('/api/v1/notes/$id');
    return Note.fromJson(response.data!);
  });

  Future<Note> create({required String title, required String content}) => _call(() async {
    final response = await _dio.post<Map<String, dynamic>>('/api/v1/notes', data: {'title': title, 'content': content});
    return Note.fromJson(response.data!);
  });

  /// The API replaces the whole note, so the folder and tags are sent back unchanged.
  Future<Note> update(Note original, {required String title, required String content}) => _call(() async {
    final response = await _dio.put<Map<String, dynamic>>(
      '/api/v1/notes/${original.id}',
      data: {
        'title': title,
        'content': content,
        'folderId': original.folderId,
        'tagIds': original.tags.map((tag) => tag.id).toList(),
      },
    );
    return Note.fromJson(response.data!);
  });

  Future<Note> setFavorite(String id, bool favorite) => _call(() async {
    final response = await _dio.patch<Map<String, dynamic>>('/api/v1/notes/$id/favorite', data: {'favorite': favorite});
    return Note.fromJson(response.data!);
  });

  Future<void> moveToTrash(String id) => _call(() => _dio.delete<void>('/api/v1/notes/$id'));

  Future<Note> restore(String id) => _call(() async {
    final response = await _dio.post<Map<String, dynamic>>('/api/v1/notes/trash/$id/restore');
    return Note.fromJson(response.data!);
  });

  Future<T> _call<T>(Future<T> Function() request) async {
    try {
      return await request();
    } on DioException catch (e) {
      throw ApiException.from(e);
    }
  }
}

final notesRepositoryProvider = Provider<NotesRepository>((ref) => NotesRepository(ref.watch(dioProvider)));
