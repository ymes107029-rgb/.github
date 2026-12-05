import '../courses/learning_domain.dart';

/// Data for the learning community (plan 2.6, 6.2, 12.3 group 5).
///
/// Everything here is plain data with JSON round-trips so the local store
/// can later be replaced by Firestore collections of the same shape.

typedef Json = Map<String, Object?>;

DateTime _date(Object? v) => DateTime.parse(v! as String);
Set<String> _set(Object? v) => {...(v as List? ?? const []).cast<String>()};

/// A community member as others see them: no email, no real name rules.
class MemberProfile {
  MemberProfile({
    required this.uid,
    required this.name,
    required this.role,
    this.suspended = false,
  });

  final String uid;
  String name;
  String role;
  bool suspended;

  Json toJson() => {
    'uid': uid,
    'name': name,
    'role': role,
    'suspended': suspended,
  };

  factory MemberProfile.fromJson(Json j) => MemberProfile(
    uid: j['uid']! as String,
    name: j['name']! as String,
    role: j['role']! as String,
    suspended: j['suspended'] as bool? ?? false,
  );
}

enum PostKind { discussion, note }

class Reply {
  Reply({
    required this.id,
    required this.authorUid,
    required this.authorName,
    required this.body,
    required this.at,
    this.hidden = false,
  });

  final String id;
  final String authorUid;
  final String authorName;
  final String body;
  final DateTime at;
  bool hidden;

  Json toJson() => {
    'id': id,
    'authorUid': authorUid,
    'authorName': authorName,
    'body': body,
    'at': at.toIso8601String(),
    'hidden': hidden,
  };

  factory Reply.fromJson(Json j) => Reply(
    id: j['id']! as String,
    authorUid: j['authorUid']! as String,
    authorName: j['authorName']! as String,
    body: j['body']! as String,
    at: _date(j['at']),
    hidden: j['hidden'] as bool? ?? false,
  );
}

class Post {
  Post({
    required this.id,
    required this.authorUid,
    required this.authorName,
    required this.kind,
    required this.title,
    required this.body,
    required this.at,
    this.domain,
    this.groupId,
    Set<String>? likes,
    List<Reply>? replies,
    this.hidden = false,
  }) : likes = likes ?? {},
       replies = replies ?? [];

  final String id;
  final String authorUid;
  final String authorName;
  final PostKind kind;
  final String title;
  final String body;
  final DateTime at;
  final LearningDomain? domain;

  /// Set when the post belongs to a study group instead of the forum.
  final String? groupId;
  final Set<String> likes;
  final List<Reply> replies;
  bool hidden;

  Json toJson() => {
    'id': id,
    'authorUid': authorUid,
    'authorName': authorName,
    'kind': kind.name,
    'title': title,
    'body': body,
    'at': at.toIso8601String(),
    'domain': ?domain?.name,
    'groupId': ?groupId,
    'likes': likes.toList(),
    'replies': [for (final r in replies) r.toJson()],
    'hidden': hidden,
  };

  factory Post.fromJson(Json j) => Post(
    id: j['id']! as String,
    authorUid: j['authorUid']! as String,
    authorName: j['authorName']! as String,
    kind: PostKind.values.byName(j['kind']! as String),
    title: j['title']! as String,
    body: j['body']! as String,
    at: _date(j['at']),
    domain: LearningDomain.values.asNameMap()[j['domain']],
    groupId: j['groupId'] as String?,
    likes: _set(j['likes']),
    replies: [
      for (final r in j['replies'] as List? ?? const [])
        Reply.fromJson(r as Json),
    ],
    hidden: j['hidden'] as bool? ?? false,
  );
}

enum ReportReason { spam, bullying, inappropriate, personalInfo, other }

enum ReportStatus { open, actioned, dismissed }

/// A learner's report about a post, reply, chat message or member.
class Report {
  Report({
    required this.id,
    required this.reporterUid,
    required this.targetUid,
    required this.reason,
    required this.excerpt,
    required this.at,
    this.postId,
    this.replyId,
    this.messageId,
    this.status = ReportStatus.open,
  });

  final String id;
  final String reporterUid;

  /// Author of the reported content.
  final String targetUid;
  final ReportReason reason;

  /// A short copy of the reported text, so moderators see what was reported
  /// even if it is later edited or removed.
  final String excerpt;
  final DateTime at;
  final String? postId;
  final String? replyId;
  final String? messageId;
  ReportStatus status;

  /// Identifies what was reported, to count distinct reporters.
  String get targetKey => messageId != null
      ? 'm:$messageId'
      : replyId != null
      ? 'r:$replyId'
      : postId != null
      ? 'p:$postId'
      : 'u:$targetUid';

  Json toJson() => {
    'id': id,
    'reporterUid': reporterUid,
    'targetUid': targetUid,
    'reason': reason.name,
    'excerpt': excerpt,
    'at': at.toIso8601String(),
    'postId': ?postId,
    'replyId': ?replyId,
    'messageId': ?messageId,
    'status': status.name,
  };

  factory Report.fromJson(Json j) => Report(
    id: j['id']! as String,
    reporterUid: j['reporterUid']! as String,
    targetUid: j['targetUid']! as String,
    reason: ReportReason.values.byName(j['reason']! as String),
    excerpt: j['excerpt']! as String,
    at: _date(j['at']),
    postId: j['postId'] as String?,
    replyId: j['replyId'] as String?,
    messageId: j['messageId'] as String?,
    status: ReportStatus.values.byName(j['status']! as String),
  );
}

class ChatMessage {
  ChatMessage({
    required this.id,
    required this.from,
    required this.to,
    required this.body,
    required this.at,
    this.hidden = false,
  });

  final String id;
  final String from;
  final String to;
  final String body;
  final DateTime at;
  bool hidden;

  Json toJson() => {
    'id': id,
    'from': from,
    'to': to,
    'body': body,
    'at': at.toIso8601String(),
    'hidden': hidden,
  };

  factory ChatMessage.fromJson(Json j) => ChatMessage(
    id: j['id']! as String,
    from: j['from']! as String,
    to: j['to']! as String,
    body: j['body']! as String,
    at: _date(j['at']),
    hidden: j['hidden'] as bool? ?? false,
  );
}

/// A study group, or a teacher's class when the owner is a teacher.
class StudyGroup {
  StudyGroup({
    required this.id,
    required this.name,
    required this.ownerUid,
    required this.code,
    this.domain,
    Set<String>? members,
    List<String>? assignments,
  }) : members = members ?? {},
       assignments = assignments ?? [];

  final String id;
  final String name;
  final String ownerUid;

  /// Shared by the owner so others can join.
  final String code;
  final LearningDomain? domain;
  final Set<String> members;

  /// Course ids the owner assigned to members (homework).
  final List<String> assignments;

  Json toJson() => {
    'id': id,
    'name': name,
    'ownerUid': ownerUid,
    'code': code,
    'domain': ?domain?.name,
    'members': members.toList(),
    'assignments': assignments,
  };

  factory StudyGroup.fromJson(Json j) => StudyGroup(
    id: j['id']! as String,
    name: j['name']! as String,
    ownerUid: j['ownerUid']! as String,
    code: j['code']! as String,
    domain: LearningDomain.values.asNameMap()[j['domain']],
    members: _set(j['members']),
    assignments: [...(j['assignments'] as List? ?? const []).cast<String>()],
  );
}

/// Parent–child link (plan 6.2). The child must approve it.
class FamilyLink {
  FamilyLink({
    required this.parentUid,
    required this.childUid,
    this.approved = false,
    this.chatAllowed = true,
  });

  final String parentUid;
  final String childUid;
  bool approved;

  /// Parents can turn private chat off for their child.
  bool chatAllowed;

  Json toJson() => {
    'parentUid': parentUid,
    'childUid': childUid,
    'approved': approved,
    'chatAllowed': chatAllowed,
  };

  factory FamilyLink.fromJson(Json j) => FamilyLink(
    parentUid: j['parentUid']! as String,
    childUid: j['childUid']! as String,
    approved: j['approved'] as bool? ?? false,
    chatAllowed: j['chatAllowed'] as bool? ?? true,
  );
}

class FriendRequest {
  const FriendRequest(this.from, this.to);
  final String from;
  final String to;

  Json toJson() => {'from': from, 'to': to};
  factory FriendRequest.fromJson(Json j) =>
      FriendRequest(j['from']! as String, j['to']! as String);
}

enum FeedbackKind { bug, suggestion, content, other }

/// A message to the app team from the in-app feedback form.
class FeedbackEntry {
  FeedbackEntry({
    required this.id,
    required this.uid,
    required this.kind,
    required this.body,
    required this.at,
  });

  final String id;
  final String uid;
  final FeedbackKind kind;
  final String body;
  final DateTime at;

  Json toJson() => {
    'id': id,
    'uid': uid,
    'kind': kind.name,
    'body': body,
    'at': at.toIso8601String(),
  };

  factory FeedbackEntry.fromJson(Json j) => FeedbackEntry(
    id: j['id']! as String,
    uid: j['uid']! as String,
    kind: FeedbackKind.values.byName(j['kind']! as String),
    body: j['body']! as String,
    at: _date(j['at']),
  );
}

/// Everything the community module stores.
class CommunityState {
  CommunityState({
    Map<String, MemberProfile>? profiles,
    List<Post>? posts,
    List<Report>? reports,
    Set<String>? friendships,
    List<FriendRequest>? requests,
    Map<String, Set<String>>? blocks,
    List<ChatMessage>? messages,
    List<StudyGroup>? groups,
    List<FamilyLink>? families,
    List<FeedbackEntry>? feedback,
  }) : feedback = feedback ?? [],
       profiles = profiles ?? {},
       posts = posts ?? [],
       reports = reports ?? [],
       friendships = friendships ?? {},
       requests = requests ?? [],
       blocks = blocks ?? {},
       messages = messages ?? [],
       groups = groups ?? [],
       families = families ?? [];

  final Map<String, MemberProfile> profiles;
  final List<Post> posts;
  final List<Report> reports;

  /// Pairs written as "uidA|uidB" with uidA < uidB.
  final Set<String> friendships;
  final List<FriendRequest> requests;

  /// Who each member has blocked.
  final Map<String, Set<String>> blocks;
  final List<ChatMessage> messages;
  final List<StudyGroup> groups;
  final List<FamilyLink> families;
  final List<FeedbackEntry> feedback;

  Json toJson() => {
    'profiles': [for (final p in profiles.values) p.toJson()],
    'posts': [for (final p in posts) p.toJson()],
    'reports': [for (final r in reports) r.toJson()],
    'friendships': friendships.toList(),
    'requests': [for (final r in requests) r.toJson()],
    'blocks': {for (final e in blocks.entries) e.key: e.value.toList()},
    'messages': [for (final m in messages) m.toJson()],
    'groups': [for (final g in groups) g.toJson()],
    'families': [for (final f in families) f.toJson()],
    'feedback': [for (final f in feedback) f.toJson()],
  };

  factory CommunityState.fromJson(Json j) {
    List<T> list<T>(String key, T Function(Json) f) => [
      for (final x in j[key] as List? ?? const []) f(x as Json),
    ];
    return CommunityState(
      profiles: {
        for (final p in list('profiles', MemberProfile.fromJson)) p.uid: p,
      },
      posts: list('posts', Post.fromJson),
      reports: list('reports', Report.fromJson),
      friendships: _set(j['friendships']),
      requests: list('requests', FriendRequest.fromJson),
      blocks: {
        for (final e in (j['blocks'] as Json? ?? const {}).entries)
          e.key: _set(e.value),
      },
      messages: list('messages', ChatMessage.fromJson),
      groups: list('groups', StudyGroup.fromJson),
      families: list('families', FamilyLink.fromJson),
      feedback: list('feedback', FeedbackEntry.fromJson),
    );
  }
}

String friendshipKey(String a, String b) =>
    a.compareTo(b) < 0 ? '$a|$b' : '$b|$a';

const _codeChars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';

/// A short code that identifies a member without revealing their email.
String memberCode(String uid) {
  var h = 0x811C9DC5;
  for (final c in uid.codeUnits) {
    h = ((h ^ c) * 0x01000193) & 0xFFFFFFFF;
  }
  final b = StringBuffer();
  for (var i = 0; i < 6; i++) {
    b.write(_codeChars[h % _codeChars.length]);
    h ~/= _codeChars.length;
    if (h == 0) h = 0x9E3779B9 ^ i;
  }
  return b.toString();
}
