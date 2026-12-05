import 'package:material_ui/material_ui.dart';

import '../../core/app_scope.dart';
import '../../l10n/gen/app_localizations.dart';
import '../courses/learning_domain.dart';
import 'chat_screen.dart';
import 'community_controller.dart';
import 'community_models.dart';
import 'community_widgets.dart';
import 'compose_post_screen.dart';
import 'group_screen.dart';
import 'post_detail_screen.dart';

/// Learning community (plan 2.6): forum, friends and study groups.
class CommunityScreen extends StatelessWidget {
  const CommunityScreen({super.key, this.initialTab = 0});

  /// 0 forum, 1 friends, 2 groups.
  final int initialTab;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final community = AppScope.of(context).community;
    return DefaultTabController(
      length: 3,
      initialIndex: initialTab,
      child: Scaffold(
        appBar: AppBar(
          title: Text(l.community),
          bottom: TabBar(
            tabs: [
              Tab(key: const Key('tabForum'), text: l.forum),
              Tab(key: const Key('tabFriends'), text: l.friends),
              Tab(key: const Key('tabGroups'), text: l.groups),
            ],
          ),
        ),
        body: ListenableBuilder(
          listenable: community,
          builder: (context, _) => Column(
            children: [
              if (community.suspended)
                MaterialBanner(
                  content: Text(l.refuseSuspended),
                  leading: const Icon(Icons.block_rounded),
                  actions: const [SizedBox.shrink()],
                ),
              Expanded(
                child: TabBarView(
                  children: [
                    _ForumTab(community: community),
                    _FriendsTab(community: community),
                    _GroupsTab(community: community),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ForumTab extends StatefulWidget {
  const _ForumTab({required this.community});
  final CommunityController community;

  @override
  State<_ForumTab> createState() => _ForumTabState();
}

/// Null domain + friends flag false means "all".
class _ForumTabState extends State<_ForumTab> {
  LearningDomain? _domain;
  bool _friends = false;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final posts = widget.community.forum(
      domain: _domain,
      friendsOnly: _friends,
    );
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        key: const Key('newPost'),
        icon: const Icon(Icons.edit_rounded),
        label: Text(l.newPost),
        onPressed: () => Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => const ComposePostScreen()),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
        children: [
          Text(l.communityRules, style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: 8),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              spacing: 8,
              children: [
                ChoiceChip(
                  label: Text(l.all),
                  selected: _domain == null && !_friends,
                  onSelected: (_) => setState(() {
                    _domain = null;
                    _friends = false;
                  }),
                ),
                ChoiceChip(
                  key: const Key('friendsFeed'),
                  label: Text(l.friendsFeed),
                  selected: _friends,
                  onSelected: (_) => setState(() {
                    _domain = null;
                    _friends = true;
                  }),
                ),
                for (final d in LearningDomain.values)
                  ChoiceChip(
                    label: Text(d.label(l)),
                    selected: _domain == d,
                    onSelected: (_) => setState(() {
                      _domain = d;
                      _friends = false;
                    }),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          if (posts.isEmpty) EmptyNote(l.noPosts),
          for (final p in posts) PostCard(post: p),
        ],
      ),
    );
  }
}

class PostCard extends StatelessWidget {
  const PostCard({super.key, required this.post});
  final Post post;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final community = AppScope.of(context).community;
    return Card(
      key: Key('post-${post.id}'),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => PostDetailScreen(postId: post.id),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  if (post.kind == PostKind.note) ...[
                    Icon(
                      Icons.sticky_note_2_rounded,
                      size: 18,
                      color: theme.colorScheme.tertiary,
                    ),
                    const SizedBox(width: 4),
                  ],
                  Expanded(
                    child: Text(
                      post.title,
                      style: theme.textTheme.titleMedium,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(post.body, maxLines: 2, overflow: TextOverflow.ellipsis),
              const SizedBox(height: 8),
              Row(
                children: [
                  if (post.domain case final d?) ...[
                    Icon(d.icon, size: 16, color: d.color),
                    const SizedBox(width: 4),
                  ],
                  Expanded(
                    child: Text(
                      '${post.authorName} · ${formatWhen(context, post.at)}',
                      style: theme.textTheme.bodySmall,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const Icon(Icons.favorite_rounded, size: 16),
                  Text(' ${post.likes.length}  '),
                  const Icon(Icons.chat_bubble_rounded, size: 16),
                  Text(' ${community.visibleReplies(post).length}'),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FriendsTab extends StatelessWidget {
  const _FriendsTab({required this.community});
  final CommunityController community;

  Future<void> _add(BuildContext context) async {
    final l = AppLocalizations.of(context);
    final code = await askForCode(context, l.addFriend);
    if (code == null || !context.mounted) return;
    final r = await community.addFriend(code);
    if (context.mounted) showOutcome(context, r, ok: l.friendRequestSent);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final incoming = community.incomingRequests;
    final outgoing = community.outgoingRequests;
    final friends = community.friends;
    final blocked = community.blocked;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        CodeCard(
          title: l.myMemberCode,
          code: community.myCode,
          hint: l.memberCodeHint,
        ),
        const SizedBox(height: 8),
        FilledButton.tonalIcon(
          key: const Key('addFriend'),
          icon: const Icon(Icons.person_add_rounded),
          label: Text(l.addFriend),
          onPressed: () => _add(context),
        ),
        if (incoming.isNotEmpty) ...[
          const SizedBox(height: 16),
          Text(l.friendRequests, style: theme.textTheme.titleSmall),
          for (final uid in incoming)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.mail_rounded),
              title: Text(community.nameOf(uid)),
              trailing: Wrap(
                children: [
                  IconButton(
                    key: Key('decline-$uid'),
                    tooltip: l.decline,
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () => community.respond(uid, accept: false),
                  ),
                  IconButton.filledTonal(
                    key: Key('accept-$uid'),
                    tooltip: l.accept,
                    icon: const Icon(Icons.check_rounded),
                    onPressed: () => community.respond(uid, accept: true),
                  ),
                ],
              ),
            ),
        ],
        const SizedBox(height: 16),
        Text(l.friends, style: theme.textTheme.titleSmall),
        if (friends.isEmpty) EmptyNote(l.noFriends),
        for (final f in friends)
          ListTile(
            key: Key('friend-${f.uid}'),
            contentPadding: EdgeInsets.zero,
            leading: CircleAvatar(child: Text(f.name.characters.first)),
            title: Text(f.name),
            trailing: const Icon(Icons.chat_rounded),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => ChatScreen(uid: f.uid)),
            ),
          ),
        for (final uid in outgoing)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.hourglass_top_rounded),
            title: Text(community.nameOf(uid)),
            subtitle: Text(l.requestPending),
          ),
        if (blocked.isNotEmpty) ...[
          const SizedBox(height: 16),
          Text(l.blockedMembers, style: theme.textTheme.titleSmall),
          for (final uid in blocked)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.block_rounded),
              title: Text(community.nameOf(uid)),
              trailing: TextButton(
                onPressed: () => community.unblock(uid),
                child: Text(l.unblock),
              ),
            ),
        ],
      ],
    );
  }
}

class _GroupsTab extends StatelessWidget {
  const _GroupsTab({required this.community});
  final CommunityController community;

  Future<void> _create(BuildContext context) async {
    final l = AppLocalizations.of(context);
    final name = await askForText(context, l.createGroup, label: l.groupName);
    if (name == null || !context.mounted) return;
    final r = await community.createGroup(name);
    if (context.mounted) showOutcome(context, r);
  }

  Future<void> _join(BuildContext context) async {
    final l = AppLocalizations.of(context);
    final code = await askForCode(context, l.joinGroup);
    if (code == null || !context.mounted) return;
    final r = await community.joinGroup(code);
    if (context.mounted) showOutcome(context, r, ok: l.joinedGroup);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final groups = community.myGroups;
    final me = community.me;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          (me?.isTeacher ?? false) ? l.groupsTeacherHint : l.groupsHint,
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: 8),
        Row(
          spacing: 8,
          children: [
            Expanded(
              child: FilledButton.tonalIcon(
                key: const Key('createGroup'),
                icon: const Icon(Icons.group_add_rounded),
                label: Text(l.createGroup),
                onPressed: () => _create(context),
              ),
            ),
            Expanded(
              child: OutlinedButton.icon(
                key: const Key('joinGroup'),
                icon: const Icon(Icons.login_rounded),
                label: Text(l.joinGroup),
                onPressed: () => _join(context),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (groups.isEmpty) EmptyNote(l.noGroups),
        for (final g in groups)
          Card(
            child: ListTile(
              key: Key('group-${g.id}'),
              leading: Icon(
                g.ownerUid == me?.uid
                    ? Icons.co_present_rounded
                    : Icons.groups_rounded,
              ),
              title: Text(g.name),
              subtitle: Text(
                '${l.memberCount(g.members.length)}'
                '${g.assignments.isEmpty ? '' : ' · ${l.homeworkCount(g.assignments.length)}'}',
              ),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => GroupScreen(groupId: g.id),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
