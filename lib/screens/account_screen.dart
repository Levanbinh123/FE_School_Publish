import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/models.dart';
import '../state/auth_provider.dart';
import '../widgets/common.dart';

class AccountScreen extends StatelessWidget {
  final UserSession session;
  final List<Widget> extraTiles;
  const AccountScreen({
    super.key,
    required this.session,
    this.extraTiles = const [],
  });

  @override
  Widget build(BuildContext context) {
    final auth = context.read<AuthProvider>();
    final cs = Theme.of(context).colorScheme;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 30,
                  backgroundColor: cs.primaryContainer,
                  child: Text(
                    session.displayName.trim().isEmpty
                        ? '?'
                        : session.displayName.characters.first.toUpperCase(),
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        session.displayName,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      Text(
                        session.email,
                        style: TextStyle(color: Theme.of(context).hintColor),
                      ),
                      const SizedBox(height: 6),
                      StatusChip(_roleLabel(session), cs.primary),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        ...extraTiles,
        ListTile(
          leading: const Icon(Icons.dns),
          title: const Text('Máy chủ'),
          subtitle: Text(auth.baseUrl),
        ),
        const Divider(),
        ListTile(
          leading: Icon(Icons.logout, color: cs.error),
          title: Text('Đăng xuất', style: TextStyle(color: cs.error)),
          onTap: () async {
            if (await confirmDialog(
              context,
              'Đăng xuất',
              'Bạn có chắc muốn đăng xuất?',
              okText: 'Đăng xuất',
            )) {
              await auth.logout();
            }
          },
        ),
      ],
    );
  }

  static String _roleLabel(UserSession s) {
    if (s.isAdmin) return 'Quản trị viên';
    if (s.isAccountant) return 'Kế toán';
    if (s.isTeacher && !s.isStudent) return 'Giáo viên';
    return 'Sinh viên';
  }
}
