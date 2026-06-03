import 'dart:convert';
// ignore: avoid_web_libraries_in_flutter
import 'dart:html' as html;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../../services/admin_users_service.dart';

class AdminUsersScreen extends StatefulWidget {
  const AdminUsersScreen({super.key});

  @override
  State<AdminUsersScreen> createState() => _AdminUsersScreenState();
}

class _AdminUsersScreenState extends State<AdminUsersScreen> {
  final _svc = AdminUsersService();

  String q = '';
  List<QueryDocumentSnapshot<Map<String, dynamic>>> _lastFiltered = [];

  Future<void> _copy(BuildContext context, String text) async {
    await Clipboard.setData(ClipboardData(text: text));
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Copied ✅')));
    }
  }

  Future<void> _exportCsv() async {
    if (_lastFiltered.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('No users to export.')));
      return;
    }

    final rows = <List<String>>[
      ['uid', 'name', 'email', 'phone'],
    ];

    for (final d in _lastFiltered) {
      final uid = d.id;
      final m = d.data();
      final name = (m['name'] ?? m['fullName'] ?? '').toString();
      final email = (m['email'] ?? '').toString();
      final phone = (m['phone'] ?? m['phoneNumber'] ?? '').toString();
      rows.add([uid, name, email, phone]);
    }

    final csv = const ListToCsvConverter().convert(rows);
    final bytes = utf8.encode(csv);

    final blob = html.Blob([bytes], 'text/csv;charset=utf-8;');
    final url = html.Url.createObjectUrlFromBlob(blob);
    html.AnchorElement(href: url)
      ..setAttribute('download', 'users.csv')
      ..click();
    html.Url.revokeObjectUrl(url);

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Users CSV downloaded ✅')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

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
        title: const Text('Users'),
        actions: [
          IconButton(
            tooltip: 'Export CSV',
            icon: const Icon(Icons.table_view_outlined),
            onPressed: _exportCsv,
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1100),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                TextField(
                  decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.search),
                    labelText: 'Search (name / email / phone / uid)',
                  ),
                  onChanged: (v) => setState(() => q = v.trim().toLowerCase()),
                ),
                const SizedBox(height: 12),

                Expanded(
                  child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                    stream: _svc.watchUsers(),
                    builder: (context, snap) {
                      if (snap.hasError) {
                        return Text('Error: ${snap.error}', style: TextStyle(color: cs.error));
                      }
                      if (!snap.hasData) {
                        return const Center(child: CircularProgressIndicator());
                      }

                      final docs = snap.data!.docs;

                      final filtered = docs.where((d) {
                        final uid = d.id.toLowerCase();
                        final m = d.data();

                        final name = (m['name'] ?? m['fullName'] ?? '').toString().toLowerCase();
                        final email = (m['email'] ?? '').toString().toLowerCase();
                        final phone = (m['phone'] ?? m['phoneNumber'] ?? '').toString().toLowerCase();

                        final hay = '$uid $name $email $phone';
                        return q.isEmpty ? true : hay.contains(q);
                      }).toList();

                      _lastFiltered = filtered;

                      if (filtered.isEmpty) {
                        return const Center(child: Text('No users found.'));
                      }

                      // optional: local sort by name
                      filtered.sort((a, b) {
                        final an = (a.data()['name'] ?? a.data()['fullName'] ?? '').toString();
                        final bn = (b.data()['name'] ?? b.data()['fullName'] ?? '').toString();
                        return an.compareTo(bn);
                      });

                      return ListView.builder(
                        itemCount: filtered.length,
                        itemBuilder: (_, i) {
                          final d = filtered[i];
                          final uid = d.id;
                          final m = d.data();

                          final name = (m['name'] ?? m['fullName'] ?? '').toString();
                          final email = (m['email'] ?? '').toString();
                          final phone = (m['phone'] ?? m['phoneNumber'] ?? '').toString();

                          return Card(
                            child: ListTile(
                              title: Text(name.isEmpty ? uid : name,
                                  style: const TextStyle(fontWeight: FontWeight.w800)),
                              subtitle: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  if (email.isNotEmpty) Text(email),
                                  if (phone.isNotEmpty) Text(phone),
                                  Text('UID: $uid', style: TextStyle(color: cs.onSurfaceVariant)),
                                ],
                              ),
                              trailing: const Icon(Icons.chevron_right),
                              onTap: () => _openUserDetail(context, uid, m),
                            ),
                          );
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _openUserDetail(BuildContext context, String uid, Map<String, dynamic> userData) async {
    final cs = Theme.of(context).colorScheme;

    final name = (userData['name'] ?? userData['fullName'] ?? '').toString();
    final email = (userData['email'] ?? '').toString();
    final phone = (userData['phone'] ?? userData['phoneNumber'] ?? '').toString();

    // counts in parallel
    final results = await Future.wait([
      _svc.countAppliedJobs(uid),
      _svc.countSavedJobs(uid),
      _svc.getPortfolioMain(uid),
    ]);

    final appliedCount = results[0] as int;
    final savedCount = results[1] as int;
    final portfolio = results[2] as Map<String, dynamic>?;

    if (!context.mounted) return;

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => SafeArea(
        child: Padding(
          padding: EdgeInsets.only(
            left: 16,
            right: 16,
            top: 8,
            bottom: MediaQuery.of(context).viewInsets.bottom + 16,
          ),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('User Detail',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: cs.primary)),
                const SizedBox(height: 12),

                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _Pill(label: 'UID', value: uid),
                    if (email.isNotEmpty) _Pill(label: 'Email', value: email),
                    if (phone.isNotEmpty) _Pill(label: 'Phone', value: phone),
                  ],
                ),

                const SizedBox(height: 12),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(name.isEmpty ? '—' : name,
                            style: const TextStyle(fontWeight: FontWeight.w900)),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(child: _StatBox(title: 'Applied Jobs', value: '$appliedCount')),
                            const SizedBox(width: 10),
                            Expanded(child: _StatBox(title: 'Saved Jobs', value: '$savedCount')),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 12),

                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Portfolio', style: TextStyle(fontWeight: FontWeight.w900)),
                        const SizedBox(height: 8),
                        if (portfolio == null)
                          Row(
                            children: const [
                              Icon(Icons.info_outline),
                              SizedBox(width: 10),
                              Expanded(child: Text('Portfolio not found.')),
                            ],
                          )
                        else
                          ..._portfolioRows(context, portfolio),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 12),

                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        icon: const Icon(Icons.copy),
                        label: const Text('Copy UID'),
                        onPressed: () => _copy(context, uid),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: FilledButton(
                        onPressed: () => Navigator.pop(context),
                        child: const Text('Close'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _portfolioRows(BuildContext context, Map<String, dynamic> p) {
    final cs = Theme.of(context).colorScheme;
    Widget row(String label, String key1, [String? key2]) {
      final val = (p[key1] ?? (key2 == null ? '' : p[key2]) ?? '').toString();
      if (val.trim().isEmpty) return const SizedBox.shrink();
      return Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Row(
          children: [
            Expanded(child: SelectableText('$label: $val', style: TextStyle(color: cs.onSurface))),
            IconButton(
              tooltip: 'Copy',
              icon: const Icon(Icons.copy),
              onPressed: () => _copy(context, val),
            ),
          ],
        ),
      );
    }

    return [
      row('Portfolio', 'portfolioUrl', 'portfolio'),
      row('GitHub', 'github'),
      row('LinkedIn', 'linkedin'),
      row('CV', 'cvUrl', 'cv'),
    ];
  }
}

class _Pill extends StatelessWidget {
  final String label;
  final String value;
  const _Pill({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text('$label: $value', style: const TextStyle(fontSize: 12)),
    );
  }
}

class _StatBox extends StatelessWidget {
  final String title;
  final String value;
  const _StatBox({required this.title, required this.value});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: cs.primaryContainer.withOpacity(0.4),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: cs.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: TextStyle(color: cs.onSurfaceVariant, fontSize: 12)),
          const SizedBox(height: 8),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 18)),
        ],
      ),
    );
  }
}

/// Simple CSV converter without extra packages
class ListToCsvConverter {
  const ListToCsvConverter();

  String convert(List<List<String>> rows) {
    String esc(String s) {
      final needs = s.contains(',') || s.contains('"') || s.contains('\n');
      if (!needs) return s;
      return '"${s.replaceAll('"', '""')}"';
    }

    return rows.map((r) => r.map((c) => esc(c)).join(',')).join('\n');
  }
}
