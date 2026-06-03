import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../services/admin_settings_service.dart';

class AdminSettingsScreen extends StatefulWidget {
  const AdminSettingsScreen({super.key});

  @override
  State<AdminSettingsScreen> createState() => _AdminSettingsScreenState();
}

class _AdminSettingsScreenState extends State<AdminSettingsScreen> {
  final _svc = AdminSettingsService();

  // profile controllers
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _photoUrl = TextEditingController();

  // portal settings controllers
  final _portalName = TextEditingController();
  final _supportEmail = TextEditingController();
  final _supportPhone = TextEditingController();
  final _address = TextEditingController();
  final _website = TextEditingController();

  bool _maintenanceMode = false;
  bool _notifyEmail = true;
  bool _notifyNewApplication = true;
  bool _notifyJobExpiry = false;
  bool _jobPostingEnabled = true;

  String _defaultAppStatus = 'submitted';
  static const appStatuses = ['submitted', 'reviewing', 'shortlisted', 'rejected', 'hired'];

  bool _loadingProfile = false;
  bool _loadingSettings = false;

  bool _loadedOnceProfile = false;
  bool _loadedOnceSettings = false;

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _photoUrl.dispose();

    _portalName.dispose();
    _supportEmail.dispose();
    _supportPhone.dispose();
    _address.dispose();
    _website.dispose();
    super.dispose();
  }

  String _s(dynamic v) => (v ?? '').toString();

  void _fillProfileOnce(Map<String, dynamic> m) {
    if (_loadedOnceProfile) return;
    _loadedOnceProfile = true;

    _name.text = _s(m['name']);
    _phone.text = _s(m['phone']);
    _photoUrl.text = _s(m['photoUrl']);
  }

  void _fillSettingsOnce(Map<String, dynamic> m) {
    if (_loadedOnceSettings) return;
    _loadedOnceSettings = true;

    _portalName.text = _s(m['portalName']).isEmpty ? 'Job Portal Admin' : _s(m['portalName']);
    _supportEmail.text = _s(m['supportEmail']);
    _supportPhone.text = _s(m['supportPhone']);
    _address.text = _s(m['address']);
    _website.text = _s(m['website']);

    _maintenanceMode = (m['maintenanceMode'] ?? false) == true;

    _notifyEmail = (m['notifyEmail'] ?? true) == true;
    _notifyNewApplication = (m['notifyNewApplication'] ?? true) == true;
    _notifyJobExpiry = (m['notifyJobExpiry'] ?? false) == true;

    _jobPostingEnabled = (m['jobPostingEnabled'] ?? true) == true;

    final st = _s(m['defaultApplicationStatus']).toLowerCase();
    _defaultAppStatus = appStatuses.contains(st) ? st : 'submitted';
  }

  Future<void> _saveProfile() async {
    FocusScope.of(context).unfocus();
    setState(() => _loadingProfile = true);
    try {
      await _svc.saveProfile(
        name: _name.text,
        phone: _phone.text,
        photoUrl: _photoUrl.text.isEmpty ? null : _photoUrl.text,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Profile updated ✅')));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Failed: $e')));
      }
    } finally {
      if (mounted) setState(() => _loadingProfile = false);
    }
  }

  Future<void> _saveSettings() async {
    FocusScope.of(context).unfocus();
    setState(() => _loadingSettings = true);
    try {
      await _svc.saveSettings({
        'portalName': _portalName.text.trim(),
        'supportEmail': _supportEmail.text.trim(),
        'supportPhone': _supportPhone.text.trim(),
        'address': _address.text.trim(),
        'website': _website.text.trim(),
        'maintenanceMode': _maintenanceMode,
        'notifyEmail': _notifyEmail,
        'notifyNewApplication': _notifyNewApplication,
        'notifyJobExpiry': _notifyJobExpiry,
        'defaultApplicationStatus': _defaultAppStatus,
        'jobPostingEnabled': _jobPostingEnabled,
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Settings saved ✅')));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Failed: $e')));
      }
    } finally {
      if (mounted) setState(() => _loadingSettings = false);
    }
  }

  Future<void> _resetPassword() async {
    try {
      await _svc.sendPasswordReset();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Password reset email sent ✅')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Failed: $e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final auth = FirebaseAuth.instance.currentUser;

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
        title: const Text('Settings'),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1100),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text('Account', style: TextStyle(color: cs.onSurfaceVariant, fontWeight: FontWeight.w800)),
              const SizedBox(height: 8),

              // ---------- Profile Card ----------
              StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
                stream: _svc.watchMyProfile(),
                builder: (context, snap) {
                  final m = snap.data?.data() ?? {};
                  _fillProfileOnce(m);

                  return Card(
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Admin Profile', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900)),
                          const SizedBox(height: 10),

                          Row(
                            children: [
                              CircleAvatar(
                                radius: 22,
                                backgroundColor: cs.primaryContainer,
                                child: Icon(Icons.admin_panel_settings_outlined, color: cs.onPrimaryContainer),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(auth?.email ?? '-', style: const TextStyle(fontWeight: FontWeight.w800)),
                                    Text('Role: Admin', style: TextStyle(color: cs.onSurfaceVariant)),
                                  ],
                                ),
                              ),
                            ],
                          ),

                          const SizedBox(height: 12),
                          TextField(
                            controller: _name,
                            decoration: const InputDecoration(
                              labelText: 'Display name',
                              prefixIcon: Icon(Icons.person_outline),
                            ),
                          ),
                          const SizedBox(height: 12),
                          TextField(
                            controller: _phone,
                            decoration: const InputDecoration(
                              labelText: 'Phone (optional)',
                              prefixIcon: Icon(Icons.phone_outlined),
                            ),
                          ),
                          const SizedBox(height: 12),
                          TextField(
                            controller: _photoUrl,
                            decoration: const InputDecoration(
                              labelText: 'Photo URL (optional)',
                              prefixIcon: Icon(Icons.image_outlined),
                            ),
                          ),

                          const SizedBox(height: 14),
                          Row(
                            children: [
                              Expanded(
                                child: FilledButton(
                                  onPressed: _loadingProfile ? null : _saveProfile,
                                  child: _loadingProfile
                                      ? const SizedBox(height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2))
                                      : const Text('Save Profile'),
                                ),
                              ),
                              const SizedBox(width: 10),
                              OutlinedButton.icon(
                                onPressed: _resetPassword,
                                icon: const Icon(Icons.lock_reset),
                                label: const Text('Reset Password'),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),

              const SizedBox(height: 18),
              Text('Portal Settings', style: TextStyle(color: cs.onSurfaceVariant, fontWeight: FontWeight.w800)),
              const SizedBox(height: 8),

              // ---------- Global settings card ----------
              StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
                stream: _svc.watchSettings(),
                builder: (context, snap) {
                  final m = snap.data?.data() ?? {};
                  _fillSettingsOnce(m);

                  return Column(
                    children: [
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('Organization', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900)),
                              const SizedBox(height: 10),

                              TextField(
                                controller: _portalName,
                                decoration: const InputDecoration(
                                  labelText: 'Portal name',
                                  prefixIcon: Icon(Icons.badge_outlined),
                                ),
                              ),
                              const SizedBox(height: 12),
                              TextField(
                                controller: _supportEmail,
                                decoration: const InputDecoration(
                                  labelText: 'Support email',
                                  prefixIcon: Icon(Icons.email_outlined),
                                ),
                              ),
                              const SizedBox(height: 12),
                              TextField(
                                controller: _supportPhone,
                                decoration: const InputDecoration(
                                  labelText: 'Support phone / WhatsApp',
                                  prefixIcon: Icon(Icons.support_agent_outlined),
                                ),
                              ),
                              const SizedBox(height: 12),
                              TextField(
                                controller: _address,
                                decoration: const InputDecoration(
                                  labelText: 'Address',
                                  prefixIcon: Icon(Icons.location_on_outlined),
                                ),
                              ),
                              const SizedBox(height: 12),
                              TextField(
                                controller: _website,
                                decoration: const InputDecoration(
                                  labelText: 'Website (optional)',
                                  prefixIcon: Icon(Icons.public),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),

                      const SizedBox(height: 12),

                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('Jobs & Applications', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900)),
                              const SizedBox(height: 12),

                              SwitchListTile(
                                contentPadding: EdgeInsets.zero,
                                title: const Text('Job posting enabled'),
                                subtitle: const Text('If OFF, admins cannot create/activate jobs'),
                                value: _jobPostingEnabled,
                                onChanged: (v) => setState(() => _jobPostingEnabled = v),
                              ),

                              const Divider(),
                              Row(
                                children: [
                                  const Expanded(
                                    child: Text(
                                      'Default application status',
                                      style: TextStyle(fontWeight: FontWeight.w800),
                                    ),
                                  ),
                                  DropdownButton<String>(
                                    value: _defaultAppStatus,
                                    items: appStatuses
                                        .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                                        .toList(),
                                    onChanged: (v) => setState(() => _defaultAppStatus = v ?? 'submitted'),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),

                      const SizedBox(height: 12),

                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('Notifications', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900)),
                              const SizedBox(height: 8),

                              SwitchListTile(
                                contentPadding: EdgeInsets.zero,
                                title: const Text('Email notifications'),
                                subtitle: const Text('Enable basic email alerts (manual now, automation later)'),
                                value: _notifyEmail,
                                onChanged: (v) => setState(() => _notifyEmail = v),
                              ),
                              SwitchListTile(
                                contentPadding: EdgeInsets.zero,
                                title: const Text('Notify on new application'),
                                value: _notifyNewApplication,
                                onChanged: (v) => setState(() => _notifyNewApplication = v),
                              ),
                              SwitchListTile(
                                contentPadding: EdgeInsets.zero,
                                title: const Text('Notify on job expiry'),
                                value: _notifyJobExpiry,
                                onChanged: (v) => setState(() => _notifyJobExpiry = v),
                              ),
                            ],
                          ),
                        ),
                      ),

                      const SizedBox(height: 12),

                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('System', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900)),
                              const SizedBox(height: 8),

                              SwitchListTile(
                                contentPadding: EdgeInsets.zero,
                                title: const Text('Maintenance mode'),
                                subtitle: const Text('If ON, show “portal under maintenance” in user app'),
                                value: _maintenanceMode,
                                onChanged: (v) => setState(() => _maintenanceMode = v),
                              ),
                            ],
                          ),
                        ),
                      ),

                      const SizedBox(height: 14),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton(
                          onPressed: _loadingSettings ? null : _saveSettings,
                          child: _loadingSettings
                              ? const SizedBox(height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2))
                              : const Text('Save Settings'),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
