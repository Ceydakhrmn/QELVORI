import 'package:flutter_test/flutter_test.dart';
import 'package:qelvori/features/notes/domain/note.dart';

void main() {
  test('reads a note from the API', () {
    final note = Note.fromJson({
      'id': 'n1',
      'title': 'Spring Security',
      'content': null,
      'folderId': 'f1',
      'tags': [
        {'id': 't1', 'name': 'java'},
      ],
      'favorite': true,
      'archived': false,
      'createdAt': '2026-11-09T08:00:00Z',
      'updatedAt': '2026-11-09T09:30:00.123456Z',
      'deletedAt': null,
    });

    expect(note.content, '');
    expect(note.folderId, 'f1');
    expect(note.tags.single.name, 'java');
    expect(note.favorite, isTrue);
    expect(note.updatedAt, DateTime.utc(2026, 11, 9, 9, 30, 0, 123, 456));
  });

  test('preview drops Markdown syntax and blank lines', () {
    final note = Note.fromJson({
      'id': 'n1',
      'title': 't',
      'content': '# Redis\n\n- **fast** cache\n- sessions',
      'createdAt': '2026-11-09T08:00:00Z',
      'updatedAt': '2026-11-09T08:00:00Z',
    });

    expect(note.preview, 'Redis · fast cache');
  });
}
