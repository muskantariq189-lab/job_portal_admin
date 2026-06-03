import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../services/admin_job_service.dart';

class AdminManageJobsScreen extends StatefulWidget {
  const AdminManageJobsScreen({super.key});

  @override
  State<AdminManageJobsScreen> createState() => _AdminManageJobsScreenState();
}

class _AdminManageJobsScreenState extends State<AdminManageJobsScreen> {
  final _svc = AdminJobService();
  String q = '';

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

        title: const Text('Manage Jobs'),
        actions: [
          IconButton(
            tooltip: 'Add Job',
            icon: const Icon(Icons.add),
            onPressed: () => context.go('/admin/jobs/new'),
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
                    labelText: 'Search (title / department / province / project)',
                  ),
                  onChanged: (v) => setState(() => q = v.trim().toLowerCase()),
                ),
                const SizedBox(height: 12),

                Expanded(
                  child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                    stream: _svc.watchAllJobs(),
                    builder: (context, snap) {
                      if (snap.hasError) {
                        return Text(
                          'Error: ${snap.error}',
                          style: TextStyle(color: cs.error),
                        );
                      }
                      if (!snap.hasData) {
                        return const Center(child: CircularProgressIndicator());
                      }

                      final docs = snap.data!.docs;

                      final filtered = docs.where((d) {
                        final m = d.data();
                        final s = [
                          (m['title'] ?? ''),
                          (m['department'] ?? ''),
                          (m['province'] ?? ''),
                          (m['project'] ?? ''),
                        ].join(' ').toLowerCase();

                        return q.isEmpty ? true : s.contains(q);
                      }).toList();

                      if (filtered.isEmpty) {
                        return const Center(child: Text('No jobs found.'));
                      }

                      return ListView.builder(
                        itemCount: filtered.length,
                        itemBuilder: (context, i) {
                          final d = filtered[i];
                          final id = d.id;
                          final m = d.data();

                          final title = (m['title'] ?? '').toString();
                          final dept = (m['department'] ?? '').toString();
                          final province = (m['province'] ?? '').toString();
                          final project = (m['project'] ?? '').toString();
                          final isActive = (m['isActive'] ?? true) == true;

                          String lastDateText = '';
                          final lastApply = m['lastApplyDate'];
                          if (lastApply is Timestamp) {
                            final dt = lastApply.toDate();
                            lastDateText =
                            '${dt.day.toString().padLeft(2, '0')}-${dt.month.toString().padLeft(2, '0')}-${dt.year}';
                          }

                          return Card(
                            child: Padding(
                              padding: const EdgeInsets.all(12),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          title.isEmpty ? '(Untitled)' : title,
                                          style: const TextStyle(
                                            fontSize: 16,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                      ),
                                      _ActiveChip(active: isActive),
                                    ],
                                  ),
                                  const SizedBox(height: 8),

                                  Wrap(
                                    spacing: 8,
                                    runSpacing: 6,
                                    children: [
                                      _Chip('Dept: $dept'),
                                      _Chip('Project: $project'),
                                      _Chip('Province: $province'),
                                      if (lastDateText.isNotEmpty) _Chip('Last: $lastDateText'),
                                    ],
                                  ),

                                  const SizedBox(height: 10),
                                  Row(
                                    children: [
                                      // Active toggle
                                      Expanded(
                                        child: OutlinedButton.icon(
                                          icon: Icon(isActive
                                              ? Icons.visibility_off_outlined
                                              : Icons.visibility_outlined),
                                          label: Text(isActive ? 'Deactivate' : 'Activate'),
                                          onPressed: () async {
                                            await _svc.toggleActive(id, !isActive);
                                          },
                                        ),
                                      ),
                                      const SizedBox(width: 10),

                                      // Edit
                                      // Edit
                                      Expanded(
                                        child: FilledButton.icon(
                                          icon: const Icon(Icons.edit_outlined),
                                          label: const Text('Edit'),
                                          onPressed: () => context.go('/admin/jobs/$id/edit'),
                                        ),
                                      ),

                                      const SizedBox(width: 10),

                                      // Delete
                                      IconButton(
                                        tooltip: 'Delete',
                                        icon: const Icon(Icons.delete_outline),
                                        onPressed: () => _confirmDelete(context, id, title),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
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

      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.go('/admin/jobs/new'),
        icon: const Icon(Icons.add),
        label: const Text('New Job'),
      ),
    );
  }

  Future<void> _confirmDelete(BuildContext context, String id, String title) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete job?'),
        content: Text('Are you sure you want to delete:\n\n${title.isEmpty ? id : title}'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (ok == true) {
      await _svc.deleteJob(id);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Job deleted ✅')),
        );
      }
    }
  }
}

class _Chip extends StatelessWidget {
  final String text;
  const _Chip(this.text);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(text, style: const TextStyle(fontSize: 12)),
    );
  }
}

class _ActiveChip extends StatelessWidget {
  final bool active;
  const _ActiveChip({required this.active});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final bg = active ? cs.primaryContainer : cs.errorContainer;
    final label = active ? 'ACTIVE' : 'INACTIVE';
    final icon = active ? Icons.check_circle_outline : Icons.pause_circle_outline;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: bg.withOpacity(0.75),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14),
          const SizedBox(width: 6),
          Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w900)),
        ],
      ),
    );
  }
}
