import 'package:ai_learning_app/features/auth/auth_repository.dart';
import 'package:ai_learning_app/features/community/community_controller.dart';
import 'package:ai_learning_app/features/community/community_models.dart';
import 'package:ai_learning_app/features/community/content_filter.dart';
import 'package:ai_learning_app/features/courses/learning_domain.dart';
import 'package:ai_learning_app/features/learning/learning_record_repository.dart';
import 'package:ai_learning_app/features/learning/models.dart';
import 'package:ai_learning_app/features/studio/studio_controller.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers.dart';

const amy = AppUser(uid: 'u-amy', email: 'amy@x.tw', displayName: 'Amy');
const ben = AppUser(uid: 'u-ben', email: 'ben@x.tw', displayName: 'Ben');
const cat = AppUser(uid: 'u-cat', email: 'cat@x.tw', displayName: 'Cat');
const mom = AppUser(
  uid: 'u-mom',
  email: 'mom@x.tw',
  displayName: 'Mom',
  role: UserRole.parent,
);
const teacher = AppUser(
  uid: 'u-tea',
  email: 't@x.tw',
  displayName: 'Ms Lin',
  role: UserRole.teacher,
);
const admin = AppUser(
  uid: 'u-adm',
  email: 'a@x.tw',
  displayName: 'Admin',
  role: UserRole.admin,
);

void main() {
  group('content filter', () {
    test('allows ordinary study talk', () {
      expect(checkContent('1/2 + 1/3 等於多少？我算出 5/6'), isNull);
      expect(checkContent('The answer is 42, in 2024.'), isNull);
    });

    test('blocks empty, long, links, contact details and insults', () {
      expect(checkContent('   '), ContentIssue.empty);
      expect(checkContent('a' * 2001), ContentIssue.tooLong);
      expect(checkContent('看 https://example.com'), ContentIssue.link);
      expect(checkContent('go to www.abc.tw'), ContentIssue.link);
      expect(checkContent('打給我 0912-345-678'), ContentIssue.personalInfo);
      expect(checkContent('打給我 ０９１２３４５６７８'), ContentIssue.personalInfo);
      expect(checkContent('mail me a.b@mail.com'), ContentIssue.personalInfo);
      expect(checkContent('加我 LINE ID'), ContentIssue.personalInfo);
      expect(checkContent('你是白痴'), ContentIssue.inappropriate);
      expect(checkContent('F U C K'), ContentIssue.inappropriate);
    });
  });

  late SharedPreferences prefs;
  late LocalLearningRecordRepository records;
  var now = DateTime(2026, 12, 1, 9);

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    records = LocalLearningRecordRepository(prefs);
    now = DateTime(2026, 12, 1, 9);
  });

  /// A controller signed in as [u], sharing the device store.
  Future<CommunityController> as(AppUser u) async {
    final c = CommunityController(
      LocalCommunityStore(prefs),
      loadRecord: records.load,
      clock: () => now,
    );
    await c.bindUser(u);
    return c;
  }

  group('forum', () {
    test('post, reply and like are seen by others', () async {
      final a = await as(amy);
      expect(
        await a.createPost(
          title: '分數加法',
          body: '異分母怎麼加？',
          domain: LearningDomain.math,
        ),
        isNull,
      );
      final b = await as(ben);
      final post = b.forum().single;
      expect(post.authorName, 'Amy');
      expect(b.forum(domain: LearningDomain.science), isEmpty);
      expect(await b.reply(post, '先通分！'), isNull);
      await b.toggleLike(post);
      final a2 = await as(amy);
      final p = a2.forum().single;
      expect(a2.visibleReplies(p).single.body, '先通分！');
      expect(p.likes, {'u-ben'});
    });

    test('unsafe text is refused with a reason', () async {
      final a = await as(amy);
      expect(
        await a.createPost(title: 'hi', body: '我的電話 0912345678'),
        Refusal.personalInfo,
      );
      expect(await a.createPost(title: '', body: 'x'), Refusal.empty);
      expect(a.forum(), isEmpty);
    });

    test('blocking hides a member everywhere and ends friendship', () async {
      final b = await as(ben);
      await b.createPost(title: 'Ben post', body: 'hello');
      final a = await as(amy);
      await a.addFriend(memberCode('u-ben'));
      await (await as(ben)).respond('u-amy', accept: true);
      final a2 = await as(amy);
      expect(a2.isFriend('u-ben'), isTrue);
      await a2.block('u-ben');
      expect(a2.forum(), isEmpty);
      expect(a2.isFriend('u-ben'), isFalse);
      expect(await (await as(ben)).addFriend(a2.myCode), Refusal.blocked);
    });
  });

  group('reports and moderation', () {
    test('three reporters hide a post until an admin decides', () async {
      await (await as(amy)).createPost(title: 'spam', body: 'buy buy buy');
      for (final u in [ben, cat]) {
        final c = await as(u);
        final p = c.forum().single;
        expect(
          await c.report(
            targetUid: p.authorUid,
            reason: ReportReason.spam,
            excerpt: p.body,
            post: p,
          ),
          isNull,
        );
        // Reporting twice does not count twice.
        expect(
          await c.report(
            targetUid: p.authorUid,
            reason: ReportReason.spam,
            excerpt: p.body,
            post: p,
          ),
          Refusal.already,
        );
      }
      expect((await as(amy)).forum(), hasLength(1));
      final m = await as(mom);
      final p = m.forum().single;
      await m.report(
        targetUid: p.authorUid,
        reason: ReportReason.spam,
        excerpt: p.body,
        post: p,
      );
      expect((await as(amy)).forum(), isEmpty, reason: 'auto-hidden');

      final learner = await as(ben);
      expect(
        await learner.moderate(learner.state.reports.first, remove: false),
        Refusal.notAllowed,
      );

      final adm = await as(admin);
      expect(adm.openReports, hasLength(3));
      await adm.moderate(adm.openReports.first, remove: false);
      expect(adm.openReports, isEmpty, reason: 'one decision covers all');
      expect((await as(amy)).forum(), hasLength(1), reason: 'restored');
    });

    test('suspended members cannot post', () async {
      await (await as(amy)).createPost(title: 't', body: 'b');
      final adm = await as(admin);
      expect(await adm.setSuspended('u-amy', true), isNull);
      final a = await as(amy);
      expect(await a.createPost(title: 't', body: 'b'), Refusal.suspended);
      expect(await a.addFriend(memberCode('u-adm')), Refusal.suspended);
    });
  });

  group('friends and chat', () {
    Future<void> befriend() async {
      final a = await as(amy);
      expect(await a.addFriend('nope00'), Refusal.notFound);
      expect(await a.addFriend(a.myCode), Refusal.self);
      expect(await a.addFriend(memberCode('u-ben').toLowerCase()), isNull);
      expect(await a.addFriend(memberCode('u-ben')), Refusal.already);
      final b = await as(ben);
      expect(b.incomingRequests, ['u-amy']);
      expect(await b.respond('u-amy', accept: true), isNull);
    }

    test('only friends can chat', () async {
      await (await as(ben)).bindUser(ben); // make Ben known
      final a = await as(amy);
      expect(await a.sendMessage('u-ben', 'hi'), Refusal.notFriends);
      await befriend();
      final a2 = await as(amy);
      expect(await a2.sendMessage('u-ben', '一起寫作業嗎？'), isNull);
      expect(await a2.sendMessage('u-ben', '0912345678'), Refusal.personalInfo);
      final b = await as(ben);
      expect(b.conversation('u-amy').single.body, '一起寫作業嗎？');
    });

    test('old messages are removed after the retention period', () async {
      await (await as(ben)).bindUser(ben);
      await befriend();
      await (await as(amy)).sendMessage('u-ben', 'old');
      now = now.add(
        CommunityController.chatRetention + const Duration(days: 1),
      );
      expect((await as(ben)).conversation('u-amy'), isEmpty);
    });

    test('a reported message disappears for the reporter', () async {
      await (await as(ben)).bindUser(ben);
      await befriend();
      await (await as(amy)).sendMessage('u-ben', 'you are slow');
      final b = await as(ben);
      final m = b.conversation('u-amy').single;
      await b.report(
        targetUid: 'u-amy',
        reason: ReportReason.bullying,
        excerpt: m.body,
        message: m,
      );
      expect(b.conversation('u-amy'), isEmpty);
      expect((await as(admin)).openReports.single.messageId, m.id);
    });
  });

  group('family', () {
    test('parent links a child after approval and can turn chat off', () async {
      final kid = await as(amy);
      await kid.bindUser(amy);
      expect(
        await (await as(ben)).requestChildLink(kid.myCode),
        Refusal.notAllowed,
        reason: 'only parent accounts',
      );
      final m = await as(mom);
      expect(await m.requestChildLink(kid.myCode), isNull);
      expect(await m.childSummary(m.myChildren.single), isNull);

      final k = await as(amy);
      await k.answerParent(k.myParents.single, approve: true);

      await records.save(
        'u-amy',
        LearningRecord(
          completedLessons: {'a/1', 'a/2'},
          attempts: [QuizAttempt(courseId: 'a', at: now, correct: 3, total: 4)],
        ),
      );
      final m2 = await as(mom);
      final s = await m2.childSummary(m2.myChildren.single);
      expect(s, (lessonsDone: 2, quizzes: 1, average: 75, mistakes: 0));

      // Chat off for the child.
      await (await as(ben)).bindUser(ben);
      await (await as(amy)).addFriend(memberCode('u-ben'));
      await (await as(ben)).respond('u-amy', accept: true);
      final m3 = await as(mom);
      await m3.setChildChat(m3.myChildren.single, false);
      expect(await (await as(amy)).sendMessage('u-ben', 'hi'), Refusal.chatOff);
      expect(await (await as(ben)).sendMessage('u-amy', 'hi'), Refusal.chatOff);
    });
  });

  group('groups and classes', () {
    test('teacher class with homework progress', () async {
      final t = await as(teacher);
      expect(await t.createGroup('五年甲班'), isNull);
      final g = t.myGroups.single;
      final a = await as(amy);
      expect(await a.joinGroup(g.code.toLowerCase()), isNull);
      expect(await a.joinGroup(g.code), Refusal.already);
      expect(await a.joinGroup('ZZZZZZ'), Refusal.notFound);
      expect(await a.createPost(title: 'Q', body: '?', groupId: g.id), isNull);
      expect(a.forum(), isEmpty, reason: 'group posts stay in the group');
      expect(a.groupPosts(g.id), hasLength(1));
      expect(
        await (await as(ben)).createPost(title: 'x', body: 'y', groupId: g.id),
        Refusal.notAllowed,
      );

      final course = starterCourses().all.first;
      final t2 = await as(teacher);
      final g2 = t2.group(g.id)!;
      expect(
        await (await as(amy)).toggleAssignment(g2, course.id),
        Refusal.notAllowed,
      );
      await t2.toggleAssignment(g2, course.id);
      await records.save(
        'u-amy',
        LearningRecord(
          completedLessons: {'${course.id}/${course.lessons.first.id}'},
        ),
      );
      expect(await t2.assignmentProgress(g2, course), {'u-amy': 1});
      expect((await as(amy)).group(g.id)!.assignments, [course.id]);
    });
  });

  group('studio', () {
    Future<StudioController> studioAs(
      AppUser u,
      InMemoryCourseRepositoryLike catalog,
    ) async {
      final s = StudioController(LocalStudioStore(prefs), catalog.repo);
      await s.bindUser(u);
      return s;
    }

    test('teacher course is published only after admin approval', () async {
      final catalog = InMemoryCourseRepositoryLike();
      final before = catalog.repo.all.length;
      expect(await (await studioAs(amy, catalog)).create(), isNull);

      final t = await studioAs(teacher, catalog);
      final d = (await t.create())!;
      expect(await t.submit(d), [
        DraftProblem.noTitle,
        DraftProblem.noSummary,
        DraftProblem.noLessons,
        DraftProblem.noQuiz,
      ]);
      d
        ..title = '認識節氣'
        ..summary = '二十四節氣入門'
        ..domain = LearningDomain.social
        ..lessons.add(const Lesson(id: 'l1', title: '立春', body: '立春是一年的開始。'))
        ..quiz.add(
          const Question(
            id: 'q1',
            type: QuestionType.single,
            prompt: '哪個節氣代表春天開始？',
            options: ['立春', '立秋'],
            answerIndex: 0,
          ),
        );
      expect(await t.submit(d), isEmpty);
      expect(d.status, DraftStatus.pending);
      expect(catalog.repo.all.length, before);

      final a = await studioAs(admin, catalog);
      final p = a.pending.single;
      expect(await a.review(p, approve: false), isFalse, reason: 'needs note');
      expect(await a.review(p, approve: false, note: '請補充例子'), isTrue);
      final t2 = await studioAs(teacher, catalog);
      expect(t2.mine.single.status, DraftStatus.rejected);
      expect(t2.mine.single.reviewNote, '請補充例子');
      expect(await t2.submit(t2.mine.single), isEmpty);

      final a2 = await studioAs(admin, catalog);
      expect(await a2.review(a2.pending.single, approve: true), isTrue);
      expect(catalog.repo.all.length, before + 1);
      final c = catalog.repo.byId(d.id)!;
      expect(c.authorName, 'Ms Lin');
      expect(c.quiz.single.checkChoice(0), isTrue);
    });

    test('unsafe course text blocks submission', () async {
      final catalog = InMemoryCourseRepositoryLike();
      final t = await studioAs(teacher, catalog);
      final d = (await t.create())!
        ..title = 'T'
        ..summary = '看 https://x.com'
        ..lessons.add(const Lesson(id: 'l', title: 'a', body: 'b'))
        ..quiz.add(
          const Question(
            id: 'q',
            type: QuestionType.fill,
            prompt: '1+1',
            answers: ['2'],
          ),
        );
      expect(await t.submit(d), [DraftProblem.content]);
    });
  });
}

/// Fresh catalog per test.
class InMemoryCourseRepositoryLike {
  final repo = starterCourses();
}
