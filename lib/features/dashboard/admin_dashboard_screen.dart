import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

class AdminDashboardScreen extends ConsumerWidget {
  const AdminDashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final w = MediaQuery.of(context).size.width;

    final crossAxisCount = w >= 1200
        ? 4
        : w >= 900
        ? 3
        : 2;

    final items = const [
      _DashItem(
        title: 'Manage Jobs',
        subtitle: 'Create / Edit / Delete jobs',
        icon: Icons.work_outline,
        route: '/admin/jobs',
      ),
      _DashItem(
        title: 'Applications',
        subtitle: 'View applicants & status',
        icon: Icons.assignment_turned_in_outlined,
        route: '/admin/applications',
      ),
      _DashItem(
        title: 'Users',
        subtitle: 'Users overview (later)',
        icon: Icons.people_outline,
        route: '/admin/users',
      ),
      _DashItem(
        title: 'Settings',
        subtitle: 'Admin settings (later)',
        icon: Icons.settings_outlined,
        route: '/admin/settings',
      ),
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Admin Dashboard'),
        actions: [
          IconButton(
            tooltip: 'Logout',
            icon: const Icon(Icons.logout),
            onPressed: () async {
              await FirebaseAuth.instance.signOut();
              if (context.mounted) context.go('/admin/login');
            },
          ),
        ],
      ),

      drawer: _AdminDrawer(
        onNav: (route) {
          Navigator.pop(context);
          context.go(route);
        },
        onLogout: () async {
          Navigator.pop(context);
          await FirebaseAuth.instance.signOut();
          if (context.mounted) context.go('/admin/login');
        },
      ),

      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1200),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Welcome 👋',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 6),
                Text(
                  'Manage jobs and track applications.',
                  style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant),
                ),
                const SizedBox(height: 16),

                Expanded(
                  child: GridView.builder(
                    itemCount: items.length,
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: crossAxisCount,
                      mainAxisSpacing: 12,
                      crossAxisSpacing: 12,
                      childAspectRatio: w >= 900 ? 1.45 : 1.25,
                    ),
                    itemBuilder: (context, i) => _DashCard(item: items[i]),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DashCard extends StatelessWidget {
  final _DashItem item;
  const _DashCard({required this.item});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => context.go(item.route),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: cs.primaryContainer.withOpacity(0.65),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(item.icon, size: 26),
              ),
              const SizedBox(height: 14),
              Text(
                item.title,
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 6),
              Text(item.subtitle, style: TextStyle(color: cs.onSurfaceVariant)),
              const Spacer(),
              Row(
                children: [
                  Text('Open', style: TextStyle(fontWeight: FontWeight.w700, color: cs.primary)),
                  const SizedBox(width: 6),
                  Icon(Icons.arrow_forward, size: 16, color: cs.primary),
                ],
              )
            ],
          ),
        ),
      ),
    );
  }
}

class _AdminDrawer extends StatelessWidget {
  final void Function(String route) onNav;
  final Future<void> Function() onLogout;

  const _AdminDrawer({required this.onNav, required this.onLogout});

  @override
  Widget build(BuildContext context) {
    return Drawer(
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          const DrawerHeader(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Text('Job Portal Admin', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
                SizedBox(height: 6),
                Text('Post jobs, review applications'),
              ],
            ),
          ),
          ListTile(
            leading: const Icon(Icons.dashboard_outlined),
            title: const Text('Dashboard'),
            onTap: () => onNav('/admin/dashboard'),
          ),
          ListTile(
            leading: const Icon(Icons.work_outline),
            title: const Text('Manage Jobs'),
            onTap: () => onNav('/admin/jobs'), // ✅ FIX
          ),
          ListTile(
            leading: const Icon(Icons.assignment_turned_in_outlined),
            title: const Text('Applications'),
            onTap: () => onNav('/admin/applications'),
          ),
          ListTile(
            leading: const Icon(Icons.people_outline),
            title: const Text('Users'),
            onTap: () => onNav('/admin/users'),
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.logout),
            title: const Text('Logout'),
            onTap: onLogout,
          ),
        ],
      ),
    );
  }
}

class _DashItem {
  final String title;
  final String subtitle;
  final IconData icon;
  final String route;

  const _DashItem({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.route,
  });
}
