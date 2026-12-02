import 'package:flutter_test/flutter_test.dart';
import 'package:qelvori/features/telemetry/data/telemetry_store.dart';
import 'package:qelvori/features/telemetry/domain/writing_tracker.dart';
import 'package:qelvori/features/telemetry/presentation/writing_xray.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// A tracker with a clock the test moves by hand.
class _Clock {
  DateTime now = DateTime(2026, 12, 2, 9);
  void wait(Duration d) => now = now.add(d);
}

void main() {
  group('pauses', () {
    test('a gap of 5 seconds or more is hesitation on the line being written next', () {
      final clock = _Clock();
      final tracker = WritingTracker('', now: () => clock.now);

      tracker.onChanged('First');
      clock.wait(const Duration(seconds: 4));
      tracker.onChanged('First line');
      clock.wait(const Duration(seconds: 38));
      tracker.onChanged('First line\nS');

      expect(tracker.lines[0].pauseMs, 0, reason: '4 s is only a breath');
      expect(tracker.lines[1].pauseMs, 38000);
      expect(tracker.hasChanges, isTrue);
    });

    test('one gap counts at most 2 minutes', () {
      final clock = _Clock();
      final tracker = WritingTracker('', now: () => clock.now);

      tracker.onChanged('a');
      clock.wait(const Duration(minutes: 15));
      tracker.onChanged('ab');

      expect(tracker.lines[0].pauseMs, const Duration(minutes: 2).inMilliseconds);
    });

    test('time away from the editor is not hesitation', () {
      final clock = _Clock();
      final tracker = WritingTracker('', now: () => clock.now);

      tracker.onChanged('a');
      tracker.pause();
      clock.wait(const Duration(minutes: 1));
      tracker.onChanged('ab');

      expect(tracker.lines[0].pauseMs, 0);
    });
  });

  group('deleting and rewriting', () {
    test('deleted characters are counted on their line', () {
      final tracker = WritingTracker('Title\nSome words');

      tracker.onChanged('Title\nSome wor');
      tracker.onChanged('Title\nSome wo');

      expect(tracker.lines[0].backspaces, 0);
      expect(tracker.lines[1].backspaces, 3);
      expect(tracker.lines[1].rewrites, 0);
    });

    test('deleting 5 characters or more and writing again is a rewrite; a small fix is not', () {
      final tracker = WritingTracker('The quick fox');

      // a typo: 4 characters back, then typing
      tracker.onChanged('The quick');
      tracker.onChanged('The quick!');
      expect(tracker.lines[0].rewrites, 0);

      // a real rewrite: a whole word, one key at a time
      var text = 'The quick!';
      for (var i = 0; i < 6; i++) {
        text = text.substring(0, text.length - 1);
        tracker.onChanged(text);
      }
      tracker.onChanged('${text}slow');

      expect(tracker.lines[0].rewrites, 1);
      expect(tracker.lines[0].backspaces, 4 + 6);
    });

    test('typing over a selected phrase of 5 characters or more is a rewrite', () {
      final tracker = WritingTracker('I love cats\nCall Mehmet today');

      tracker.onChanged('I love dogs\nCall Mehmet today');
      expect(tracker.lines[0].rewrites, 0, reason: 'only 3 characters replaced');

      tracker.onChanged('I love dogs\nCall Ayşe today');
      expect(tracker.lines[1].rewrites, 1);
    });
  });

  group('lines', () {
    test('lines added above keep each line with its own numbers', () {
      final clock = _Clock();
      final tracker = WritingTracker('Alpha\nBeta', now: () => clock.now);
      tracker.onChanged('Alpha\nBet');
      expect(tracker.lines[1].backspaces, 1);

      tracker.onChanged('New\nAlpha\nBet');
      tracker.onChanged('Alpha\nBet');

      expect(tracker.lines.map((l) => l.text), ['Alpha', 'Bet']);
      expect(tracker.lines[1].backspaces, 1);
    });

    test('changes the app makes itself are not counted', () {
      final clock = _Clock();
      final tracker = WritingTracker('Plan', now: () => clock.now);
      tracker.onChanged('Pla');
      clock.wait(const Duration(seconds: 30));

      tracker.sync(':::context[evening]\nPla\n:::');

      expect(tracker.lines.map((l) => l.text), [':::context[evening]', 'Pla', ':::']);
      expect(tracker.lines.every((l) => l.pauseMs == 0), isTrue);
    });

    test('a reopened note finds its stats by the text of each line', () {
      final tracker = WritingTracker(
        'Intro\nMoved line\nNew line',
        stored: [LineStats('Moved line', pauseMs: 9000, rewrites: 2), LineStats('Gone', backspaces: 3)],
      );

      expect(tracker.lines[1].pauseMs, 9000);
      expect(tracker.lines[1].rewrites, 2);
      expect(tracker.recorded.map((l) => l.text), ['Moved line']);
    });
  });

  group('TelemetryStore', () {
    setUp(() => SharedPreferences.setMockInitialValues({}));

    test('keeps a note\'s X-ray under telemetry_<noteId> and forgets it on delete', () async {
      const store = TelemetryStore();
      await store.save('n1', [LineStats('Hello', pauseMs: 6000, backspaces: 2, rewrites: 1)]);

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('telemetry_n1'), isNotNull);
      final loaded = await store.load('n1');
      expect(loaded.single.text, 'Hello');
      expect(loaded.single.pauseMs, 6000);
      expect(loaded.single.rewrites, 1);

      await store.delete('n1');
      expect(prefs.getString('telemetry_n1'), isNull);
      expect(await store.load('n1'), isEmpty);
    });

    test('broken data is ignored instead of breaking the editor', () async {
      SharedPreferences.setMockInitialValues({'telemetry_n1': 'not json'});
      expect(await const TelemetryStore().load('n1'), isEmpty);
    });
  });

  group('what the X-ray says', () {
    test('messages', () {
      expect(
        xrayMessage(LineStats('a', pauseMs: 38000, rewrites: 4)),
        'You thought for 38 s on this line and rewrote it 4 times.',
      );
      expect(xrayMessage(LineStats('a', pauseMs: 125000)), 'You thought for 2 min 5 s on this line.');
      expect(xrayMessage(LineStats('a', rewrites: 1)), 'You rewrote this line once.');
      expect(xrayMessage(LineStats('a', backspaces: 3)), 'You deleted 3 characters on this line.');
      expect(xrayMessage(LineStats('a')), 'You wrote this line in one go.');
    });

    test('heat levels go from 1 to 4 relative to the hottest line', () {
      final hottest = LineStats('a', pauseMs: 40000);
      expect(heatLevel(LineStats('b'), hottest.score), 0);
      expect(heatLevel(LineStats('c', pauseMs: 5000), hottest.score), 1);
      expect(heatLevel(LineStats('d', pauseMs: 20000), hottest.score), 2);
      expect(heatLevel(hottest, hottest.score), 4);
    });
  });
}
