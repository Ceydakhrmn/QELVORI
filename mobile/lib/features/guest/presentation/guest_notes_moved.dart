import 'package:flutter/material.dart';

/// Tells the user that the notes made as a guest are now in their account.
void showGuestNotesMoved(ScaffoldMessengerState messenger, int moved) {
  if (moved <= 0) {
    return;
  }
  messenger.showSnackBar(
    SnackBar(content: Text('$moved guest ${moved == 1 ? 'note' : 'notes'} moved to your account')),
  );
}
