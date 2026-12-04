import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';

import '../learning/course_repository.dart';
import '../learning/models.dart';

class TutorTurn {
  const TutorTurn({required this.fromUser, required this.text});
  final bool fromUser;
  final String text;
}

class TutorImage {
  const TutorImage({required this.bytes, required this.mediaType});
  final Uint8List bytes;
  final String mediaType;
}

sealed class TutorOutcome {
  const TutorOutcome();
}

class TutorReply extends TutorOutcome {
  const TutorReply(this.text, {this.remaining});
  final String text;
  final int? remaining;
}

/// No AI available: the related lessons found in the bundled courses.
class TutorOffline extends TutorOutcome {
  const TutorOffline(this.suggestions);
  final List<({Course course, int lessonIndex})> suggestions;
}

class TutorDeclined extends TutorOutcome {
  const TutorDeclined();
}

enum TutorProblem { quota, busy, network }

class TutorFailed extends TutorOutcome {
  const TutorFailed(this.problem);
  final TutorProblem problem;
}

class AiGrade {
  const AiGrade({required this.correct, required this.feedback});
  final bool correct;
  final String feedback;
}

/// Everything the app asks of the AI tutor (plan section 2.2 / 4).
abstract interface class TutorService {
  /// False when answers come from the offline fallback.
  bool get isOnline;

  Future<TutorOutcome> ask({
    required List<TutorTurn> turns,
    required CourseLevel stage,
    required Locale locale,
    TutorImage? image,
  });

  /// AI grading of an open answer; null when unavailable.
  Future<AiGrade?> grade({
    required Question question,
    required String answer,
    required CourseLevel stage,
    required Locale locale,
  });
}

/// The language code the backend expects for [locale].
String tutorLocale(Locale locale) => switch (locale.languageCode) {
  'zh' =>
    locale.scriptCode == 'Hans' ||
            (locale.scriptCode == null && locale.countryCode == 'CN')
        ? 'zh-Hans'
        : 'zh-Hant',
  'ja' || 'ko' || 'en' => locale.languageCode,
  _ => 'en',
};

/// Works with no network or backend: finds related lessons by keyword.
class OfflineTutorService implements TutorService {
  OfflineTutorService(this.courses);

  final CourseRepository courses;

  @override
  bool get isOnline => false;

  /// Two-character pieces for CJK text, whole words for the rest.
  static Set<String> keywords(String text) {
    final out = <String>{};
    final lower = text.toLowerCase();
    for (final m in RegExp(r'[a-z0-9]{3,}').allMatches(lower)) {
      out.add(m[0]!);
    }
    for (final run in RegExp(r'[぀-ヿ㐀-鿿가-힯]+').allMatches(lower)) {
      final s = run[0]!;
      for (var i = 0; i + 1 < s.length; i++) {
        out.add(s.substring(i, i + 2));
      }
    }
    return out;
  }

  @override
  Future<TutorOutcome> ask({
    required List<TutorTurn> turns,
    required CourseLevel stage,
    required Locale locale,
    TutorImage? image,
  }) async {
    final words = keywords(turns.last.text);
    final scored = <({Course course, int lessonIndex, int score})>[];
    for (final c in courses.all) {
      for (final (i, l) in c.lessons.indexed) {
        final hay = '${c.title} ${l.title} ${l.title} ${l.body}'.toLowerCase();
        final score = words.where(hay.contains).length;
        if (score > 0) scored.add((course: c, lessonIndex: i, score: score));
      }
    }
    scored.sort((a, b) => b.score.compareTo(a.score));
    return TutorOffline([
      for (final s in scored.take(3))
        (course: s.course, lessonIndex: s.lessonIndex),
    ]);
  }

  @override
  Future<AiGrade?> grade({
    required Question question,
    required String answer,
    required CourseLevel stage,
    required Locale locale,
  }) async => null;
}

/// Calls the `tutorChat` / `gradeShortAnswer` Cloud Functions through the
/// callable-function HTTPS protocol. Needs a Firebase ID token (and, in
/// production, an App Check token), so it is used only once Firebase is
/// configured; see docs/DEVELOPMENT.md.
class CloudTutorService implements TutorService {
  CloudTutorService({
    required this.baseUrl,
    required this.idToken,
    this.appCheckToken,
    http.Client? client,
  }) : _http = client ?? http.Client();

  /// e.g. `https://asia-east1-<project>.cloudfunctions.net`
  final String baseUrl;
  final Future<String?> Function() idToken;
  final Future<String?> Function()? appCheckToken;
  final http.Client _http;

  @override
  bool get isOnline => true;

  Future<Map<String, Object?>> _call(
    String name,
    Map<String, Object?> data,
  ) async {
    final token = await idToken();
    final appCheck = await appCheckToken?.call();
    final res = await _http
        .post(
          Uri.parse('$baseUrl/$name'),
          headers: {
            'Content-Type': 'application/json',
            'Authorization': ?(token == null ? null : 'Bearer $token'),
            'X-Firebase-AppCheck': ?appCheck,
          },
          body: jsonEncode({'data': data}),
        )
        .timeout(const Duration(seconds: 90));
    final body = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, Object?>;
    if (body['error'] case {'status': final String status}) {
      throw _CallableError(status);
    }
    return (body['result'] as Map).cast<String, Object?>();
  }

  @override
  Future<TutorOutcome> ask({
    required List<TutorTurn> turns,
    required CourseLevel stage,
    required Locale locale,
    TutorImage? image,
  }) async {
    try {
      final r = await _call('tutorChat', {
        'stage': stage.name,
        'locale': tutorLocale(locale),
        'turns': [
          for (final t in turns.reversed.take(20).toList().reversed)
            {'role': t.fromUser ? 'user' : 'assistant', 'text': t.text},
        ],
        if (image != null)
          'image': {
            'mediaType': image.mediaType,
            'base64': base64Encode(image.bytes),
          },
      });
      final remaining = r['remaining'] as int?;
      return r['kind'] == 'reply'
          ? TutorReply(r['text']! as String, remaining: remaining)
          : const TutorDeclined();
    } on _CallableError catch (e) {
      return TutorFailed(switch (e.status) {
        'RESOURCE_EXHAUSTED' => TutorProblem.quota,
        'UNAVAILABLE' => TutorProblem.busy,
        _ => TutorProblem.network,
      });
    } on Exception {
      return const TutorFailed(TutorProblem.network);
    }
  }

  @override
  Future<AiGrade?> grade({
    required Question question,
    required String answer,
    required CourseLevel stage,
    required Locale locale,
  }) async {
    try {
      final r = await _call('gradeShortAnswer', {
        'stage': stage.name,
        'locale': tutorLocale(locale),
        'question': question.prompt,
        'reference': question.reference ?? '',
        'answer': answer,
      });
      final g = r['grade'];
      if (g is! Map) return null;
      return AiGrade(
        correct: g['correct'] == true,
        feedback: '${g['feedback'] ?? ''}',
      );
    } on Exception {
      return null;
    }
  }
}

class _CallableError implements Exception {
  const _CallableError(this.status);
  final String status;
}
