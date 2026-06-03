import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../services/admin_job_service.dart';

class AdminJobFormScreen extends StatefulWidget {
  final String? jobId; // null => create, else edit
  const AdminJobFormScreen({super.key, this.jobId});

  @override
  State<AdminJobFormScreen> createState() => _AdminJobFormScreenState();
}

class _AdminJobFormScreenState extends State<AdminJobFormScreen> {
  final _svc = AdminJobService();
  final _formKey = GlobalKey<FormState>();

  final _title = TextEditingController();
  final _dept = TextEditingController();
  final _project = TextEditingController();
  final _province = TextEditingController();
  final _lastApply = TextEditingController();

  final _degreeLevel = TextEditingController();
  final _degreeArea = TextEditingController();
  final _description = TextEditingController();
  final _responsibilities = TextEditingController();

  bool _isActive = true;
  bool _loading = false;
  bool _loaded = false;

  @override
  void dispose() {
    _title.dispose();
    _dept.dispose();
    _project.dispose();
    _province.dispose();
    _lastApply.dispose();
    _degreeLevel.dispose();
    _degreeArea.dispose();
    _description.dispose();
    _responsibilities.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    if (widget.jobId != null) _loadJob();
  }

  Future<void> _loadJob() async {
    setState(() => _loading = true);
    try {
      final snap = await FirebaseFirestore.instance.collection('jobs').doc(widget.jobId).get();
      final m = snap.data() ?? {};

      _title.text = (m['title'] ?? '').toString();
      _dept.text = (m['department'] ?? '').toString();
      _project.text = (m['project'] ?? '').toString();
      _province.text = (m['province'] ?? '').toString();

      _degreeLevel.text = (m['degreeLevel'] ?? '').toString();
      _degreeArea.text = (m['degreeArea'] ?? '').toString();
      _description.text = (m['description'] ?? '').toString();
      _responsibilities.text = (m['responsibilities'] ?? '').toString();

      _isActive = (m['isActive'] ?? true) == true;

      final lastApply = m['lastApplyDate'];
      if (lastApply is Timestamp) {
        final dt = lastApply.toDate();
        _lastApply.text =
        '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';
      }

      _loaded = true;
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  String? _req(String? v) => (v ?? '').trim().isEmpty ? 'Required' : null;

  DateTime? _parseDate(String s) {
    // expects YYYY-MM-DD
    final parts = s.trim().split('-');
    if (parts.length != 3) return null;
    final y = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    final d = int.tryParse(parts[2]);
    if (y == null || m == null || d == null) return null;
    return DateTime(y, m, d);
  }

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;

    final dt = _parseDate(_lastApply.text);
    if (dt == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Last apply date must be YYYY-MM-DD')),
      );
      return;
    }

    setState(() => _loading = true);
    try {
      final data = <String, dynamic>{
        'title': _title.text.trim(),
        'department': _dept.text.trim(),
        'project': _project.text.trim(),
        'province': _province.text.trim(),
        'lastApplyDate': Timestamp.fromDate(dt),
        'degreeLevel': _degreeLevel.text.trim(),
        'degreeArea': _degreeArea.text.trim(),
        'description': _description.text.trim(),
        'responsibilities': _responsibilities.text.trim(),
        'isActive': _isActive,
      };

      if (widget.jobId == null) {
        await _svc.createJob(data);
      } else {
        await _svc.updateJob(widget.jobId!, data);
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(widget.jobId == null ? 'Job created ✅' : 'Job updated ✅')),
      );

      context.go('/admin/jobs');
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed: $e')),
      );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.jobId != null;

    return Scaffold(
      appBar: AppBar(
        title: Text(isEdit ? 'Edit Job' : 'New Job'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go('/admin/jobs');
            }
          },
        ),

      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 900),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: _loading && isEdit && !_loaded
                    ? const SizedBox(height: 220, child: Center(child: CircularProgressIndicator()))
                    : Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: _title,
                              decoration: const InputDecoration(
                                labelText: 'Job Title *',
                                prefixIcon: Icon(Icons.work_outline),
                              ),
                              validator: _req,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: TextFormField(
                              controller: _dept,
                              decoration: const InputDecoration(
                                labelText: 'Department *',
                                prefixIcon: Icon(Icons.apartment_outlined),
                              ),
                              validator: _req,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),

                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: _project,
                              decoration: const InputDecoration(
                                labelText: 'Project',
                                prefixIcon: Icon(Icons.folder_outlined),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: TextFormField(
                              controller: _province,
                              decoration: const InputDecoration(
                                labelText: 'Province *',
                                prefixIcon: Icon(Icons.location_on_outlined),
                              ),
                              validator: _req,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),

                      TextFormField(
                        controller: _lastApply,
                        decoration: const InputDecoration(
                          labelText: 'Last Apply Date (YYYY-MM-DD) *',
                          prefixIcon: Icon(Icons.event_outlined),
                          hintText: '2026-01-15',
                        ),
                        validator: _req,
                      ),
                      const SizedBox(height: 12),

                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: _degreeLevel,
                              decoration: const InputDecoration(
                                labelText: 'Degree Level',
                                prefixIcon: Icon(Icons.school_outlined),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: TextFormField(
                              controller: _degreeArea,
                              decoration: const InputDecoration(
                                labelText: 'Degree Area',
                                prefixIcon: Icon(Icons.menu_book_outlined),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),

                      TextFormField(
                        controller: _description,
                        maxLines: 5,
                        decoration: const InputDecoration(
                          labelText: 'Job Description',
                          alignLabelWithHint: true,
                        ),
                      ),
                      const SizedBox(height: 12),

                      TextFormField(
                        controller: _responsibilities,
                        maxLines: 5,
                        decoration: const InputDecoration(
                          labelText: 'Responsibilities',
                          alignLabelWithHint: true,
                        ),
                      ),
                      const SizedBox(height: 12),

                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        value: _isActive,
                        onChanged: (v) => setState(() => _isActive = v),
                        title: const Text('Active Job'),
                        subtitle: const Text('If OFF, users won’t see this job.'),
                      ),

                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton(
                          onPressed: _loading ? null : _save,
                          child: _loading
                              ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                              : Text(isEdit ? 'Save Changes' : 'Create Job'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
