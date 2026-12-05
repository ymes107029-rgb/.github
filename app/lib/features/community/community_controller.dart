import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../auth/auth_repository.dart';
import '../courses/learning_domain.dart';
import '../learning/models.dart';
import 'community_models.dart';
import 'content_filter.dart';

/// Where community data lives.
///
/// The local store keeps one shared copy on the device, so several test
/// accounts signed in one after another can see each other's posts. The
/// Firestore version splits it into the collections in
/// firebase/firestore.rules, and moderation runs in Cloud Functions.
abstract interface class CommunityStore {
  Future<CommunityState> load();
  Future<void> save(CommunityState state);
}

class LocalCommunityStore implements CommunityStore {
  LocalCommunityStore(this._prefs);

  static const key = 'community.v1';
  final SharedPreferences _prefs;

  @override
  Future<CommunityState> load() async {
    final raw = _prefs.getString(key);
    return raw == null
        ? CommunityState()
        : CommunityState.fromJson(jsonDecode(raw) as Json);
  }

  @override
  Future<void> save(CommunityState state) =>
      _prefs.setString(key, jsonEncode(state.toJson()));
}

/// Why an action was not done. Null from an action means it worked.
enum Refusal {
  empty,
  tooLong,
  personalInfo,
  link,
  inappropriate,
  suspended,
  notFound,
  self,
  already,
  notFriends,
  chatOff,
  blocked,
  notAllowed,
}

Refusal _fromIssue(ContentIssue i) => switch (i) {
  ContentIssue.empty => Refusal.empty,
  ContentIssue.tooLong => Refusal.tooLong,
  ContentIssue.personalInfo => Refusal.personalInfo,
  ContentIssue.link => Refusal.link,
  ContentIssue.inappropriate => Refusal.inappropriate,
};

/// Progress summary of one learner, for parents and teachers.
typedef LearnerSummary = ({
  int lessonsDone,
  int quizzes,
  int? average,
  int mistakes,
});

LearnerSummary summarize(LearningRecord r) {
  final a = r.attempts;
  return (
    lessonsDone: r.completedLessons.length,
    quizzes: a.length,
    average: a.isEmpty
        ? null
        : (a.fold<double>(0, (s, x) => s + x.correct / x.total) /
                  a.length *
                  100)
              .round(),
    mistakes: r.mistakes.length,
  );
}

class CommunityController extends ChangeNotifier {
  CommunityController(
    this._store, {
    required this.loadRecord,
    DateTime Function()? clock,
  }) : _now = clock ?? DateTime.now;

  final CommunityStore _store;
  final DateTime Function() _now;

  /// Reads another learner's progress, for family and class views.
  final Future<LearningRecord> Function(String uid) loadRecord;

  /// Distinct reporters needed to hide content before a moderator looks.
  static const autoHideReports = 3;

  /// Chat messages are kept this long (plan 12.3: retention limits).
  static const chatRetention = Duration(days: 180);

  CommunityState _s = CommunityState();
  AppUser? _me;
  int _seq = 0;

  AppUser? get me => _me;
  CommunityState get state => _s;

  Future<void> bindUser(AppUser? user) async {
    _me = user;
    _s = await _store.load();
    final cutoff = _now().subtract(chatRetention);
    _s.messages.removeWhere((m) => m.at.isBefore(cutoff));
    if (user != null) {
      final p = _s.profiles[user.uid];
      if (p == null) {
        _s.profiles[user.uid] = MemberProfile(
          uid: user.uid,
          name: user.displayName,
          role: user.role.name,
        );
      } else {
        p
          ..name = user.displayName
          ..role = user.role.name;
      }
      await _store.save(_s);
    }
    notifyListeners();
  }

  Future<void> _commit() async {
    await _store.save(_s);
    notifyListeners();
  }

  String _id(String prefix) =>
      '$prefix-${_now().microsecondsSinceEpoch}-${_seq++}';

  String get _uid => _me!.uid;
  MemberProfile? profile(String uid) => _s.profiles[uid];
  String nameOf(String uid) => _s.profiles[uid]?.name ?? '?';
  String get myCode => memberCode(_uid);
  bool get suspended => _s.profiles[_uid]?.suspended ?? false;

  Refusal? _check(String text, {int maxLength = 2000}) {
    if (suspended) return Refusal.suspended;
    final issue = checkContent(text, maxLength: maxLength);
    return issue == null ? null : _fromIssue(issue);
  }

  /// Removes everything this member wrote or joined (account deletion).
  /// Reports they filed are kept without change for moderators, since
  /// they may concern harm to others; reports about them are closed.
  Future<void> deleteMyData() async {
    final me = _uid;
    _s.profiles.remove(me);
    _s.posts.removeWhere((p) => p.authorUid == me);
    for (final p in _s.posts) {
      p.replies.removeWhere((r) => r.authorUid == me);
      p.likes.remove(me);
    }
    _s.friendships.removeWhere((f) => f.split('|').contains(me));
    _s.requests.removeWhere((r) => r.from == me || r.to == me);
    _s.blocks.remove(me);
    for (final b in _s.blocks.values) {
      b.remove(me);
    }
    _s.messages.removeWhere((m) => m.from == me || m.to == me);
    _s.groups.removeWhere((g) => g.ownerUid == me);
    for (final g in _s.groups) {
      g.members.remove(me);
    }
    _s.posts.removeWhere((p) => p.groupId != null && group(p.groupId!) == null);
    _s.families.removeWhere((f) => f.parentUid == me || f.childUid == me);
    for (final r in _s.reports) {
      if (r.targetUid == me && r.status == ReportStatus.open) {
        r.status = ReportStatus.dismissed;
      }
    }
    _s.feedback.removeWhere((f) => f.uid == me);
    await _commit();
  }

  // ---- Feedback (plan 15.4: support and bug reports) ------------------

  Future<Refusal?> sendFeedback(FeedbackKind kind, String body) async {
    // Feedback is read only by staff, so contact details are allowed
    // (someone may want a reply); only the length is checked.
    final issue = checkContent(body);
    if (issue == ContentIssue.empty || issue == ContentIssue.tooLong) {
      return _fromIssue(issue!);
    }
    _s.feedback.add(
      FeedbackEntry(
        id: _id('f'),
        uid: _uid,
        kind: kind,
        body: body.trim(),
        at: _now(),
      ),
    );
    await _commit();
    return null;
  }

  List<FeedbackEntry> get feedback => [..._s.feedback.reversed];

  Future<void> resolveFeedback(FeedbackEntry f) async {
    if (!(_me?.isAdmin ?? false)) return;
    _s.feedback.remove(f);
    await _commit();
  }

  // ---- Blocking -----------------------------------------------------

  Set<String> get blocked => _s.blocks[_uid] ?? const {};
  bool isBlocked(String uid) => blocked.contains(uid);

  bool _eitherBlocks(String a, String b) =>
      (_s.blocks[a]?.contains(b) ?? false) ||
      (_s.blocks[b]?.contains(a) ?? false);

  Future<void> block(String uid) async {
    if (uid == _uid) return;
    (_s.blocks[_uid] ??= {}).add(uid);
    _s.friendships.remove(friendshipKey(_uid, uid));
    _s.requests.removeWhere(
      (r) => (r.from == uid && r.to == _uid) || (r.from == _uid && r.to == uid),
    );
    await _commit();
  }

  Future<void> unblock(String uid) async {
    _s.blocks[_uid]?.remove(uid);
    await _commit();
  }

  // ---- Forum --------------------------------------------------------

  /// Forum posts (no group), newest first, hiding blocked authors.
  List<Post> forum({LearningDomain? domain, bool friendsOnly = false}) => [
    for (final p in _s.posts.reversed)
      if (p.groupId == null &&
          !p.hidden &&
          !isBlocked(p.authorUid) &&
          (domain == null || p.domain == domain) &&
          (!friendsOnly || isFriend(p.authorUid)))
        p,
  ];

  List<Post> groupPosts(String groupId) => [
    for (final p in _s.posts.reversed)
      if (p.groupId == groupId && !p.hidden && !isBlocked(p.authorUid)) p,
  ];

  Post? post(String id) => _s.posts.where((p) => p.id == id).firstOrNull;

  List<Reply> visibleReplies(Post p) => [
    for (final r in p.replies)
      if (!r.hidden && !isBlocked(r.authorUid)) r,
  ];

  Future<Refusal?> createPost({
    required String title,
    required String body,
    PostKind kind = PostKind.discussion,
    LearningDomain? domain,
    String? groupId,
  }) async {
    if (groupId != null && !(group(groupId)?.members.contains(_uid) ?? false)) {
      return Refusal.notAllowed;
    }
    final r = _check(title, maxLength: 80) ?? _check(body);
    if (r != null) return r;
    _s.posts.add(
      Post(
        id: _id('p'),
        authorUid: _uid,
        authorName: _me!.displayName,
        kind: kind,
        title: title.trim(),
        body: body.trim(),
        at: _now(),
        domain: domain,
        groupId: groupId,
      ),
    );
    await _commit();
    return null;
  }

  Future<Refusal?> reply(Post post, String body) async {
    final r = _check(body, maxLength: 1000);
    if (r != null) return r;
    post.replies.add(
      Reply(
        id: _id('r'),
        authorUid: _uid,
        authorName: _me!.displayName,
        body: body.trim(),
        at: _now(),
      ),
    );
    await _commit();
    return null;
  }

  Future<void> toggleLike(Post post) async {
    if (!post.likes.remove(_uid)) post.likes.add(_uid);
    await _commit();
  }

  /// Authors and administrators can delete a post.
  Future<Refusal?> deletePost(Post post) async {
    if (post.authorUid != _uid && !_me!.isAdmin) return Refusal.notAllowed;
    _s.posts.remove(post);
    await _commit();
    return null;
  }

  // ---- Reports and moderation ----------------------------------------

  Future<Refusal?> report({
    required String targetUid,
    required ReportReason reason,
    required String excerpt,
    Post? post,
    Reply? reply,
    ChatMessage? message,
  }) async {
    if (targetUid == _uid) return Refusal.self;
    final r = Report(
      id: _id('rep'),
      reporterUid: _uid,
      targetUid: targetUid,
      reason: reason,
      excerpt: excerpt.length > 200 ? '${excerpt.substring(0, 200)}…' : excerpt,
      at: _now(),
      postId: post?.id,
      replyId: reply?.id,
      messageId: message?.id,
    );
    if (_s.reports.any(
      (x) => x.reporterUid == _uid && x.targetKey == r.targetKey,
    )) {
      return Refusal.already;
    }
    _s.reports.add(r);
    final reporters = _s.reports
        .where(
          (x) => x.targetKey == r.targetKey && x.status == ReportStatus.open,
        )
        .map((x) => x.reporterUid)
        .toSet();
    if (reporters.length >= autoHideReports) _setHidden(r, true);
    // Someone who reports a message does not have to keep seeing it.
    if (message != null) message.hidden = true;
    await _commit();
    return null;
  }

  void _setHidden(Report r, bool hidden) {
    final p = r.postId == null ? null : post(r.postId!);
    if (r.replyId != null) {
      for (final x in p?.replies ?? const <Reply>[]) {
        if (x.id == r.replyId) x.hidden = hidden;
      }
    } else if (p != null) {
      p.hidden = hidden;
    }
    if (r.messageId != null) {
      for (final m in _s.messages) {
        if (m.id == r.messageId) m.hidden = hidden;
      }
    }
  }

  List<Report> get openReports => [
    for (final r in _s.reports.reversed)
      if (r.status == ReportStatus.open) r,
  ];

  /// Administrator decision on a report. Removing hides the content for
  /// everyone; dismissing restores it if it had been hidden automatically.
  /// The decision applies to every open report on the same content.
  Future<Refusal?> moderate(Report report, {required bool remove}) async {
    if (!(_me?.isAdmin ?? false)) return Refusal.notAllowed;
    for (final r in _s.reports) {
      if (r.targetKey == report.targetKey && r.status == ReportStatus.open) {
        r.status = remove ? ReportStatus.actioned : ReportStatus.dismissed;
      }
    }
    if (report.postId != null || report.messageId != null) {
      _setHidden(report, remove);
    }
    await _commit();
    return null;
  }

  Future<Refusal?> setSuspended(String uid, bool value) async {
    if (!(_me?.isAdmin ?? false) || uid == _uid) return Refusal.notAllowed;
    final p = _s.profiles[uid];
    if (p == null) return Refusal.notFound;
    p.suspended = value;
    await _commit();
    return null;
  }

  // ---- Friends ------------------------------------------------------

  bool isFriend(String uid) =>
      _s.friendships.contains(friendshipKey(_uid, uid));

  List<MemberProfile> get friends => [
    for (final p in _s.profiles.values)
      if (p.uid != _uid && isFriend(p.uid)) p,
  ];

  List<String> get incomingRequests => [
    for (final r in _s.requests)
      if (r.to == _uid) r.from,
  ];

  List<String> get outgoingRequests => [
    for (final r in _s.requests)
      if (r.from == _uid) r.to,
  ];

  String? uidForCode(String code) {
    final c = code.trim().toUpperCase();
    for (final uid in _s.profiles.keys) {
      if (memberCode(uid) == c) return uid;
    }
    return null;
  }

  /// Sends a friend request by member code. If they already asked us,
  /// this accepts instead.
  Future<Refusal?> addFriend(String code) async {
    if (suspended) return Refusal.suspended;
    final uid = uidForCode(code);
    if (uid == null) return Refusal.notFound;
    if (uid == _uid) return Refusal.self;
    if (_eitherBlocks(uid, _uid)) return Refusal.blocked;
    if (isFriend(uid) || outgoingRequests.contains(uid)) return Refusal.already;
    if (incomingRequests.contains(uid)) return respond(uid, accept: true);
    _s.requests.add(FriendRequest(_uid, uid));
    await _commit();
    return null;
  }

  Future<Refusal?> respond(String fromUid, {required bool accept}) async {
    final had = _s.requests.length;
    _s.requests.removeWhere((r) => r.from == fromUid && r.to == _uid);
    if (_s.requests.length == had) return Refusal.notFound;
    if (accept) _s.friendships.add(friendshipKey(_uid, fromUid));
    await _commit();
    return null;
  }

  Future<void> removeFriend(String uid) async {
    _s.friendships.remove(friendshipKey(_uid, uid));
    await _commit();
  }

  // ---- Chat ---------------------------------------------------------

  /// Whether parents allow [uid] to use private chat.
  bool chatAllowedFor(String uid) => !_s.families.any(
    (f) => f.childUid == uid && f.approved && !f.chatAllowed,
  );

  Refusal? canChatWith(String uid) {
    if (!isFriend(uid)) return Refusal.notFriends;
    if (_eitherBlocks(uid, _uid)) return Refusal.blocked;
    if (!chatAllowedFor(_uid) || !chatAllowedFor(uid)) return Refusal.chatOff;
    return null;
  }

  List<ChatMessage> conversation(String uid) => [
    for (final m in _s.messages)
      if (!m.hidden &&
          ((m.from == _uid && m.to == uid) || (m.from == uid && m.to == _uid)))
        m,
  ];

  Future<Refusal?> sendMessage(String toUid, String body) async {
    final r = canChatWith(toUid) ?? _check(body, maxLength: 500);
    if (r != null) return r;
    _s.messages.add(
      ChatMessage(
        id: _id('m'),
        from: _uid,
        to: toUid,
        body: body.trim(),
        at: _now(),
      ),
    );
    await _commit();
    return null;
  }

  // ---- Study groups and classes ---------------------------------------

  StudyGroup? group(String id) =>
      _s.groups.where((g) => g.id == id).firstOrNull;

  List<StudyGroup> get myGroups => [
    for (final g in _s.groups)
      if (g.members.contains(_uid)) g,
  ];

  Future<Refusal?> createGroup(String name, {LearningDomain? domain}) async {
    final r = _check(name, maxLength: 40);
    if (r != null) return r;
    final id = _id('g');
    _s.groups.add(
      StudyGroup(
        id: id,
        name: name.trim(),
        ownerUid: _uid,
        code: memberCode(id),
        domain: domain,
        members: {_uid},
      ),
    );
    await _commit();
    return null;
  }

  Future<Refusal?> joinGroup(String code) async {
    if (suspended) return Refusal.suspended;
    final c = code.trim().toUpperCase();
    final g = _s.groups.where((g) => g.code == c).firstOrNull;
    if (g == null) return Refusal.notFound;
    if (!g.members.add(_uid)) return Refusal.already;
    await _commit();
    return null;
  }

  Future<void> leaveGroup(StudyGroup g) async {
    if (g.ownerUid == _uid) {
      _s.groups.remove(g);
      _s.posts.removeWhere((p) => p.groupId == g.id);
    } else {
      g.members.remove(_uid);
    }
    await _commit();
  }

  /// Teachers (group owners) assign a course as homework.
  Future<Refusal?> toggleAssignment(StudyGroup g, String courseId) async {
    if (g.ownerUid != _uid) return Refusal.notAllowed;
    if (!g.assignments.remove(courseId)) g.assignments.add(courseId);
    await _commit();
    return null;
  }

  /// Lessons each member finished in [course], for the group owner.
  Future<Map<String, int>> assignmentProgress(
    StudyGroup g,
    Course course,
  ) async {
    if (g.ownerUid != _uid) return const {};
    final out = <String, int>{};
    for (final uid in g.members.where((u) => u != g.ownerUid)) {
      final r = await loadRecord(uid);
      out[uid] = course.lessons
          .where((l) => r.completedLessons.contains('${course.id}/${l.id}'))
          .length;
    }
    return out;
  }

  // ---- Family -------------------------------------------------------

  List<FamilyLink> get myChildren => [
    for (final f in _s.families)
      if (f.parentUid == _uid) f,
  ];

  List<FamilyLink> get myParents => [
    for (final f in _s.families)
      if (f.childUid == _uid) f,
  ];

  /// A parent asks to link a child account by the child's member code.
  Future<Refusal?> requestChildLink(String code) async {
    if (!(_me?.isParent ?? false)) return Refusal.notAllowed;
    final uid = uidForCode(code);
    if (uid == null) return Refusal.notFound;
    if (uid == _uid) return Refusal.self;
    if (_s.families.any((f) => f.parentUid == _uid && f.childUid == uid)) {
      return Refusal.already;
    }
    _s.families.add(FamilyLink(parentUid: _uid, childUid: uid));
    await _commit();
    return null;
  }

  /// The child approves or declines a parent's request.
  Future<void> answerParent(FamilyLink link, {required bool approve}) async {
    if (link.childUid != _uid) return;
    if (approve) {
      link.approved = true;
    } else {
      _s.families.remove(link);
    }
    await _commit();
  }

  Future<void> setChildChat(FamilyLink link, bool allowed) async {
    if (link.parentUid != _uid || !link.approved) return;
    link.chatAllowed = allowed;
    await _commit();
  }

  Future<void> unlinkFamily(FamilyLink link) async {
    if (link.parentUid != _uid && link.childUid != _uid) return;
    _s.families.remove(link);
    await _commit();
  }

  Future<LearnerSummary?> childSummary(FamilyLink link) async {
    if (link.parentUid != _uid || !link.approved) return null;
    return summarize(await loadRecord(link.childUid));
  }
}
