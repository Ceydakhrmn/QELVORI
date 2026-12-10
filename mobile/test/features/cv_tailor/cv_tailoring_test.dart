import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qelvori/features/cv_tailor/data/cv_tailor_api.dart';
import 'package:qelvori/features/cv_tailor/domain/cv_keywords.dart';
import 'package:qelvori/features/cv_tailor/domain/cv_tailoring.dart';

import '../../support/fakes.dart';

void main() {
  group('keywords, as the server counts them', () {
    test('case and punctuation do not matter', () {
      expect(containsKeyword('Built services with NodeJS.', 'Node.js'), isTrue);
      expect(containsKeyword('Built services with Node.js, Express', 'nodejs'), isTrue);
      expect(containsKeyword('Built services with node js', 'Node.js'), isTrue);
      expect(containsKeyword('Designed REST APIs and a REST API gateway', 'rest api'), isTrue);
      expect(containsKeyword('A full stack developer', 'Full-stack'), isTrue);
      expect(containsKeyword('CI/CD pipelines', 'CI/CD'), isTrue);
      expect(containsKeyword('Skills: C++, C#, Go', 'C++'), isTrue);
    });

    test('whole words only, and accents fold', () {
      expect(containsKeyword('Five years of JavaScript', 'Java'), isFalse);
      expect(containsKeyword('Skills: C, Go', 'C++'), isFalse);
      expect(containsKeyword('İLERİ DÜZEY İngilizce', 'ileri düzey ingilizce'), isTrue);
      expect(keywordTokens('Node.js, İş-Analizi'), ['nodejs', 'isanalizi']);
    });

    test('the score is the share of keywords found', () {
      const keywords = ['Java', 'Spring Boot', 'PostgreSQL'];
      const cv = 'Java developer. Built Spring Boot services.';
      expect(keywordScore(cv, keywords), 67);
      expect(missingKeywords(cv, keywords), ['PostgreSQL']);
      expect(keywordScore('$cv Tuned PostgreSQL.', keywords), 100);
      expect(keywordScore(cv, const []), 0);
    });
  });

  group('the review', () {
    test('only accepted edits reach the CV, in the user\'s words when they wrote their own', () {
      final tailoring = sampleCvTailoring();
      var review = CvReview(tailoring);
      expect(review.finalMarkdown, sampleCv);
      expect(review.currentScore, 60);

      review = review.decide(tailoring.edits[0], EditDecision.accepted);
      review = review.decide(tailoring.edits[1], EditDecision.rejected);
      review = review.rewrite(tailoring.edits[2], 'Java, Spring Boot, Docker, Python, Git');

      expect(review.accepted.map((e) => e.id), ['e1', 'e3']);
      expect(
        review.finalMarkdown,
        sampleCv
            .replaceFirst(
              'Backend developer who builds reliable web services.',
              'Java backend developer who builds reliable REST API services.',
            )
            .replaceFirst('Python, Docker, Java, Spring Boot', 'Java, Spring Boot, Docker, Python, Git'),
      );
      expect(review.finalMarkdown, contains('Wrote services in Java for the payments team.'));
      expect(review.currentScore, 80);
      expect(review.missingNow, ['Kubernetes']);
    });

    test('accept all applies every suggestion', () {
      final review = CvReview(sampleCvTailoring()).acceptAll();
      expect(review.accepted, hasLength(3));
      expect(review.finalMarkdown, contains('Built Java REST API services for the payments team.'));
      expect(review.currentScore, 80);
    });

    test('ATS warnings are read from the JSON, blanks left out', () {
      final tailoring = CvTailoring.fromJson({
        'extractedJobSummary': {'role': 'Dev', 'keywords': <String>[]},
        'edits': <Object>[],
        'originalCvMarkdown': 'CV',
        'atsWarnings': ['Remove the skill bars.', '  ', 'Add a GitHub link. '],
      });
      expect(tailoring.atsWarnings, ['Remove the skill bars.', 'Add a GitHub link.']);
    });

    test('placeholders left in accepted changes are found; links and rejected changes are not', () {
      final tailoring = sampleCvTailoring();
      var review = CvReview(tailoring);
      expect(review.placeholders, isEmpty);

      review = review
          .rewrite(tailoring.edits[1], 'Built Java services for payments, cutting latency by [X% faster].')
          .rewrite(tailoring.edits[0], 'Backend developer ([GitHub](https://github.com/c)) serving [number of users].')
          .rewrite(tailoring.edits[2], 'Java, [X% faster]');
      // in CV order, each once; the Markdown link is not a gap
      expect(review.placeholders, ['[number of users]', '[X% faster]']);

      review = review.decide(tailoring.edits[0], EditDecision.rejected);
      expect(review.placeholders, ['[X% faster]']);
    });

    test('the answer is read from the server\'s JSON', () {
      final tailoring = CvTailoring.fromJson({
        'extractedJobSummary': {
          'role': 'Data Analyst',
          'keywords': ['SQL', 'Tableau'],
        },
        'matchScoreBefore': 50,
        'matchScoreAfter': 100,
        'missingKeywords': <String>[],
        'edits': [
          {
            'id': 'e1',
            'section': 'Skills',
            'originalText': 'Excel, SQL',
            'suggestedText': 'SQL, Tableau, Excel',
            'reason': 'Puts SQL first.',
            'start': 8,
            'end': 18,
          },
        ],
        'originalCvMarkdown': 'Skills: Excel, SQL',
        'tailoredFullMarkdown': 'Skills: SQL, Tableau, Excel',
      });
      expect(tailoring.role, 'Data Analyst');
      expect(tailoring.edits.single.start, 8);
      // an older server sends no ATS warnings
      expect(tailoring.atsWarnings, isEmpty);
      expect(CvReview(tailoring).acceptAll().finalMarkdown, 'Skills: SQL, Tableau, Excel');
    });
  });

  test('the form carries the text fields and the picked files', () {
    final form = cvTailorForm(
      CvTailorInput(
        jobPostingText: '  Java role ',
        jobPostingImage: CvUpload(name: 'posting.png', bytes: Uint8List.fromList([1, 2])),
        cvFile: CvUpload(name: 'cv.pdf', bytes: Uint8List.fromList([3])),
      ),
    );
    expect(form.fields.map((f) => '${f.key}=${f.value}'), ['jobPostingText=Java role']);
    expect(form.files.map((f) => '${f.key}:${f.value.filename}'), ['jobPostingImage:posting.png', 'cvFile:cv.pdf']);

    final pasted = cvTailorForm(const CvTailorInput(jobPostingText: 'x', cvMarkdown: '# CV'));
    expect(pasted.fields.map((f) => f.key), ['jobPostingText', 'cvMarkdown']);
    expect(pasted.files, isEmpty);
    expect(MultipartFile, isNotNull);
  });
}
