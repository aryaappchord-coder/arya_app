import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class SongsPage extends StatelessWidget {
  const SongsPage({super.key});

  Future<void> _seedDemoSongs(BuildContext context) async {
    final songs = [
      {
        'title': 'Rüzgarın Ezgisi',
        'artist': 'Akorlar',
        'chordPro': '''
[Am]Rüzgar [G]eser [F]uzakta
[Am]Kalbim [G]senin [F]adını [E]söyler
[Am]Güneş [G]doğar [F]yavaşça
[C]Umut [G]hep [Am]içimde
''',
        'popularitySeed': 10,
        'tags': ['pop', 'akustik'],
        'createdAt': FieldValue.serverTimestamp(),
      },
      {
        'title': 'Gece ve Yıldızlar',
        'artist': 'Akorlar',
        'chordPro': '''
[C]Gece [G]iner [Am]şehre
[F]Yıldızlar [G]fısıldar [C]sessizce
''',
        'popularitySeed': 8,
        'tags': ['ballad'],
        'createdAt': FieldValue.serverTimestamp(),
      },
      {
        'title': 'Yol Uzun',
        'artist': 'Akorlar',
        'chordPro': '''
[D]Yol [G]uzun [A]bitmez [D]sandım
[Bm]Gözlerin [G]yeter [A]bana
''',
        'popularitySeed': 12,
        'tags': ['rock'],
        'createdAt': FieldValue.serverTimestamp(),
      },
    ];
    final col = FirebaseFirestore.instance.collection('songs');
    for (final s in songs) {
      await col.add(s);
    }
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Demo şarkılar eklendi')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Şarkılar'),
        actions: [
          IconButton(
            tooltip: 'Tanı',
            onPressed: () => context.go('/diag'),
            icon: const Icon(Icons.bug_report),
          ),
          IconButton(
            tooltip: 'Profil',
            onPressed: () => context.go('/profile'),
            icon: const Icon(Icons.person),
          ),
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (uid != null)
            StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
              stream: FirebaseFirestore.instance.collection('users').doc(uid).snapshots(),
              builder: (context, snap) {
                final username = snap.data?.data()?['username'] as String?;
                return Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                  child: Text(
                    username != null && username.isNotEmpty ? 'Hoş geldin, $username 👋' : 'Hoş geldin!',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                );
              },
            ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Text('Popüler Akorlar', style: Theme.of(context).textTheme.titleMedium),
          ),
          Expanded(
            child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: FirebaseFirestore.instance
                  .collection('songs')
                  .orderBy('popularitySeed', descending: true)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return const Center(child: Text('Şarkılar yüklenemedi'));
                }
                if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
                final docs = snapshot.data!.docs;
                if (docs.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text('Henüz şarkı yok.'),
                        const SizedBox(height: 12),
                        OutlinedButton(
                          onPressed: () => _seedDemoSongs(context),
                          child: const Text('Demo şarkıları ekle'),
                        )
                      ],
                    ),
                  );
                }
                return ListView.separated(
                  itemCount: docs.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (context, i) {
                    final d = docs[i];
                    final data = d.data();
                    return ListTile(
                      title: Text(data['title']?.toString() ?? ''),
                      subtitle: Text(data['artist']?.toString() ?? ''),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => context.go('/song/${d.id}'),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
