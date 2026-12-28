import 'dart:async';

import 'package:qelvori/core/network/api_exception.dart';
import 'package:qelvori/features/ai/data/ai_repository.dart';
import 'package:qelvori/features/ai/domain/ai_operation.dart';
import 'package:qelvori/features/ai/domain/ai_result.dart';
import 'package:qelvori/features/ai/domain/ai_usage.dart';
import 'package:qelvori/features/ai/domain/assistant_answer.dart';
import 'package:qelvori/features/arena/domain/debate.dart';
import 'package:qelvori/features/auth/data/auth_repository.dart';
import 'package:qelvori/features/auth/domain/app_user.dart';
import 'package:qelvori/features/cv_tailor/data/cv_exporter.dart';
import 'package:qelvori/features/cv_tailor/domain/cv_tailoring.dart';
import 'package:qelvori/features/inversion/domain/inversion.dart';
import 'package:qelvori/features/notes/data/notes_repository.dart';
import 'package:qelvori/features/notes/domain/note.dart';
import 'package:qelvori/features/notes/domain/notes_view.dart';
import 'package:qelvori/features/organize/data/folders_repository.dart';
import 'package:qelvori/features/organize/data/tags_repository.dart';
import 'package:qelvori/features/organize/domain/folder.dart';
import 'package:qelvori/features/search/data/search_repository.dart';
import 'package:qelvori/features/search/domain/search_hit.dart';
import 'package:qelvori/features/ghost_notes/data/ghost_repository.dart';
import 'package:qelvori/features/ghost_notes/domain/ghost_note.dart';
import 'package:qelvori/features/premium/data/premium_repository.dart';
import 'package:qelvori/features/stress_test/domain/stress_test.dart';

const testUser = AppUser(id: 'u1', email: 'ceyda@example.com', name: 'Ceyda');

Note testNote({
  String id = 'n1',
  String title = 'Redis',
  String content = 'In-memory data store',
  bool favorite = false,
  bool archived = false,
  String? folderId,
  List<NoteTag> tags = const [],
  DateTime? updatedAt,
  DateTime? createdAt,
  DateTime? deletedAt,
  int? incubationStage,
  DateTime? nextIncubationAt,
}) {
  final time = updatedAt ?? DateTime.now();
  return Note(
    id: id,
    title: title,
    content: content,
    folderId: folderId,
    tags: tags,
    favorite: favorite,
    archived: archived,
    createdAt: createdAt ?? time,
    updatedAt: time,
    deletedAt: deletedAt,
    incubationStage: incubationStage,
    nextIncubationAt: nextIncubationAt,
  );
}

class FakeAuthRepository implements AuthRepository {
  FakeAuthRepository({this.signedIn});

  AppUser? signedIn;
  String? lastLoginEmail;
  String? loginError;

  /// How many times the saved session was checked; the first [currentUserFailures] checks throw
  /// [currentUserError] (the server cannot be reached, or answers too slowly).
  int currentUserCalls = 0;
  int currentUserFailures = 0;
  ApiException currentUserError = const ApiException(
    'Could not reach the server. Check your connection and try again.',
  );

  /// Whether the saved session was thrown away.
  bool sessionForgotten = false;

  @override
  Future<AppUser?> currentUser() async {
    currentUserCalls++;
    if (currentUserFailures > 0) {
      currentUserFailures--;
      throw currentUserError;
    }
    return signedIn;
  }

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

  /// The password [changePassword] accepts as the current one.
  String password = 'supersecret1';
  String? changedTo;

  @override
  Future<void> changePassword(String currentPassword, String newPassword) async {
    if (currentPassword != password) {
      throw const ApiException(
        'Current password is incorrect.',
        statusCode: 400,
        fieldErrors: {'currentPassword': 'Current password is incorrect.'},
      );
    }
    password = changedTo = newPassword;
  }

  /// The code [forgotPassword] "emails"; the emails it was sent to.
  String resetCode = '123456';
  final List<String> codesSentTo = [];

  static const _badCode = ApiException(
    'The code is invalid or has expired.',
    statusCode: 400,
    fieldErrors: {'code': 'The code is invalid or has expired.'},
  );

  @override
  Future<void> forgotPassword(String email) async => codesSentTo.add(email);

  @override
  Future<void> verifyResetCode(String email, String code) async {
    if (code != resetCode) {
      throw _badCode;
    }
  }

  @override
  Future<AppUser> resetPassword(String email, String code, String newPassword) async {
    await verifyResetCode(email, code);
    password = changedTo = newPassword;
    return signedIn = testUser;
  }

  @override
  Future<void> logout() async => signedIn = null;

  @override
  Future<void> forgetSession() async {
    sessionForgotten = true;
    signedIn = null;
  }
}

/// Keeps notes in memory. [notes] holds active and archived notes, [trash] the trashed ones.
class FakeNotesRepository implements NotesRepository {
  FakeNotesRepository([List<Note>? notes, List<Note>? trash]) : notes = notes ?? [], trash = trash ?? [];

  final List<Note> notes;
  final List<Note> trash;
  final List<String> calls = [];
  bool failNext = false;
  Duration delay = Duration.zero;
  Map<String, Object?>? lastUpdate;
  Map<String, Object?>? lastCreate;

  Future<void> _maybeFail() async {
    if (delay > Duration.zero) {
      await Future<void>.delayed(delay);
    }
    if (failNext) {
      failNext = false;
      throw const ApiException('Server unavailable');
    }
  }

  Note _copy(
    Note note, {
    String? title,
    String? content,
    String? folderId,
    List<NoteTag>? tags,
    bool? favorite,
    bool? archived,
    int? Function()? incubationStage,
    DateTime? Function()? nextIncubationAt,
  }) => Note(
    id: note.id,
    title: title ?? note.title,
    content: content ?? note.content,
    folderId: folderId ?? note.folderId,
    tags: tags ?? note.tags,
    favorite: favorite ?? note.favorite,
    archived: archived ?? note.archived,
    createdAt: note.createdAt,
    updatedAt: DateTime.now(),
    incubationStage: incubationStage == null ? note.incubationStage : incubationStage(),
    nextIncubationAt: nextIncubationAt == null ? note.nextIncubationAt : nextIncubationAt(),
  );

  /// The headings the server gives the three incubation layers.
  static const incubationHeadings = [
    'Day 1 · Problem & audience',
    'Day 2 · Technical & operational challenges',
    'Day 3 · First 3 steps',
  ];

  Note _addLayer(int index) {
    final note = notes[index];
    final stage = (note.incubationStage ?? 0) + 1;
    return notes[index] = _copy(
      note,
      content: '${note.content.trimRight()}\n\n---\n\n## ${incubationHeadings[stage - 1]}\n\nLayer $stage by Vori.\n',
      incubationStage: () => stage,
      nextIncubationAt: () => stage >= 3 ? null : DateTime.now().add(const Duration(hours: 24)),
    );
  }

  @override
  Future<Note> startIncubation(String id) async {
    calls.add('incubate:$id');
    await _maybeFail();
    final index = _index(id);
    if (notes[index].incubationStage != null) {
      throw const ApiException('This note is already incubating.');
    }
    return _addLayer(index);
  }

  @override
  Future<Note> stopIncubation(String id) async {
    calls.add('stop-incubation:$id');
    await _maybeFail();
    final index = _index(id);
    return notes[index] = _copy(notes[index], incubationStage: () => null, nextIncubationAt: () => null);
  }

  @override
  Future<Note> incubateStep(String id) async {
    calls.add('incubate-step:$id');
    await _maybeFail();
    final index = _index(id);
    return notes[index].incubationDueAt(DateTime.now()) ? _addLayer(index) : notes[index];
  }

  int _index(String id) => notes.indexWhere((n) => n.id == id);

  @override
  Future<List<Note>> list({NotesView view = NotesView.all, int size = 100}) async {
    calls.add(
      view.kind == NotesViewKind.all ? 'list' : 'list:${view.kind.name}${view.id == null ? '' : ':${view.id}'}',
    );
    await _maybeFail();
    return notes.where(view.includes).toList();
  }

  @override
  Future<List<Note>> listTrash({int size = 100}) async {
    calls.add('listTrash');
    await _maybeFail();
    return List.of(trash);
  }

  @override
  Future<int> count(NotesView view) async {
    calls.add('count:${view.kind.name}');
    await _maybeFail();
    return notes.where(view.includes).length;
  }

  @override
  Future<List<DateTime>> createdSince(DateTime since, {NotesView view = NotesView.all}) async {
    calls.add('createdSince:${view.kind.name}');
    await _maybeFail();
    return notes.where(view.includes).map((n) => n.createdAt).where((d) => !d.isBefore(since)).toList()
      ..sort((a, b) => b.compareTo(a));
  }

  @override
  Future<Note> get(String id) async => notes.firstWhere((n) => n.id == id);

  @override
  Future<Note> create({
    required String title,
    required String content,
    String? folderId,
    List<String> tagIds = const [],
    DateTime? createdAt,
    DateTime? updatedAt,
  }) async {
    calls.add('create:$title');
    await _maybeFail();
    lastCreate = {'title': title, 'content': content, 'folderId': folderId, 'tagIds': tagIds};
    final note = testNote(
      id: 'new-${notes.length + 1}',
      title: title,
      content: content,
      folderId: folderId,
      tags: [for (final id in tagIds) NoteTag(id: id, name: id)],
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
    notes.add(note);
    return note;
  }

  @override
  Future<Note> update(
    String id, {
    required String title,
    required String content,
    required String? folderId,
    required List<String> tagIds,
  }) async {
    calls.add('update:$title');
    await _maybeFail();
    lastUpdate = {'title': title, 'content': content, 'folderId': folderId, 'tagIds': tagIds};
    final index = _index(id);
    final note = notes[index];
    final known = {for (final tag in note.tags) tag.id: tag};
    return notes[index] = Note(
      id: id,
      title: title,
      content: content,
      folderId: folderId,
      tags: [for (final tagId in tagIds) known[tagId] ?? NoteTag(id: tagId, name: tagId)],
      favorite: note.favorite,
      archived: note.archived,
      createdAt: note.createdAt,
      updatedAt: DateTime.now(),
    );
  }

  @override
  Future<Note> setFavorite(String id, bool favorite) async {
    calls.add('favorite:$id:$favorite');
    await _maybeFail();
    final index = _index(id);
    return notes[index] = _copy(notes[index], favorite: favorite);
  }

  @override
  Future<Note> setArchived(String id, bool archived) async {
    calls.add('archive:$id:$archived');
    await _maybeFail();
    final index = _index(id);
    return notes[index] = _copy(notes[index], archived: archived);
  }

  @override
  Future<void> moveToTrash(String id) async {
    calls.add('trash:$id');
    await _maybeFail();
    final note = notes.removeAt(_index(id));
    trash.insert(0, note);
  }

  @override
  Future<Note> restore(String id) async {
    calls.add('restore:$id');
    await _maybeFail();
    final note = trash.firstWhere((n) => n.id == id);
    trash.remove(note);
    notes.add(note);
    return note;
  }

  @override
  Future<void> deleteForever(String id) async {
    calls.add('deleteForever:$id');
    await _maybeFail();
    trash.removeWhere((n) => n.id == id);
  }

  @override
  Future<void> emptyTrash() async {
    calls.add('emptyTrash');
    await _maybeFail();
    trash.clear();
  }
}

class FakeFoldersRepository implements FoldersRepository {
  FakeFoldersRepository([List<Folder>? folders]) : folders = folders ?? [];

  final List<Folder> folders;
  final List<String> calls = [];

  @override
  Future<List<Folder>> list() async => List.of(folders);

  @override
  Future<Folder> create(String name) async {
    calls.add('create:$name');
    final folder = Folder(id: 'f${folders.length + 1}', name: name);
    folders.add(folder);
    return folder;
  }

  @override
  Future<Folder> rename(Folder folder, String name) async {
    calls.add('rename:${folder.id}:$name');
    final renamed = Folder(id: folder.id, name: name, color: folder.color);
    folders[folders.indexWhere((f) => f.id == folder.id)] = renamed;
    return renamed;
  }

  @override
  Future<void> delete(String id) async {
    calls.add('delete:$id');
    folders.removeWhere((f) => f.id == id);
  }
}

class FakeTagsRepository implements TagsRepository {
  FakeTagsRepository([List<NoteTag>? tags]) : tags = tags ?? [];

  final List<NoteTag> tags;
  final List<String> calls = [];

  @override
  Future<List<NoteTag>> list() async => List.of(tags);

  @override
  Future<NoteTag> create(String name) async {
    calls.add('create:$name');
    final tag = NoteTag(id: 't${tags.length + 1}', name: name);
    tags.add(tag);
    return tag;
  }

  @override
  Future<NoteTag> rename(String id, String name) async {
    calls.add('rename:$id:$name');
    final renamed = NoteTag(id: id, name: name);
    tags[tags.indexWhere((t) => t.id == id)] = renamed;
    return renamed;
  }

  @override
  Future<void> delete(String id) async {
    calls.add('delete:$id');
    tags.removeWhere((t) => t.id == id);
  }
}

class FakeSearchRepository implements SearchRepository {
  final List<String> queries = [];
  List<SearchHit> hits = [];

  @override
  Future<List<SearchHit>> search(String query, {int size = 50}) async {
    queries.add(query);
    return hits;
  }
}

class FakeAiRepository implements AiRepository {
  final List<Map<String, Object?>> calls = [];
  String answer = '- Fast\n- In memory';
  int failuresLeft = 0;

  /// What a failing request throws; [dailyAiLimit] for an account whose AI uses for today are spent.
  ApiException failure = const ApiException('AI unavailable right now.');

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
      throw failure;
    }
    return AiResult(content: answer, provider: 'groq');
  }

  /// The pairs of notes sent to the Idea Arena.
  final List<(String, String)> debates = [];
  Debate debateAnswer = const Debate(
    noteATitle: 'Redis',
    noteBTitle: 'Postgres',
    coreConflict: 'Raw speed against operational simplicity.',
    rounds: [
      DebateRound(
        roundTitle: 'Opening Thesis',
        speaker: 'A',
        argument: 'Memory is fast',
        weaknessExposed: 'B never measures peak load',
      ),
      DebateRound(
        roundTitle: 'Counter-Attack',
        speaker: 'B',
        argument: 'One less service to run',
        weaknessExposed: 'A adds a service before there is a problem',
      ),
    ],
    voriVerdict: 'Start simple, add Redis when it hurts.',
    suggestedQuestions: ['What if traffic doubles?', 'What if the team is one person?'],
    synthesizedMarkdown: '# Caching plan\n\nStart with Postgres.',
  );

  /// When set, the debate waits for it, so tests can act while it loads.
  Completer<void>? debateLoadGate;

  @override
  Future<Debate> debate(Note a, Note b) async {
    debates.add((a.id, b.id));
    await debateLoadGate?.future;
    if (failuresLeft > 0) {
      failuresLeft--;
      throw failure;
    }
    return debateAnswer;
  }

  /// Questions put to a debate, with the rounds and the synthesis sent along.
  final List<({String question, List<DebateRound> history, String synthesis})> debateQuestions = [];

  /// Answers to questions put to a debate; the question is in the synthesis so tests can tell them apart.
  DebateReply Function(String question) debateReply = (question) => DebateReply(
    noteAResponse: 'A on "$question"',
    noteBResponse: 'B on "$question"',
    voriComment: 'Vori on "$question"',
    updatedSynthesizedMarkdown: '# Caching plan\n\nAnswered: $question',
  );

  /// When set, the next question waits for it.
  Completer<void>? debateGate;

  @override
  Future<DebateReply> askDebate({
    required Note a,
    required Note b,
    required List<DebateRound> history,
    required String synthesis,
    required String question,
  }) async {
    debateQuestions.add((question: question, history: history, synthesis: synthesis));
    await debateGate?.future;
    if (failuresLeft > 0) {
      failuresLeft--;
      throw failure;
    }
    return debateReply(question);
  }

  /// The ids of the notes sent to the Opposite Universe.
  final List<String> inversions = [];
  Inversion inversionAnswer = const Inversion(
    sourceTitle: 'Launch plan',
    title: 'Launch post-mortem',
    invertedMarkdown: '# Launch post-mortem\n\nThe launch failed because nobody wanted it.',
  );

  /// When set, the inversion waits for it, so tests can see it loading.
  Completer<void>? inversionGate;

  @override
  Future<Inversion> invert(Note note) async {
    inversions.add(note.id);
    await inversionGate?.future;
    if (failuresLeft > 0) {
      failuresLeft--;
      throw failure;
    }
    return inversionAnswer;
  }

  /// The notes and personas sent to the Stress Test.
  final List<(String, StressPersona)> stressTests = [];
  StressTest Function(Note note, StressPersona persona) stressTestAnswer = sampleStressTest;

  /// The answers sent to the judge.
  final List<Map<String, String>> judgedAnswers = [];
  StressJudgement judgementAnswer = const StressJudgement(
    verdicts: {
      'c1': (verdict: Verdict.resolved, note: 'Concrete channel.'),
      'c2': (verdict: Verdict.open, note: 'No answer yet.'),
    },
    score: 50,
  );

  /// When set, the stress test waits for it, so tests can see it working.
  Completer<void>? stressGate;

  @override
  Future<StressTest> stressTest(Note note, StressPersona persona) async {
    stressTests.add((note.id, persona));
    await stressGate?.future;
    if (failuresLeft > 0) {
      failuresLeft--;
      throw failure;
    }
    return stressTestAnswer(note, persona);
  }

  @override
  Future<StressJudgement> judgeStressTest(Note note, StressTest test, Map<String, String> answers) async {
    judgedAnswers.add(Map.of(answers));
    if (failuresLeft > 0) {
      failuresLeft--;
      throw failure;
    }
    return judgementAnswer;
  }

  /// What CV Tailor was asked to tune.
  final List<CvTailorInput> cvInputs = [];
  CvTailoring cvAnswer = sampleCvTailoring();

  /// When set, CV Tailor waits for it, so tests can see it working.
  Completer<void>? cvGate;

  @override
  Future<CvTailoring> tailorCv(CvTailorInput input) async {
    cvInputs.add(input);
    await cvGate?.future;
    if (failuresLeft > 0) {
      failuresLeft--;
      throw failure;
    }
    return cvAnswer;
  }

  /// Questions sent to the assistant, with their scope.
  final List<(String, AssistantScope)> questions = [];
  AssistantAnswer assistantAnswer = const AssistantAnswer(
    answer: 'Redis is an in-memory cache [1].',
    sources: [AnswerSource(id: 'n1', title: 'Redis')],
    provider: 'groq',
  );

  @override
  Future<AssistantAnswer> ask(String question, AssistantScope scope) async {
    questions.add((question, scope));
    if (failuresLeft > 0) {
      failuresLeft--;
      throw failure;
    }
    return assistantAnswer;
  }

  @override
  Future<AiUsage> usage() async =>
      AiUsage(available: true, usedToday: calls.length, dailyLimit: 50, remainingToday: 50 - calls.length);
}

/// A short CV for CV Tailor tests.
const sampleCv = '''# Ceyda Kahraman

## Summary

Backend developer who builds reliable web services.

## Experience

- Wrote services in Java for the payments team.
- Mentored two interns.

## Skills

Python, Docker, Java, Spring Boot''';

/// The server's answer for [sampleCv]: three edits; 60% before (Java, Spring Boot, Docker of five
/// keywords), 80% with all of them (REST API too); Kubernetes stays missing.
CvTailoring sampleCvTailoring() {
  CvEdit edit(String id, String section, String original, String suggested, String reason) {
    final start = sampleCv.indexOf(original);
    return CvEdit(
      id: id,
      section: section,
      originalText: original,
      suggestedText: suggested,
      reason: reason,
      start: start,
      end: start + original.length,
    );
  }

  return CvTailoring(
    role: 'Backend Engineer (Java)',
    keywords: const ['Java', 'Spring Boot', 'REST API', 'Kubernetes', 'Docker'],
    matchScoreBefore: 60,
    matchScoreAfter: 80,
    missingKeywords: const ['Kubernetes'],
    edits: [
      edit(
        'e1',
        'Summary',
        'Backend developer who builds reliable web services.',
        'Java backend developer who builds reliable REST API services.',
        'The posting asks for REST API work in Java.',
      ),
      edit(
        'e2',
        'Experience',
        'Wrote services in Java for the payments team.',
        'Built Java REST API services for the payments team.',
        'Uses the posting\'s REST API wording.',
      ),
      edit(
        'e3',
        'Skills',
        'Python, Docker, Java, Spring Boot',
        'Java, Spring Boot, Docker, Python',
        'Puts the posting\'s stack first.',
      ),
    ],
    originalCvMarkdown: sampleCv,
    tailoredFullMarkdown: '',
  );
}

/// The server's answer when the account has used all of today's AI requests.
const dailyAiLimit = ApiException(
  'Daily AI limit of 50 requests reached. Try again tomorrow.',
  statusCode: 429,
  limit: 'daily',
);

class FakePremiumRepository implements PremiumRepository {
  FakePremiumRepository({this.onList = false});

  bool onList;
  final List<PremiumSource?> joined = [];
  int leaves = 0;
  int failuresLeft = 0;

  @override
  Future<bool> interested() async {
    if (failuresLeft > 0) {
      failuresLeft--;
      throw const ApiException('Server unavailable');
    }
    return onList;
  }

  @override
  Future<void> join(PremiumSource? source) async {
    joined.add(source);
    onList = true;
  }

  @override
  Future<void> leave() async {
    leaves++;
    onList = false;
  }
}

/// The text of the note the stress test tests use.
const stressNoteContent = 'We will reach 10k users in month one.\nServers cost nothing.';

/// Two critiques of [note], placed where their passages are in its text (-1 when they are not).
StressTest sampleStressTest(Note note, StressPersona persona) {
  Critique critique(String id, String quote, String comment) {
    final at = note.content.indexOf(quote);
    return Critique(id: id, quote: quote, start: at, end: at < 0 ? -1 : at + quote.length, comment: comment);
  }

  return StressTest(
    sourceTitle: note.title,
    persona: persona,
    critiques: [
      critique('c1', 'We will reach 10k users', 'Where do 10k users come from?'),
      critique('c2', 'Servers cost nothing.', 'Servers never cost nothing.'),
    ],
  );
}

/// Ghost notes kept in memory; a scan returns [scanAnswer], a draft creates a note in [notes].
class FakeGhostRepository implements GhostRepository {
  FakeGhostRepository({this.notes});

  final FakeNotesRepository? notes;
  final Map<String, GhostList> lists = {};
  List<GhostNote> scanAnswer = sampleGhosts;
  final List<String> scans = [];
  final List<({String ghost, List<String> answers})> drafts = [];
  final List<String> dismissed = [];
  int failuresLeft = 0;
  ApiException failure = const ApiException('AI unavailable right now.');

  /// When set, a scan waits for it, so tests can see it working.
  Completer<void>? scanGate;

  void _fail() {
    if (failuresLeft > 0) {
      failuresLeft--;
      throw failure;
    }
  }

  @override
  Future<GhostList> list(Folder folder) async => lists[folder.id] ?? GhostList.empty;

  @override
  Future<GhostList> scan(Folder folder) async {
    scans.add(folder.id);
    await scanGate?.future;
    _fail();
    return lists[folder.id] = GhostList(ghosts: scanAnswer, scannedAt: DateTime(2026, 12, 22));
  }

  @override
  Future<Note> draft(Folder folder, GhostNote ghost, List<String> answers) async {
    drafts.add((ghost: ghost.id, answers: answers));
    _fail();
    final note = await notes!.create(
      title: '${ghost.topic} plan',
      content: '> **Draft** · Vori wrote this from your answers.\n\n${answers.join('\n')}',
      folderId: folder.id,
    );
    final list = lists[folder.id]!;
    lists[folder.id] = GhostList(
      ghosts: list.ghosts.where((g) => g.id != ghost.id).toList(),
      scannedAt: list.scannedAt,
    );
    return note;
  }

  @override
  Future<void> dismiss(Folder folder, GhostNote ghost) async {
    dismissed.add(ghost.topic);
    final list = lists[folder.id]!;
    lists[folder.id] = GhostList(
      ghosts: list.ghosts.where((g) => g.id != ghost.id).toList(),
      scannedAt: list.scannedAt,
    );
  }
}

const sampleGhosts = [
  GhostNote(
    id: 'g1',
    topic: 'Security',
    reason: 'You wrote about the database and screens, but nothing about security.',
    questions: ['Who can see the data?', 'How are passwords kept?', 'What if a phone is lost?'],
    basedOn: [(id: 'n1', title: 'Database')],
  ),
  GhostNote(
    id: 'g2',
    topic: 'Testing',
    reason: 'Nothing says how the app is tested.',
    questions: ['Which tests?', 'Who tests?', 'When?'],
    basedOn: [(id: 'n2', title: 'Screens')],
  ),
];

/// CV export without the share sheet or the PDF raster engine: records what would be made.
class FakeCvExporter extends CvExporter {
  final List<({String markdown, CvExportFormat format, String stem, String? title})> exports = [];

  /// The number of files [export] reports (PNG pages).
  int filesMade = 1;

  /// When set, [export] throws it.
  Object? failure;

  @override
  Future<int> export(String markdown, CvExportFormat format, {required String stem, String? title}) async {
    exports.add((markdown: markdown, format: format, stem: stem, title: title));
    if (failure != null) {
      throw failure!;
    }
    return format == CvExportFormat.pdf ? 1 : filesMade;
  }
}
