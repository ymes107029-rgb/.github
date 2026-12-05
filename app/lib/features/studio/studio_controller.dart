import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../auth/auth_repository.dart';
import '../community/content_filter.dart';
import '../courses/learning_domain.dart';
import '../learning/course_repository.dart';
import '../learning/models.dart';

/// Life of a teacher's course (plan 6.3 and 4.3: "important material
/// must be reviewed by a person" before learners see it).
enum DraftStatus { draft, pending, published, rejected }

class CourseDraft {
  CourseDraft({
    required this.id,
    required this.authorUid,
    required this.authorName,
    this.title = '',
    this.summary = '',
    this.domain = LearningDomain.math,
    this.level = CourseLevel.elementary,
    this.minutes = 15,
    List<Lesson>? lessons,
    List<Question>? quiz,
    this.status = DraftStatus.draft,
    this.reviewNote,
    this.reviewedAt,
  }) : lessons = lessons ?? [],
       quiz = quiz ?? [];

  final String id;
  final String authorUid;
  final String authorName;
  String title;
  String summary;
  LearningDomain domain;
  CourseLevel level;
  int minutes;
  final List<Lesson> lessons;
  final List<Question> quiz;
  DraftStatus status;

  /// The reviewer's reason when a course is sent back.
  String? reviewNote;

  /// When an administrator approved or sent back the course.
  DateTime? reviewedAt;

  bool get editable =>
      status == DraftStatus.draft || status == DraftStatus.rejected;

  Course toCourse() => Course(
    id: id,
    domain: domain,
    level: level,
    title: title,
    summary: summary,
    minutes: minutes,
    lessons: List.unmodifiable(lessons),
    quiz: List.unmodifiable(quiz),
    authorName: authorName,
  );

  Map<String, Object?> toJson() => {
    ...toCourse().toJson(),
    'authorUid': authorUid,
    'authorName': authorName,
    'status': status.name,
    'reviewNote': ?reviewNote,
    'reviewedAt': ?reviewedAt?.toIso8601String(),
  };

  factory CourseDraft.fromJson(Map<String, Object?> j) {
    final c = Course.fromJson(j);
    return CourseDraft(
      id: c.id,
      authorUid: j['authorUid']! as String,
      authorName: j['authorName']! as String,
      title: c.title,
      summary: c.summary,
      domain: c.domain,
      level: c.level,
      minutes: c.minutes,
      lessons: [...c.lessons],
      quiz: [...c.quiz],
      status: DraftStatus.values.byName(j['status']! as String),
      reviewNote: j['reviewNote'] as String?,
      reviewedAt: DateTime.tryParse(j['reviewedAt'] as String? ?? ''),
    );
  }
}

/// What is missing before a course can be sent for review.
enum DraftProblem { noTitle, noSummary, noLessons, noQuiz, content }

abstract interface class StudioStore {
  Future<List<CourseDraft>> load();
  Future<void> save(List<CourseDraft> drafts);
}

class LocalStudioStore implements StudioStore {
  LocalStudioStore(this._prefs);

  static const key = 'studio.v1';
  final SharedPreferences _prefs;

  @override
  Future<List<CourseDraft>> load() async {
    final raw = _prefs.getString(key);
    if (raw == null) return [];
    return [
      for (final d in jsonDecode(raw) as List)
        CourseDraft.fromJson(d as Map<String, Object?>),
    ];
  }

  @override
  Future<void> save(List<CourseDraft> drafts) =>
      _prefs.setString(key, jsonEncode([for (final d in drafts) d.toJson()]));
}

/// Teacher course writing and administrator review. Approved courses
/// are pushed into the shared catalog.
class StudioController extends ChangeNotifier {
  StudioController(this._store, this._catalog, {DateTime Function()? clock})
    : _now = clock ?? DateTime.now;

  final StudioStore _store;
  final InMemoryCourseRepository _catalog;
  final DateTime Function() _now;

  List<CourseDraft> _drafts = [];
  AppUser? _me;
  int _seq = 0;

  Future<void> bindUser(AppUser? user) async {
    _me = user;
    _drafts = await _store.load();
    _publish();
    notifyListeners();
  }

  void _publish() => _catalog.setPublished([
    for (final d in _drafts)
      if (d.status == DraftStatus.published) d.toCourse(),
  ]);

  Future<void> _commit() async {
    await _store.save(_drafts);
    _publish();
    notifyListeners();
  }

  List<CourseDraft> get mine => [
    for (final d in _drafts.reversed)
      if (d.authorUid == _me?.uid) d,
  ];

  List<CourseDraft> get pending => [
    for (final d in _drafts)
      if (d.status == DraftStatus.pending) d,
  ];

  int get publishedCount =>
      _drafts.where((d) => d.status == DraftStatus.published).length;

  CourseDraft? byId(String id) => _drafts.where((d) => d.id == id).firstOrNull;

  String newId(String prefix) =>
      '$prefix-${_now().microsecondsSinceEpoch}-${_seq++}';

  /// Starts a new course for the signed-in teacher.
  Future<CourseDraft?> create() async {
    final me = _me;
    if (me == null || !me.isTeacher) return null;
    final d = CourseDraft(
      id: newId('t'),
      authorUid: me.uid,
      authorName: me.displayName,
    );
    _drafts.add(d);
    await _commit();
    return d;
  }

  /// Saves edits made to [d]'s fields, lessons or questions.
  Future<void> save(CourseDraft d) async {
    if (d.status == DraftStatus.rejected) d.status = DraftStatus.draft;
    await _commit();
  }

  Future<void> delete(CourseDraft d) async {
    if (d.authorUid != _me?.uid && !(_me?.isAdmin ?? false)) return;
    _drafts.remove(d);
    await _commit();
  }

  static List<DraftProblem> problems(CourseDraft d) {
    final texts = [
      d.title,
      d.summary,
      for (final l in d.lessons) ...[l.title, l.body],
      for (final q in d.quiz) ...[q.prompt, ...q.options, ...q.answers],
    ];
    return [
      if (d.title.trim().isEmpty) DraftProblem.noTitle,
      if (d.summary.trim().isEmpty) DraftProblem.noSummary,
      if (d.lessons.isEmpty) DraftProblem.noLessons,
      if (d.quiz.isEmpty) DraftProblem.noQuiz,
      if (texts.any(
        (t) => t.trim().isNotEmpty && checkContent(t, maxLength: 20000) != null,
      ))
        DraftProblem.content,
    ];
  }

  /// Sends the course to the review queue.
  Future<List<DraftProblem>> submit(CourseDraft d) async {
    final p = problems(d);
    if (p.isNotEmpty || !d.editable || d.authorUid != _me?.uid) return p;
    d
      ..status = DraftStatus.pending
      ..reviewNote = null;
    await _commit();
    return const [];
  }

  /// Administrator decision. A rejection must say why.
  Future<bool> review(
    CourseDraft d, {
    required bool approve,
    String? note,
  }) async {
    if (!(_me?.isAdmin ?? false) || d.status != DraftStatus.pending) {
      return false;
    }
    if (!approve && (note == null || note.trim().isEmpty)) return false;
    d
      ..status = approve ? DraftStatus.published : DraftStatus.rejected
      ..reviewNote = approve ? null : note!.trim()
      ..reviewedAt = _now();
    await _commit();
    return true;
  }

  /// Account deletion: drafts are removed; published courses stay for
  /// learners but no longer name the author.
  Future<void> deleteMyData() async {
    final me = _me?.uid;
    if (me == null) return;
    for (final (i, d) in _drafts.indexed.toList().reversed) {
      if (d.authorUid != me) continue;
      if (d.status == DraftStatus.published) {
        _drafts[i] = CourseDraft.fromJson({
          ...d.toJson(),
          'authorUid': '',
          'authorName': '—',
        });
      } else {
        _drafts.removeAt(i);
      }
    }
    await _commit();
  }

  /// Takes a published course back down (administrators only).
  Future<void> unpublish(CourseDraft d) async {
    if (!(_me?.isAdmin ?? false)) return;
    d.status = DraftStatus.draft;
    await _commit();
  }
}
