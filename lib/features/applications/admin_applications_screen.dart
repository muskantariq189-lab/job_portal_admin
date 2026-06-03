import 'dart:convert';
// ignore: avoid_web_libraries_in_flutter
import 'dart:html' as html;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:go_router/go_router.dart';

import '../../services/admin_application_service.dart';

class AdminApplicationsScreen extends StatefulWidget {
  const AdminApplicationsScreen({super.key});

  @override
  State<AdminApplicationsScreen> createState() => _AdminApplicationsScreenState();
}

class _AdminApplicationsScreenState extends State<AdminApplicationsScreen> {
  final _svc = AdminApplicationService();

  String q = '';
  String statusFilter = 'all';

  static const statuses = ['all', 'submitted', 'reviewing', 'shortlisted', 'rejected', 'hired'];

  List<QueryDocumentSnapshot<Map<String, dynamic>>> _lastFiltered = [];

  // users/{uid}/appliedJobs/{jobId}
  String _uidFromDoc(QueryDocumentSnapshot<Map<String, dynamic>> d) {
    try {
      return d.reference.parent.parent?.id ?? '';
    } catch (_) {
      return '';
    }
  }

  String _jobIdFromDoc(QueryDocumentSnapshot<Map<String, dynamic>> d) {
    final m = d.data();
    return (m['jobId'] ?? d.id).toString();
  }

  DateTime _appliedAtFromDoc(QueryDocumentSnapshot<Map<String, dynamic>> d) {
    final m = d.data();
    final ts = m['appliedAt'];
    if (ts is Timestamp) return ts.toDate();
    return DateTime.fromMillisecondsSinceEpoch(0);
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
        title: const Text('Applications'),
        actions: [
          IconButton(
            tooltip: 'Export CSV',
            icon: const Icon(Icons.table_view_outlined),
            onPressed: () => _exportCsv(context),
          ),
          IconButton(
            tooltip: 'Export PDF',
            icon: const Icon(Icons.picture_as_pdf_outlined),
            onPressed: () => _exportPdf(context),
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
                    labelText: 'Search (uid / jobId / status)',
                  ),
                  onChanged: (v) => setState(() => q = v.trim().toLowerCase()),
                ),
                const SizedBox(height: 12),

                // ✅ Local filter chips (NO Firestore where)
                SizedBox(
                  height: 42,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    children: statuses.map((s) {
                      final selected = statusFilter == s;
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(s == 'all' ? 'All' : s),
                          selected: selected,
                          onSelected: (_) => setState(() => statusFilter = s),
                        ),
                      );
                    }).toList(),
                  ),
                ),
                const SizedBox(height: 12),

                Expanded(
                  child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                    // ✅ IMPORTANT: no orderBy, no where => no index problems
                    stream: _svc.watchAllApplications(),
                    builder: (context, snap) {
                      if (snap.hasError) {
                        return Text('Error: ${snap.error}', style: TextStyle(color: cs.error));
                      }
                      if (!snap.hasData) {
                        return const Center(child: CircularProgressIndicator());
                      }

                      final docs = snap.data!.docs;

                      // ✅ Local filter + local sort
                      final filtered = docs.where((d) {
                        final m = d.data();

                        final uid = (m['uid'] ?? '').toString().trim().isNotEmpty
                            ? (m['uid'] ?? '').toString()
                            : _uidFromDoc(d);

                        final jobId = _jobIdFromDoc(d);
                        final status = (m['status'] ?? 'submitted').toString().toLowerCase();

                        final matchesStatus = statusFilter == 'all' ? true : status == statusFilter;

                        final hay = '$uid $jobId $status'.toLowerCase();
                        final matchesSearch = q.isEmpty ? true : hay.contains(q);

                        return matchesStatus && matchesSearch;
                      }).toList();

                      // newest first (local sort)
                      filtered.sort((a, b) => _appliedAtFromDoc(b).compareTo(_appliedAtFromDoc(a)));

                      _lastFiltered = filtered;

                      if (filtered.isEmpty) {
                        return const Center(child: Text('No applications found.'));
                      }

                      return ListView.builder(
                        itemCount: filtered.length,
                        itemBuilder: (_, i) {
                          final d = filtered[i];
                          final m = d.data();

                          final uid = (m['uid'] ?? '').toString().trim().isNotEmpty
                              ? (m['uid'] ?? '').toString()
                              : _uidFromDoc(d);

                          final jobId = _jobIdFromDoc(d);
                          final status = (m['status'] ?? 'submitted').toString();

                          return InkWell(
                            borderRadius: BorderRadius.circular(18),
                            onTap: () => _openDetailModal(context, uid: uid, jobId: jobId, appData: m),
                            child: Card(
                              child: Padding(
                                padding: const EdgeInsets.all(12),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
                                      stream: _svc.watchJob(jobId),
                                      builder: (context, jobSnap) {
                                        final job = jobSnap.data?.data() ?? {};
                                        final title = (job['title'] ?? '').toString();
                                        final dept = (job['department'] ?? '').toString();

                                        return Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              title.isEmpty ? 'Job: $jobId' : title,
                                              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                                            ),
                                            if (dept.isNotEmpty)
                                              Padding(
                                                padding: const EdgeInsets.only(top: 4),
                                                child: Text(dept, style: TextStyle(color: cs.onSurfaceVariant)),
                                              ),
                                          ],
                                        );
                                      },
                                    ),
                                    const SizedBox(height: 10),
                                    Wrap(
                                      spacing: 8,
                                      runSpacing: 6,
                                      children: [
                                        _Chip('UID: $uid'),
                                        _Chip('JobId: $jobId'),
                                        _StatusChip(status),
                                      ],
                                    ),
                                    const SizedBox(height: 10),

                                    Row(
                                      children: [
                                        const Text('Status:'),
                                        const SizedBox(width: 10),
                                        DropdownButton<String>(
                                          value: status.toLowerCase(),
                                          items: const [
                                            DropdownMenuItem(value: 'submitted', child: Text('Submitted')),
                                            DropdownMenuItem(value: 'reviewing', child: Text('Reviewing')),
                                            DropdownMenuItem(value: 'shortlisted', child: Text('Shortlisted')),
                                            DropdownMenuItem(value: 'rejected', child: Text('Rejected')),
                                            DropdownMenuItem(value: 'hired', child: Text('Hired')),
                                          ],
                                          onChanged: uid.isEmpty
                                              ? null
                                              : (v) async {
                                            if (v == null) return;
                                            await _svc.updateStatus(uid: uid, jobId: jobId, status: v);
                                            if (mounted) {
                                              ScaffoldMessenger.of(context).showSnackBar(
                                                SnackBar(content: Text('Status updated: $v ✅')),
                                              );
                                            }
                                          },
                                        ),
                                        const Spacer(),
                                        Text('Tap for details', style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant)),
                                      ],
                                    ),
                                  ],
                                ),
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
    );
  }

  Future<void> _openDetailModal(
      BuildContext context, {
        required String uid,
        required String jobId,
        required Map<String, dynamic> appData,
      }) async {
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _ApplicationDetailSheet(uid: uid, jobId: jobId, appData: appData, svc: _svc),
    );
  }

  Future<void> _exportCsv(BuildContext context) async {
    if (_lastFiltered.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('No data to export.')));
      return;
    }

    final rows = <List<String>>[
      ['uid', 'jobId', 'status', 'currentSalary', 'expectedSalary', 'appliedAt'],
    ];

    for (final d in _lastFiltered) {
      final m = d.data();

      final uid = (m['uid'] ?? '').toString().trim().isNotEmpty
          ? (m['uid'] ?? '').toString()
          : _uidFromDoc(d);

      final jobId = _jobIdFromDoc(d);
      final status = (m['status'] ?? '').toString();
      final csal = (m['currentSalary'] ?? '').toString();
      final esal = (m['expectedSalary'] ?? '').toString();

      String appliedAt = '';
      final ts = m['appliedAt'];
      if (ts is Timestamp) appliedAt = ts.toDate().toIso8601String();

      rows.add([uid, jobId, status, csal, esal, appliedAt]);
    }

    final csv = const ListToCsvConverter().convert(rows);
    final bytes = utf8.encode(csv);

    final blob = html.Blob([bytes], 'text/csv;charset=utf-8;');
    final url = html.Url.createObjectUrlFromBlob(blob);
    html.AnchorElement(href: url)
      ..setAttribute('download', 'applications.csv')
      ..click();
    html.Url.revokeObjectUrl(url);

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('CSV downloaded ✅')));
    }
  }

  Future<void> _exportPdf(BuildContext context) async {
    if (_lastFiltered.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('No data to export.')));
      return;
    }

    final doc = pw.Document();

    doc.addPage(
      pw.MultiPage(
        build: (ctx) => [
          pw.Text('Applications Report', style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold)),
          pw.SizedBox(height: 10),
          pw.Table.fromTextArray(
            headers: ['UID', 'JobId', 'Status', 'Current', 'Expected'],
            data: _lastFiltered.map((d) {
              final m = d.data();
              final uid = (m['uid'] ?? '').toString().trim().isNotEmpty ? (m['uid'] ?? '').toString() : _uidFromDoc(d);
              return [
                uid,
                _jobIdFromDoc(d),
                (m['status'] ?? '').toString(),
                (m['currentSalary'] ?? '').toString(),
                (m['expectedSalary'] ?? '').toString(),
              ];
            }).toList(),
          ),
        ],
      ),
    );

    final bytes = await doc.save();
    await Printing.sharePdf(bytes: bytes, filename: 'applications.pdf');

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('PDF export started ✅')));
    }
  }
}

// ---------------- Detail Sheet ----------------

class _ApplicationDetailSheet extends StatelessWidget {
  final String uid;
  final String jobId;
  final Map<String, dynamic> appData;
  final AdminApplicationService svc;

  const _ApplicationDetailSheet({
    required this.uid,
    required this.jobId,
    required this.appData,
    required this.svc,
  });

  String _fmtDate(dynamic ts) {
    if (ts is Timestamp) {
      final dt = ts.toDate();
      return '${dt.day.toString().padLeft(2, '0')}-${dt.month.toString().padLeft(2, '0')}-${dt.year}';
    }
    return '';
  }

  Future<void> _copy(BuildContext context, String text) async {
    await Clipboard.setData(ClipboardData(text: text));
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Copied ✅')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    final currentSalary = (appData['currentSalary'] ?? '').toString();
    final expectedSalary = (appData['expectedSalary'] ?? '').toString();
    final status = (appData['status'] ?? 'submitted').toString();
    final appliedOn = _fmtDate(appData['appliedAt']);

    return SafeArea(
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
              Text('Application Detail', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: cs.primary)),
              const SizedBox(height: 12),

              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  _Chip('UID: $uid'),
                  _Chip('JobId: $jobId'),
                  if (appliedOn.isNotEmpty) _Chip('Applied: $appliedOn'),
                  _StatusChip(status),
                ],
              ),
              const SizedBox(height: 14),

              StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
                stream: svc.watchJob(jobId),
                builder: (_, jobSnap) {
                  final job = jobSnap.data?.data() ?? {};
                  final title = (job['title'] ?? '').toString();
                  final dept = (job['department'] ?? '').toString();
                  final province = (job['province'] ?? '').toString();
                  final project = (job['project'] ?? '').toString();

                  return Card(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(title.isEmpty ? 'Job: $jobId' : title, style: const TextStyle(fontWeight: FontWeight.w900)),
                          const SizedBox(height: 6),
                          if (dept.isNotEmpty) Text('Dept: $dept'),
                          if (province.isNotEmpty) Text('Province: $province'),
                          if (project.isNotEmpty) Text('Project: $project'),
                        ],
                      ),
                    ),
                  );
                },
              ),

              const SizedBox(height: 12),

              Card(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Salary Expectation', style: TextStyle(fontWeight: FontWeight.w900)),
                      const SizedBox(height: 6),
                      Text('Current: ${currentSalary.isEmpty ? '-' : currentSalary}'),
                      Text('Expected: ${expectedSalary.isEmpty ? '-' : expectedSalary}'),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 12),

              StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
                stream: svc.watchPortfolioMain(uid),
                builder: (_, snap) {
                  final exists = (snap.data?.exists ?? false);
                  final data = snap.data?.data() ?? {};

                  if (!exists || data.isEmpty) {
                    return Card(
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Row(
                          children: const [
                            Icon(Icons.info_outline),
                            SizedBox(width: 10),
                            Expanded(child: Text('Portfolio not found for this user.')),
                          ],
                        ),
                      ),
                    );
                  }

                  final portfolioUrl = (data['portfolioUrl'] ?? data['portfolio'] ?? '').toString();
                  final github = (data['github'] ?? '').toString();
                  final linkedin = (data['linkedin'] ?? '').toString();
                  final cv = (data['cvUrl'] ?? data['cv'] ?? '').toString();

                  Widget row(String label, String val) {
                    if (val.trim().isEmpty) return const SizedBox();
                    return Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Row(
                        children: [
                          Expanded(child: SelectableText('$label: $val')),
                          IconButton(
                            tooltip: 'Copy',
                            icon: const Icon(Icons.copy),
                            onPressed: () => _copy(context, val),
                          ),
                        ],
                      ),
                    );
                  }

                  return Card(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Applicant Portfolio', style: TextStyle(fontWeight: FontWeight.w900)),
                          row('Portfolio', portfolioUrl),
                          row('GitHub', github),
                          row('LinkedIn', linkedin),
                          row('CV', cv),
                        ],
                      ),
                    ),
                  );
                },
              ),

              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Close'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ---------------- small widgets ----------------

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

class _StatusChip extends StatelessWidget {
  final String status;
  const _StatusChip(this.status);

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final s = status.toLowerCase();

    IconData icon = Icons.send_outlined;
    String label = s;

    switch (s) {
      case 'submitted':
        icon = Icons.send_outlined;
        label = 'Submitted';
        break;
      case 'reviewing':
        icon = Icons.hourglass_top;
        label = 'Reviewing';
        break;
      case 'shortlisted':
        icon = Icons.star_border;
        label = 'Shortlisted';
        break;
      case 'rejected':
        icon = Icons.cancel_outlined;
        label = 'Rejected';
        break;
      case 'hired':
        icon = Icons.verified_outlined;
        label = 'Hired';
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: cs.primaryContainer.withOpacity(0.55),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14),
          const SizedBox(width: 6),
          Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }
}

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
