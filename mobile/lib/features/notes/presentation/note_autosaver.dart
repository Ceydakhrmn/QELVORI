import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../core/network/api_exception.dart';
import '../data/notes_repository.dart';
import '../domain/note.dart';

enum SaveStatus { idle, pending, saving, saved, failed }

/// Saves the note shortly after the user stops typing, instead of on every key press.
///
/// Saves never overlap: a change made while a save is running is saved right after it.
/// A brand-new note is only created once it has a title or some content.
class NoteAutosaver extends ChangeNotifier {
  /// [folderId] and [tags] place a brand-new note, e.g. in the folder the user was looking at.
  NoteAutosaver({
    required this._repository,
    Note? note,
    String? folderId,
    List<NoteTag> tags = const [],
    this.delay = const Duration(milliseconds: 800),
  }) : _note = note,
       _title = note?.title ?? '',
       _content = note?.content ?? '',
       _folderId = note == null ? folderId : note.folderId,
       _tags = note == null ? tags : note.tags,
       _savedTitle = note?.title,
       _savedContent = note?.content,
       _savedFolderId = note?.folderId,
       _savedTagIds = note?.tags.map((tag) => tag.id).toSet();

  static const untitled = 'Untitled';

  final NotesRepository _repository;
  final Duration delay;

  Note? _note;
  String _title;
  String _content;
  String? _folderId;
  List<NoteTag> _tags;
  String? _savedTitle;
  String? _savedContent;
  String? _savedFolderId;
  Set<String>? _savedTagIds;
  Timer? _timer;
  Future<void>? _inFlight;
  bool _saveAgain = false;
  SaveStatus _status = SaveStatus.idle;
  String? _error;
  bool _disposed = false;

  Note? get note => _note;
  SaveStatus get status => _status;
  String? get error => _error;
  String? get folderId => _folderId;
  List<NoteTag> get tags => _tags;

  void changed({required String title, required String content}) {
    _title = title;
    _content = content;
    _scheduleSave();
  }

  /// Moves the note to another folder (`null` for none) and sets its tags.
  void organize({required String? folderId, required List<NoteTag> tags}) {
    _folderId = folderId;
    _tags = tags;
    notifyListeners();
    _scheduleSave();
  }

  void _scheduleSave() {
    _timer?.cancel();
    if (!_hasUnsavedChanges) {
      return;
    }
    _setStatus(SaveStatus.pending);
    _timer = Timer(delay, () => unawaited(_save()));
  }

  /// Saves pending changes now, e.g. when leaving the editor.
  Future<void> flush() async {
    _timer?.cancel();
    if (_inFlight != null) {
      await _inFlight;
    }
    if (_hasUnsavedChanges) {
      await _save();
    }
  }

  String get _effectiveTitle => _title.trim().isEmpty ? untitled : _title.trim();

  bool get _isBlankNewNote => _note == null && _title.trim().isEmpty && _content.trim().isEmpty;

  Set<String> get _tagIds => _tags.map((tag) => tag.id).toSet();

  bool get _hasUnsavedChanges =>
      !_isBlankNewNote &&
      (_effectiveTitle != _savedTitle || _content != _savedContent || _folderId != _savedFolderId || !_sameTags);

  bool get _sameTags {
    final saved = _savedTagIds;
    return saved != null && saved.length == _tags.length && saved.containsAll(_tagIds);
  }

  Future<void> _save() async {
    if (_inFlight != null) {
      _saveAgain = true;
      return _inFlight;
    }
    _inFlight = _saveOnce();
    try {
      await _inFlight;
    } finally {
      _inFlight = null;
    }
    if (_saveAgain) {
      _saveAgain = false;
      if (_hasUnsavedChanges) {
        await _save();
      }
    }
  }

  Future<void> _saveOnce() async {
    if (!_hasUnsavedChanges) {
      return;
    }
    final title = _effectiveTitle;
    final content = _content;
    final folderId = _folderId;
    final tagIds = _tagIds;
    _setStatus(SaveStatus.saving);
    try {
      final note = _note;
      _note = note == null
          ? await _repository.create(title: title, content: content, folderId: folderId, tagIds: tagIds.toList())
          : await _repository.update(
              note.id,
              title: title,
              content: content,
              folderId: folderId,
              tagIds: tagIds.toList(),
            );
      _savedTitle = title;
      _savedContent = content;
      _savedFolderId = folderId;
      _savedTagIds = tagIds;
      _error = null;
      _setStatus(_hasUnsavedChanges ? SaveStatus.pending : SaveStatus.saved);
    } catch (e) {
      _error = ApiException.from(e).message;
      _setStatus(SaveStatus.failed);
    }
  }

  void _setStatus(SaveStatus status) {
    _status = status;
    if (!_disposed) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _timer?.cancel();
    super.dispose();
  }
}
