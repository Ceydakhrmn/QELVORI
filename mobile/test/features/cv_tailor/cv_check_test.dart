import 'package:flutter_test/flutter_test.dart';
import 'package:qelvori/features/cv_tailor/domain/cv_check.dart';

import '../../support/fakes.dart';

void main() {
  group('looksLikeCv', () {
    test('a CV with sections is one', () {
      expect(looksLikeCv(sampleCv), isTrue);
    });

    test('a Turkish CV with accents is one', () {
      const cv =
          'Ceyda Kahraman\nÖZET\nYazılım mühendisi; Java ve Flutter ile mobil ve backend uygulamaları '
          'geliştiriyorum.\nİŞ DENEYİMİ\nYazılım Geliştirici, Ayzit\nEĞİTİM\nBilgisayar Mühendisliği';
      expect(looksLikeCv(cv), isTrue);
    });

    test('contact details and dates count without section names', () {
      const cv =
          'Deniz Yilmaz · deniz@example.com · +90 532 123 45 67\n'
          'Backend Developer at Acme, 2021 – Present: payments services in Java for a team of eight.\n'
          'Intern at Beta, 2020 - 2021: tested the Android app and wrote release notes.';
      expect(looksLikeCv(cv), isTrue);
    });

    test('weekend plans, a shopping list and a short text are not', () {
      const plans =
          'Saturday: farmers market, then a long walk by the sea with the dog. Sunday: finish the book, '
          'call grandma, cook lentil soup for the week and water the plants on the balcony.';
      expect(looksLikeCv(plans), isFalse);
      expect(looksLikeCv('Milk, eggs, bread'), isFalse);
      // CV words alone are not enough when the text is too short
      expect(looksLikeCv('Experience, Education, Skills'), isFalse);
    });

    test('one signal alone is not enough', () {
      final meeting =
          'Meeting notes: we talked about the onboarding experience of the app for a long time. '
          '${'The team agreed to keep the first screen simple and to test it with five people next week. ' * 2}';
      expect(looksLikeCv(meeting), isFalse);
    });
  });
}
