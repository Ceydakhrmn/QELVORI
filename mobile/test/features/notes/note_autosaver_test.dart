import 'package:flutter_test/flutter_test.dart';
import 'package:qelvori/features/notes/domain/note.dart';
import 'package:qelvori/features/notes/presentation/note_autosaver.dart';

import '../../support/fakes.dart';

const _delay = Duration(milliseconds: 20);

Future<void> _settle() => Future<void>.delayed(_delay * 4);

void main() {
  late FakeNotesRepository repository;

  setUp(() => repository = FakeNotesRepository());

  test('waits until typing stops and saves once', () async {
    final saver = NoteAutosaver(repository: repository, delay: _delay);

    saver.changed(title: 'R', content: '');
    saver.changed(title: 'Re', content: '');
    saver.changed(title: 'Redis', content: 'fast');
    expect(saver.status, SaveStatus.pending);
    await _settle();

    expect(repository.calls, ['create:Redis']);
    expect(saver.note!.content, 'fast');
    expect(saver.status, SaveStatus.saved);
  });

  test('does not create an empty note', () async {
    final saver = NoteAutosaver(repository: repository, delay: _delay);

    saver.changed(title: '  ', content: '');
    await saver.flush();

    expect(repository.calls, isEmpty);
    expect(saver.note, isNull);
  });

  test('gives a note without a title a default one', () async {
    final saver = NoteAutosaver(repository: repository, delay: _delay);

    saver.changed(title: '', content: 'just some thoughts');
    await saver.flush();

    expect(repository.calls, ['create:${NoteAutosaver.untitled}']);
  });

  test('updates an existing note and keeps its folder and tags', () async {
    final note = testNote(
      folderId: 'f1',
      tags: const [NoteTag(id: 't1', name: 'java')],
    );
    repository.notes.add(note);
    final saver = NoteAutosaver(repository: repository, note: note, delay: _delay);

    saver.changed(title: 'Redis', content: 'updated');
    await saver.flush();

    expect(repository.calls, ['update:Redis']);
    expect(repository.lastUpdate, {
      'title': 'Redis',
      'content': 'updated',
      'folderId': 'f1',
      'tagIds': ['t1'],
    });
  });

  test('saves nothing when the text is back to what was saved', () async {
    final note = testNote();
    final saver = NoteAutosaver(repository: repository, note: note, delay: _delay);

    saver.changed(title: 'Redis!', content: note.content);
    saver.changed(title: note.title, content: note.content);
    await _settle();

    expect(repository.calls, isEmpty);
  });

  test('saves changes made while a save is running right after it', () async {
    repository.delay = const Duration(milliseconds: 40);
    final saver = NoteAutosaver(repository: repository, delay: _delay);

    saver.changed(title: 'First', content: '');
    await Future<void>.delayed(_delay * 2); // first save is now running
    saver.changed(title: 'Second', content: '');
    await saver.flush();
    await _settle();

    expect(repository.calls, ['create:First', 'update:Second']);
    expect(saver.note!.title, 'Second');
    expect(saver.status, SaveStatus.saved);
  });

  test('reports a failed save and saves on retry', () async {
    repository.failNext = true;
    final saver = NoteAutosaver(repository: repository, delay: _delay);

    saver.changed(title: 'Redis', content: '');
    await saver.flush();
    expect(saver.status, SaveStatus.failed);
    expect(saver.error, 'Server unavailable');

    await saver.flush();
    expect(saver.status, SaveStatus.saved);
    expect(repository.calls, ['create:Redis', 'create:Redis']);
  });
}
