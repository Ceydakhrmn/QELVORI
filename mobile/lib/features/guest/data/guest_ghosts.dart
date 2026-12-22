import '../../../core/network/api_exception.dart';
import '../../ghost_notes/data/ghost_repository.dart';
import '../../ghost_notes/domain/ghost_note.dart';
import '../../notes/domain/note.dart';
import '../../organize/domain/folder.dart';
import 'guest_api.dart';
import 'guest_local_data.dart';
import 'local_repositories.dart';

/// A guest's ghost notes: the notes are only on the device, so their text is sent for a scan, and the
/// ghosts, dismissed topics and last scan are kept on the device with the guest's other data.
class GuestGhostRepository implements GhostRepository {
  GuestGhostRepository(this._ai, this._data, this._notes);

  final GuestAiRepository _ai;
  final GuestLocalData _data;
  final LocalNotesRepository _notes;

  Map<String, dynamic> _entry(String folderId) =>
      _data.ghosts.putIfAbsent(folderId, () => {'ghosts': <dynamic>[], 'dismissed': <dynamic>[]});

  List<Note> _folderNotes(String folderId) => _data.notes.where((n) => n.folderId == folderId && !n.archived).toList();

  List<GhostNote> _ghosts(Map<String, dynamic> entry) => [
    for (final ghost in (entry['ghosts'] as List? ?? const []).cast<Map>()) GhostNote.fromJson(ghost.cast()),
  ];

  GhostList _list(String folderId) {
    final entry = _data.ghosts[folderId];
    if (entry == null) {
      return GhostList.empty;
    }
    final scannedAt = entry['scannedAt'] as String?;
    return GhostList(
      ghosts: _ghosts(entry),
      scannedAt: scannedAt == null ? null : DateTime.parse(scannedAt),
      changedSinceScan: scannedAt != null && entry['fingerprint'] != folderFingerprint(_folderNotes(folderId)),
    );
  }

  @override
  Future<GhostList> list(Folder folder) async {
    await _data.load();
    return _list(folder.id);
  }

  @override
  Future<GhostList> scan(Folder folder) async {
    await _data.load();
    final notes = _folderNotes(folder.id)..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    if (notesWithText(notes) < minGhostScanNotes) {
      throw const ApiException('Add at least two notes with text to this folder first.');
    }
    final entry = _entry(folder.id);
    final result = await _ai.request((dio) async {
      final response = await dio.post<Map<String, dynamic>>(
        '/api/v1/ai/folders/gaps',
        data: {
          'folderName': folder.name,
          'notes': [
            for (final note in notes) {'id': note.id, 'title': note.title, 'content': note.content},
          ],
          'dismissedTopics': entry['dismissed'],
        },
      );
      return GhostList.fromJson(response.data!);
    });
    entry
      ..['ghosts'] = [for (final ghost in result.ghosts) ghost.toJson()]
      ..['scannedAt'] = (result.scannedAt ?? DateTime.now()).toUtc().toIso8601String()
      ..['fingerprint'] = folderFingerprint(notes);
    await _data.save();
    return _list(folder.id);
  }

  @override
  Future<Note> draft(Folder folder, GhostNote ghost, List<String> answers) async {
    await _data.load();
    final sources = [
      for (final source in ghost.basedOn)
        ..._data.notes.where((n) => n.id == source.id).map((n) => {'id': n.id, 'title': n.title, 'content': n.content}),
    ].take(3).toList();
    final draft = await _ai.request((dio) async {
      final response = await dio.post<Map<String, dynamic>>(
        '/api/v1/ai/ghosts/draft',
        data: {
          'folderName': folder.name,
          'topic': ghost.topic,
          'reason': ghost.reason,
          'questions': ghost.questions,
          'answers': answers.map((a) => a.trim()).toList(),
          'notes': sources,
        },
      );
      return (title: response.data!['title'] as String, content: response.data!['content'] as String);
    });
    final note = await _notes.create(title: draft.title, content: draft.content, folderId: folder.id);
    final entry = _entry(folder.id);
    entry['ghosts'] = [
      for (final other in _ghosts(entry))
        if (other.id != ghost.id) other.toJson(),
    ];
    // the draft fills the gap; it is not a change the scan missed
    if (entry['scannedAt'] != null) {
      entry['fingerprint'] = folderFingerprint(_folderNotes(folder.id));
    }
    await _data.save();
    return note;
  }

  @override
  Future<void> dismiss(Folder folder, GhostNote ghost) async {
    await _data.load();
    final entry = _entry(folder.id);
    entry
      ..['ghosts'] = [
        for (final other in _ghosts(entry))
          if (other.id != ghost.id) other.toJson(),
      ]
      ..['dismissed'] = [...(entry['dismissed'] as List? ?? const []), ghost.topic];
    await _data.save();
  }
}
