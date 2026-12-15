import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_exception.dart';
import '../../ai/data/ai_repository.dart';
import '../../ai/domain/assistant_answer.dart';
import '../../guest/data/guest_providers.dart';
import '../../guest/domain/guest_limits.dart';
import '../../guest/presentation/upgrade_prompt.dart';
import '../../premium/presentation/see_premium.dart';

/// One exchange in the conversation: a question and, once it arrives, the answer or an error.
class AssistantTurn {
  const AssistantTurn({required this.question, required this.scope, this.answer, this.error, this.dailyLimit = false});

  final String question;
  final AssistantScope scope;
  final AssistantAnswer? answer;
  final String? error;

  /// The error says today's AI uses are spent.
  final bool dailyLimit;

  bool get waiting => answer == null && error == null;
}

class AssistantState {
  const AssistantState({this.scope = AssistantScope.myKnowledge, this.turns = const []});

  final AssistantScope scope;
  final List<AssistantTurn> turns;

  bool get busy => turns.isNotEmpty && turns.last.waiting;

  AssistantState copyWith({AssistantScope? scope, List<AssistantTurn>? turns}) =>
      AssistantState(scope: scope ?? this.scope, turns: turns ?? this.turns);
}

/// The conversation with the assistant. It lives only while the screen is open; nothing is stored.
class AssistantController extends Notifier<AssistantState> {
  @override
  // a guest has no notes on the server to ask about, so starts with a general question
  AssistantState build() =>
      ref.read(isGuestProvider) ? const AssistantState(scope: AssistantScope.general) : const AssistantState();

  void setScope(AssistantScope scope) {
    if (scope == AssistantScope.myKnowledge && ref.read(isGuestProvider)) {
      ref.read(upgradePromptProvider.notifier).show(GuestFeature.myKnowledge);
      return;
    }
    state = state.copyWith(scope: scope);
  }

  Future<void> ask(String question) async {
    final text = question.trim();
    if (text.isEmpty || state.busy) {
      return;
    }
    final turn = AssistantTurn(question: text, scope: state.scope);
    state = state.copyWith(turns: [...state.turns, turn]);
    await _answer(state.turns.length - 1);
  }

  /// Asks the question of the turn at [index] again.
  Future<void> retry(int index) async {
    if (state.busy || index < 0 || index >= state.turns.length) {
      return;
    }
    final turn = state.turns[index];
    _replace(index, AssistantTurn(question: turn.question, scope: turn.scope));
    await _answer(index);
  }

  void clear() => state = state.copyWith(turns: const []);

  Future<void> _answer(int index) async {
    final turn = state.turns[index];
    try {
      final answer = await ref.read(aiRepositoryProvider).ask(turn.question, turn.scope);
      _replace(index, AssistantTurn(question: turn.question, scope: turn.scope, answer: answer));
    } catch (e) {
      _replace(
        index,
        AssistantTurn(
          question: turn.question,
          scope: turn.scope,
          error: ApiException.from(e).message,
          dailyLimit: isDailyAiLimit(e),
        ),
      );
    } finally {
      ref.invalidate(aiUsageProvider);
    }
  }

  void _replace(int index, AssistantTurn turn) {
    if (index >= state.turns.length) {
      return; // the chat was cleared meanwhile
    }
    state = state.copyWith(turns: [...state.turns]..[index] = turn);
  }
}

final assistantProvider = NotifierProvider.autoDispose<AssistantController, AssistantState>(AssistantController.new);
