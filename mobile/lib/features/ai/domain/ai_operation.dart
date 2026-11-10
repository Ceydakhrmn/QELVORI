import 'package:flutter/material.dart';

/// What the AI works on. Mirrors the backend's `AiScope`.
enum AiScope {
  selectedText('SELECTED_TEXT'),
  currentNote('CURRENT_NOTE');

  const AiScope(this.apiName);

  final String apiName;
}

/// The AI actions offered in the editor. Mirrors the backend's `AiOperation`.
enum AiOperation {
  summarize('SUMMARIZE', 'Summarize', Icons.short_text),
  shortSummary('SHORT_SUMMARY', 'Short summary', Icons.notes),
  extractMainIdea('EXTRACT_MAIN_IDEA', 'Main idea', Icons.lightbulb_outline),
  bulletPoints('BULLET_POINTS', 'Bullet points', Icons.format_list_bulleted),
  rewrite('REWRITE', 'Rewrite', Icons.autorenew),
  improve('IMPROVE', 'Make more professional', Icons.workspace_premium_outlined),
  simplify('SIMPLIFY', 'Simplify', Icons.child_care_outlined),
  expand('EXPAND', 'Expand', Icons.unfold_more),
  continueWriting('CONTINUE_WRITING', 'Continue writing', Icons.edit_note),
  explain('EXPLAIN', 'Explain', Icons.school_outlined),
  ask('ASK', 'Ask AI', Icons.question_answer_outlined);

  const AiOperation(this.apiName, this.label, this.icon);

  final String apiName;
  final String label;
  final IconData icon;

  /// Answers about the text rather than a new version of it, so replacing the text makes no sense.
  bool get producesAnswer => this == explain || this == ask;

  /// Adds text after the original instead of rewriting it.
  bool get appends => this == continueWriting;

  bool get canReplace => !producesAnswer && !appends;

  /// The menu, grouped like the product spec: understand, rewrite, extend, ask.
  static const groups = [
    [summarize, shortSummary, extractMainIdea, bulletPoints],
    [rewrite, improve, simplify],
    [expand, continueWriting, explain],
    [ask],
  ];
}
