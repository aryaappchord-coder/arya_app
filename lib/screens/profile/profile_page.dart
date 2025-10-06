import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../services/auth_service.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key, this.viewUid});
  final String? viewUid;

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  bool _ensured = false;
  String? _ensureError;

  @override
  void initState() {
    super.initState();
    _ensureIfMine();
  }

  Future<void> _ensureIfMine() async {
    final me = FirebaseAuth.instance.currentUser;
    if (me == null) return;
    final uid = widget.viewUid ?? me.uid;
    final isMe = uid == me.uid;
    if (isMe && !_ensured) {
      try {
        await AuthService().ensureUserProfile();
      } catch (e) {
        setState(() => _ensureError = e.toString());
      } finally {
        if (mounted) setState(() => _ensured = true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final myUid = FirebaseAuth.instance.currentUser!.uid;
    final uid = widget.viewUid ?? myUid;
    final isMe = uid == myUid;
    final userRef = FirebaseFirestore.instance.collection('users').doc(uid);

    return Scaffold(
      appBar: AppBar(
        title: Text(isMe ? 'Profilim' : 'Kullanıcı Profili'),
        actions: [
          IconButton(
            tooltip: 'Tanı',
            onPressed: () => context.go('/diag'),
            icon: const Icon(Icons.bug_report),
          ),
          if (isMe)
            IconButton(
              tooltip: 'Çıkış yap',
              onPressed: () async {
                await FirebaseAuth.instance.signOut();
                if (context.mounted) context.go('/signin');
              },
              icon: const Icon(Icons.logout),
            )
        ],
      ),
      body: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream: userRef.snapshots(),
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          final data = snap.data?.data();

          if (data == null) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      isMe
                          ? 'Profil başlangıç bilgileri oluşturuluyor...\nBirazdan tekrar deneyin.'
                          : 'Kullanıcı bulunamadı.',
                      textAlign: TextAlign.center,
                    ),
                    if (_ensureError != null) ...[
                      const SizedBox(height: 16),
                      Text(
                        'Hata: $_ensureError',
                        style: const TextStyle(color: Colors.red),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 8),
                      OutlinedButton(
                        onPressed: () {
                          setState(() {
                            _ensured = false;
                            _ensureError = null;
                          });
                          _ensureIfMine();
                        },
                        child: const Text('Tekrar dene'),
                      ),
                    ],
                  ],
                ),
              ),
            );
          }

          final username = (data['username'] ?? '').toString();
          List<String> recent = [];
          final r = data['recentSongIds'];
          if (r is List) {
            recent = r.map((e) => e?.toString() ?? '').where((s) => s.isNotEmpty).cast<String>().toList();
          }
          Map<String, dynamic> songViews = {};
          final v = data['songViews'];
          if (v is Map) {
            songViews = Map<String, dynamic>.from(v);
          }
          final top = songViews.entries.toList()
            ..sort((a, b) => (b.value as int? ?? 0).compareTo(a.value as int? ?? 0));

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Row(
                children: [
                  CircleAvatar(radius: 28, child: Text(username.isNotEmpty ? username[0].toUpperCase() : '?')),
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(username, style: Theme.of(context).textTheme.titleLarge),
                      Text((data['email'] ?? '').toString(), style: Theme.of(context).textTheme.bodySmall),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Text('En son baktığın akorlar', style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 8),
              _SongIdList(ids: recent),
              const SizedBox(height: 16),
              Text('En fazla baktığın şarkılar', style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 8),
              _SongIdList(ids: top.take(10).map((e) => e.key).toList()),
              const Divider(height: 32),
              Text('Profil yorumları', style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 8),
              _CommentsSection(profileUid: uid),
            ],
          );
        },
      ),
    );
  }
}

class _SongIdList extends StatelessWidget {
  const _SongIdList({required this.ids});
  final List<String> ids;

  @override
  Widget build(BuildContext context) {
    if (ids.isEmpty) return const Text('Henüz içerik yok.');
    final col = FirebaseFirestore.instance.collection('songs');
    return FutureBuilder<List<QueryDocumentSnapshot<Map<String, dynamic>>>>(
      future: _fetchSongs(col, ids),
      builder: (context, snap) {
        if (!snap.hasData) return const Center(child: CircularProgressIndicator());
        final docs = snap.data!;
        return Column(
          children: [
            for (final d in docs)
              ListTile(
                title: Text(d.data()['title']?.toString() ?? ''),
                subtitle: Text(d.data()['artist']?.toString() ?? ''),
                onTap: () => GoRouter.of(context).go('/song/${d.id}'),
              )
          ],
        );
      },
    );
  }

  Future<List<QueryDocumentSnapshot<Map<String, dynamic>>>> _fetchSongs(
    CollectionReference<Map<String, dynamic>> col, List<String> ids) async {
    if (ids.isEmpty) return [];
    final chunks = <List<String>>[];
    for (var i = 0; i < ids.length; i += 10) {
      chunks.add(ids.sublist(i, i + 10 > ids.length ? ids.length : i + 10));
    }
    final results = <QueryDocumentSnapshot<Map<String, dynamic>>>[];
    for (final chunk in chunks) {
      final snap = await col.where(FieldPath.documentId, whereIn: chunk).get();
      results.addAll(snap.docs);
    }
    results.sort((a, b) => ids.indexOf(a.id).compareTo(ids.indexOf(b.id)));
    return results;
  }
}

class _CommentsSection extends StatefulWidget {
  const _CommentsSection({required this.profileUid});
  final String profileUid;

  @override
  State<_CommentsSection> createState() => _CommentsSectionState();
}

class _CommentsSectionState extends State<_CommentsSection> {
  final _txt = TextEditingController();
  bool _sending = false;

  Future<void> _send() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    final txt = _txt.text.trim();
    if (txt.isEmpty) return;
    setState(() => _sending = true);
    try {
      final userDoc = await FirebaseFirestore.instance.collection('users').doc(user.uid).get();
      final authorUsername = userDoc.data()?['username']?.toString() ?? (user.displayName ?? 'kullanici');
      await FirebaseFirestore.instance
          .collection('users')
          .doc(widget.profileUid)
          .collection('comments')
          .add({
        'authorUid': user.uid,
        'authorUsername': authorUsername,
        'text': txt,
        'createdAt': FieldValue.serverTimestamp(),
      });
      _txt.clear();
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final col = FirebaseFirestore.instance
        .collection('users')
        .doc(widget.profileUid)
        .collection('comments')
        .orderBy('createdAt', descending: true);

    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _txt,
                decoration: const InputDecoration(hintText: 'Yorum yaz...'),
                minLines: 1,
                maxLines: 4,
              ),
            ),
            const SizedBox(width: 8),
            IconButton(
              onPressed: _sending ? null : _send,
              icon: _sending ? const CircularProgressIndicator() : const Icon(Icons.send),
            )
          ],
        ),
        const SizedBox(height: 12),
        StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: col.snapshots(),
          builder: (context, snap) {
            if (!snap.hasData) return const Center(child: CircularProgressIndicator());
            final docs = snap.data!.docs;
            if (docs.isEmpty) return const Text('Henüz yorum yok.');
            return Column(
              children: [
                for (final d in docs)
                  ListTile(
                    title: Text(d.data()['authorUsername']?.toString() ?? ''),
                    subtitle: Text(d.data()['text']?.toString() ?? ''),
                    trailing: Text(
                      (d.data()['createdAt'] as Timestamp?)?.toDate().toLocal().toString().substring(0, 16) ?? '',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  )
              ],
            );
          },
        ),
      ],
    );
  }
}
