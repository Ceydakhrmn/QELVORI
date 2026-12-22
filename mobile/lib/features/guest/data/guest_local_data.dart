import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../notes/domain/note.dart';
import '../../organize/domain/folder.dart';

/// A guest's notes, folders and tags, kept on the device only, as JSON in the app's preferences.
class GuestLocalData {
  GuestLocalData();

  static const _key = 'guest_data';

  List<Note> notes = [];
  List<Note> trash = [];
  List<Folder> folders = [];
  List<NoteTag> tags = [];

  /// Ghost notes by folder id: the open ghosts, the dismissed topics and the last scan.
  Map<String, Map<String, dynamic>> ghosts = {};
  bool _loaded = false;
  int _counter = 0;

  bool get isEmpty => notes.isEmpty && trash.isEmpty && folders.isEmpty && tags.isEmpty;

  /// Reads what is saved, once; later calls return straight away.
  Future<void> load() async {
    if (_loaded) {
      return;
    }
    final raw = (await SharedPreferences.getInstance()).getString(_key);
    if (raw != null) {
      final data = jsonDecode(raw) as Map<String, dynamic>;
      List<Map<String, dynamic>> list(String key) => ((data[key] as List?) ?? const []).cast<Map<String, dynamic>>();
      notes = list('notes').map(Note.fromJson).toList();
      trash = list('trash').map(Note.fromJson).toList();
      folders = list('folders').map(Folder.fromJson).toList();
      tags = list('tags').map(NoteTag.fromJson).toList();
      ghosts = {
        for (final entry in ((data['ghosts'] as Map?) ?? const {}).entries)
          entry.key as String: (entry.value as Map).cast<String, dynamic>(),
      };
    }
    _loaded = true;
  }

  Future<void> save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _key,
      jsonEncode({
        'notes': [for (final n in notes) n.toJson()],
        'trash': [for (final n in trash) n.toJson()],
        'folders': [for (final f in folders) f.toJson()],
        'tags': [for (final t in tags) t.toJson()],
        'ghosts': ghosts,
      }),
    );
  }

  /// Forgets everything, e.g. once it has been moved to an account.
  Future<void> clear() async {
    notes = [];
    trash = [];
    folders = [];
    tags = [];
    ghosts = {};
    _loaded = true;
    await (await SharedPreferences.getInstance()).remove(_key);
  }

  /// A new id that cannot clash with another one on this device.
  String newId(String prefix) => 'local-$prefix-${DateTime.now().microsecondsSinceEpoch}-${_counter++}';
}

final guestLocalDataProvider = Provider<GuestLocalData>((ref) => GuestLocalData());
