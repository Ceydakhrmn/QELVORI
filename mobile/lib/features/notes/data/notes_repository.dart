import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';
import '../../guest/data/guest_providers.dart';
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

  /// How many notes [view] holds, without loading them.
  Future<int> count(NotesView view) => _call(() async {
    final response = await _dio.get<Map<String, dynamic>>('/api/v1/notes', queryParameters: {...view.query, 'size': 1});
    return (response.data!['totalElements'] as num).toInt();
  });

  /// When each note in [view] created on or after [since] was created, newest first.
  Future<List<DateTime>> createdSince(DateTime since, {NotesView view = NotesView.all}) => _call(() async {
    final dates = <DateTime>[];
    for (var page = 0; ; page++) {
      final response = await _dio.get<Map<String, dynamic>>(
        '/api/v1/notes',
        queryParameters: {...view.query, 'page': page, 'size': 100, 'sort': 'createdAt,desc'},
      );
      final notes = _notes(response.data!);
      for (final note in notes) {
        if (note.createdAt.isBefore(since)) {
          return dates;
        }
        dates.add(note.createdAt);
      }
      if (response.data!['last'] == true || notes.isEmpty) {
        return dates;
      }
    }
  });

  Future<Note> get(String id) => _call(() async {
    final response = await _dio.get<Map<String, dynamic>>('/api/v1/notes/$id');
    return Note.fromJson(response.data!);
  });

  /// [createdAt] and [updatedAt] are for a note written before it reached the server (a guest's note moving
  /// into the account), so it keeps its dates; otherwise the server stamps it with now.
  Future<Note> create({
    required String title,
    required String content,
    String? folderId,
    List<String> tagIds = const [],
    DateTime? createdAt,
    DateTime? updatedAt,
  }) => _call(() async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/api/v1/notes',
      data: {
        'title': title,
        'content': content,
        'folderId': folderId,
        'tagIds': tagIds,
        if (createdAt != null) 'createdAt': createdAt.toUtc().toIso8601String(),
        if (updatedAt != null) 'updatedAt': updatedAt.toUtc().toIso8601String(),
      },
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

  /// Lets the idea incubate: the first layer comes back right away, the next two a day apart.
  Future<Note> startIncubation(String id) => _call(() async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/api/v1/notes/$id/incubation',
      // the AI writes the first layer while the request waits
      options: Options(receiveTimeout: const Duration(minutes: 2)),
    );
    return Note.fromJson(response.data!);
  });

  /// Stops incubating; the layers already added stay.
  Future<Note> stopIncubation(String id) => _call(() async {
    final response = await _dio.delete<Map<String, dynamic>>('/api/v1/notes/$id/incubation');
    return Note.fromJson(response.data!);
  });

  /// Adds the next layer if it is due (and the note was not edited in the last minutes).
  Future<Note> incubateStep(String id) => _call(() async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/api/v1/ai/notes/$id/incubate-step',
      options: Options(receiveTimeout: const Duration(minutes: 2)),
    );
    return Note.fromJson(response.data!);
  });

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

/// The signed-in account's notes on the server.
final accountNotesRepositoryProvider = Provider<NotesRepository>((ref) => NotesRepository(ref.watch(dioProvider)));

/// The notes the app works with: the account's, or a guest's on the device.
final notesRepositoryProvider = Provider<NotesRepository>(
  (ref) =>
      ref.watch(isGuestProvider) ? ref.watch(localNotesRepositoryProvider) : ref.watch(accountNotesRepositoryProvider),
);
