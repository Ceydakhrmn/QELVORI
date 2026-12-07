import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';

/// Opens the system share sheet with a note's text; tests replace it.
typedef NoteSharer = Future<void> Function({required String title, required String text});

final noteSharerProvider = Provider<NoteSharer>(
  (ref) =>
      ({required title, required text}) =>
          SharePlus.instance.share(ShareParams(text: text, subject: title, title: title)),
);
