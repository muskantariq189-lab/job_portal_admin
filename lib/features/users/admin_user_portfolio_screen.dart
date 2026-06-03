import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:go_router/go_router.dart';

class AdminUserPortfolioScreen extends StatelessWidget {
  final String uid;
  const AdminUserPortfolioScreen({super.key, required this.uid});

  @override
  Widget build(BuildContext context) {
    final doc = FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .collection('portfolio')
        .doc('main');

    return Scaffold(
      appBar: AppBar(
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: () {
              if (context.canPop()) {
                context.pop();
              } else {
                context.go('/admin/dashboard');
              }
            },
          ),
          title: const Text('User Portfolio')
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
          stream: doc.snapshots(),
          builder: (_, snap) {
            if (!snap.hasData) return const Center(child: CircularProgressIndicator());
            if (!(snap.data?.exists ?? false)) return const Center(child: Text('Portfolio not found.'));

            final m = snap.data!.data() ?? {};
            return Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text((m['name'] ?? 'No name').toString(),
                        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
                    const SizedBox(height: 6),
                    Text((m['email'] ?? '').toString()),
                    Text((m['phone'] ?? '').toString()),
                    const Divider(height: 24),
                    Text((m['aboutMe'] ?? '').toString()),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
