import 'package:qelvori/core/network/api_exception.dart';
import 'package:qelvori/features/ai/data/ai_repository.dart';
import 'package:qelvori/features/ai/domain/ai_operation.dart';
import 'package:qelvori/features/ai/domain/ai_result.dart';
import 'package:qelvori/features/auth/data/auth_repository.dart';
import 'package:qelvori/features/auth/domain/app_user.dart';
import 'package:qelvori/features/notes/data/notes_repository.dart';
import 'package:qelvori/features/notes/domain/note.dart';

const testUser = AppUser(id: 'u1', email: 'ceyda@example.com', name: 'Ceyda');

Note testNote({
  String id = 'n1',
  String title = 'Redis',
  String content = 'In-memory data store',
  bool favorite = false,
  String? folderId,
  List<NoteTag> tags = const [],
  DateTime? updatedAt,
}) {
  final time = updatedAt ?? DateTime.now();
  return Note(
    id: id,
    title: title,
    content: content,
    folderId: folderId,
    tags: tags,
    favorite: favorite,
    archived: false,
    createdAt: time,
    updatedAt: time,
  );
}

class FakeAuthRepository implements AuthRepository {
  FakeAuthRepository({this.signedIn});

  AppUser? signedIn;
  String? lastLoginEmail;
  String? loginError;

  @override
  Future<AppUser?> currentUser() async => signedIn;

  @override
  Future<AppUser> login(String email, String password) async {
    lastLoginEmail = email;
    if (loginError != null) {
      throw ApiException(loginError!, statusCode: 401);
    }
    return signedIn = testUser;
  }

  @override
  Future<AppUser> register(String name, String email, String password) async => signedIn = testUser;

  @override
  Future<void> logout() async => signedIn = null;
}

class FakeNotesRepository implements NotesRepository {
  FakeNotesRepository([List<Note>? notes]) : notes = notes ?? [];

  final List<Note> notes;
  final List<String> calls = [];
  bool failNext = false;
  Duration delay = Duration.zero;
  Map<String, Object?>? lastUpdate;

  Future<void> _maybeFail() async {
    if (delay > Duration.zero) {
      await Future<void>.delayed(delay);
    }
    if (failNext) {
      failNext = false;
      throw const ApiException('Server unavailable');
    }
  }

  @override
  Future<List<Note>> list({int size = 100}) async {
    calls.add('list');
    return List.of(notes);
  }

  @override
  Future<Note> get(String id) async => notes.firstWhere((n) => n.id == id);

  @override
  Future<Note> create({required String title, required String content}) async {
    calls.add('create:$title');
    await _maybeFail();
    final note = testNote(id: 'new-${notes.length + 1}', title: title, content: content);
    notes.add(note);
    return note;
  }

  @override
  Future<Note> update(Note original, {required String title, required String content}) async {
    calls.add('update:$title');
    await _maybeFail();
    lastUpdate = {
      'title': title,
      'content': content,
      'folderId': original.folderId,
      'tagIds': original.tags.map((t) => t.id).toList(),
    };
    final note = testNote(
      id: original.id,
      title: title,
      content: content,
      folderId: original.folderId,
      tags: original.tags,
    );
    notes[notes.indexWhere((n) => n.id == original.id)] = note;
    return note;
  }

  @override
  Future<Note> setFavorite(String id, bool favorite) async {
    calls.add('favorite:$id:$favorite');
    await _maybeFail();
    final index = notes.indexWhere((n) => n.id == id);
    return notes[index] = notes[index].copyWith(favorite: favorite);
  }

  @override
  Future<void> moveToTrash(String id) async {
    calls.add('trash:$id');
    await _maybeFail();
    notes.removeWhere((n) => n.id == id);
  }

  @override
  Future<Note> restore(String id) async => throw UnimplementedError();
}

class FakeAiRepository implements AiRepository {
  final List<Map<String, Object?>> calls = [];
  String answer = '- Fast\n- In memory';
  int failuresLeft = 0;

  @override
  Future<AiResult> execute({
    required AiOperation operation,
    required String noteId,
    String? selectedText,
    String? question,
  }) async {
    calls.add({'operation': operation, 'noteId': noteId, 'selectedText': selectedText, 'question': question});
    if (failuresLeft > 0) {
      failuresLeft--;
      throw const ApiException('AI unavailable right now.');
    }
    return AiResult(content: answer, provider: 'groq');
  }
}
