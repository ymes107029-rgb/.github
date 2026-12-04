import 'dart:convert';

import 'package:ai_learning_app/features/learning/models.dart';
import 'package:ai_learning_app/features/tutor/tutor_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers.dart';

void main() {
  group('OfflineTutorService', () {
    final offline = OfflineTutorService(starterCourses());

    Future<List<String>> suggest(String q) async {
      final r = await offline.ask(
        turns: [TutorTurn(fromUser: true, text: q)],
        stage: CourseLevel.elementary,
        locale: const Locale('en'),
      ) as TutorOffline;
      return [for (final s in r.suggestions) '${s.course.id}/${s.lessonIndex}'];
    }

    test('keywords: CJK pairs and latin words', () {
      expect(OfflineTutorService.keywords('分數相加'), {'分數', '數相', '相加'});
      expect(OfflineTutorService.keywords('the BE verbs'), {'the', 'verbs'});
    });

    test('finds the most related lesson first', () async {
      expect((await suggest('異分母的分數要怎麼通分？')).first, 'math-fractions/2');
      expect(
        (await suggest('冰塊熔化是什麼'))..retainWhere((s) => s.startsWith('science')),
        isNotEmpty,
      );
      expect(await suggest('zzz'), isEmpty);
    });

    test('never grades', () async {
      expect(
        await offline.grade(
          question: starterCourses().all.first.quiz.last,
          answer: 'x',
          stage: CourseLevel.adult,
          locale: const Locale('en'),
        ),
        isNull,
      );
    });
  });

  test('tutorLocale maps app locales to backend codes', () {
    expect(
      tutorLocale(
        const Locale.fromSubtags(
          languageCode: 'zh',
          scriptCode: 'Hant',
          countryCode: 'TW',
        ),
      ),
      'zh-Hant',
    );
    expect(
      tutorLocale(
        const Locale.fromSubtags(
          languageCode: 'zh',
          scriptCode: 'Hans',
          countryCode: 'CN',
        ),
      ),
      'zh-Hans',
    );
    expect(tutorLocale(const Locale('zh', 'CN')), 'zh-Hans');
    expect(tutorLocale(const Locale('ja')), 'ja');
    expect(tutorLocale(const Locale('fr')), 'en');
  });

  group('CloudTutorService', () {
    late http.Request lastRequest;

    CloudTutorService service(http.Response Function(http.Request) handler) =>
        CloudTutorService(
          baseUrl: 'https://example.test',
          idToken: () async => 'id-token',
          client: MockClient((req) async {
            lastRequest = req;
            return handler(req);
          }),
        );

    Future<TutorOutcome> ask(CloudTutorService s, {TutorImage? image}) => s.ask(
      turns: const [
        TutorTurn(fromUser: true, text: 'a'),
        TutorTurn(fromUser: false, text: 'b'),
        TutorTurn(fromUser: true, text: 'c'),
      ],
      stage: CourseLevel.junior,
      locale: const Locale('en'),
      image: image,
    );

    http.Response json(Object body, [int status = 200]) => http.Response(
      jsonEncode(body),
      status,
      headers: {'content-type': 'application/json; charset=utf-8'},
    );

    test('sends the callable protocol and reads a reply', () async {
      final s = service(
        (_) => json({
          'result': {'kind': 'reply', 'text': '好', 'remaining': 3},
        }),
      );
      final r = await ask(
        s,
        image: TutorImage(bytes: utf8.encode('img'), mediaType: 'image/png'),
      );
      expect(
        r,
        isA<TutorReply>()
            .having((r) => r.text, 'text', '好')
            .having((r) => r.remaining, 'remaining', 3),
      );
      expect(lastRequest.url.toString(), 'https://example.test/tutorChat');
      expect(lastRequest.headers['Authorization'], 'Bearer id-token');
      final data = (jsonDecode(lastRequest.body) as Map)['data'] as Map;
      expect(data['stage'], 'junior');
      expect(data['locale'], 'en');
      expect((data['turns'] as List).map((t) => t['role']), [
        'user',
        'assistant',
        'user',
      ]);
      expect(data['image'], {
        'mediaType': 'image/png',
        'base64': base64Encode(utf8.encode('img')),
      });
    });

    test('maps backend errors', () async {
      expect(
        await ask(
          service(
            (_) => json({
              'error': {'status': 'RESOURCE_EXHAUSTED', 'message': 'x'},
            }, 429),
          ),
        ),
        isA<TutorFailed>().having(
          (f) => f.problem,
          'problem',
          TutorProblem.quota,
        ),
      );
      expect(
        await ask(
          service(
            (_) => json({
              'error': {'status': 'UNAVAILABLE'},
            }, 503),
          ),
        ),
        isA<TutorFailed>().having(
          (f) => f.problem,
          'problem',
          TutorProblem.busy,
        ),
      );
      expect(
        await ask(
          service(
            (_) => json({
              'result': {'kind': 'declined', 'remaining': 1},
            }),
          ),
        ),
        isA<TutorDeclined>(),
      );
      expect(
        await ask(service((_) => throw http.ClientException('offline'))),
        isA<TutorFailed>().having(
          (f) => f.problem,
          'problem',
          TutorProblem.network,
        ),
      );
    });

    test('grade parses the verdict and tolerates failure', () async {
      final q = starterCourses().byId('math-fractions')!.quiz.last;
      final ok = service(
        (_) => json({
          'result': {
            'grade': {'correct': true, 'feedback': 'Good'},
            'remaining': 2,
          },
        }),
      );
      final g = await ok.grade(
        question: q,
        answer: 'x',
        stage: CourseLevel.elementary,
        locale: const Locale('en'),
      );
      expect(g?.correct, isTrue);
      expect(g?.feedback, 'Good');
      final data = (jsonDecode(lastRequest.body) as Map)['data'] as Map;
      expect(data['reference'], q.reference);
      final none = service(
        (_) => json({
          'result': {'grade': null},
        }),
      );
      expect(
        await none.grade(
          question: q,
          answer: 'x',
          stage: CourseLevel.elementary,
          locale: const Locale('en'),
        ),
        isNull,
      );
      final err = service(
        (_) => json({
          'error': {'status': 'INTERNAL'},
        }, 500),
      );
      expect(
        await err.grade(
          question: q,
          answer: 'x',
          stage: CourseLevel.elementary,
          locale: const Locale('en'),
        ),
        isNull,
      );
    });
  });
}
