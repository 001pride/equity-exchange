import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../../../core/models/models.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../core/widgets/app_atmosphere.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  void _showChangePasswordModal(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => const _ChangePasswordModal(),
    );
  }

  void _showLanguageSelector(BuildContext context) {
    final auth = context.read<AuthProvider>();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.surface,
        title: const Text('Select Language',
            style: TextStyle(color: AppTheme.onSurface)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              title: const Text('Français (CEMAC)',
                  style: TextStyle(color: AppTheme.onSurface)),
              trailing: auth.currentUser?.preferredLanguage == UserLanguage.fr
                  ? const Icon(Icons.check, color: AppTheme.primary)
                  : null,
              onTap: () {
                auth.updateProfile(preferredLanguage: UserLanguage.fr);
                Navigator.pop(ctx);
              },
            ),
            ListTile(
              title: const Text('English',
                  style: TextStyle(color: AppTheme.onSurface)),
              trailing: auth.currentUser?.preferredLanguage == UserLanguage.en
                  ? const Icon(Icons.check, color: AppTheme.primary)
                  : null,
              onTap: () {
                auth.updateProfile(preferredLanguage: UserLanguage.en);
                Navigator.pop(ctx);
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final user = auth.currentUser;
    final account = auth.currentAccount;

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: const Text('Account & Profile'),
      ),
      body: AppAtmosphere(
        child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // User Identity Card
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppTheme.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.06),
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 56,
                      height: 56,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppTheme.primary.withValues(alpha: 0.15),
                        border: Border.all(
                          color: AppTheme.primary.withValues(alpha: 0.4),
                        ),
                      ),
                      child: Center(
                        child: Text(
                          user?.firstName?.isNotEmpty == true
                              ? user!.firstName!.substring(0, 1).toUpperCase()
                              : 'U',
                          style: const TextStyle(
                            color: AppTheme.primary,
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            user?.fullName ?? 'Trader',
                            style: const TextStyle(
                              color: AppTheme.onSurface,
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            user?.phoneNumber ?? '',
                            style: const TextStyle(
                              color: AppTheme.muted,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // Trading Account Specifications
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppTheme.surface,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Brokerage Account Info',
                      style: TextStyle(
                        color: AppTheme.onSurface,
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    _buildInfoRow('Account Number',
                        account?.accountNumber ?? 'EXS-DEMO-001'),
                    const Divider(color: Colors.white10, height: 16),
                    _buildInfoRow('Account Type', account?.type ?? 'INDIVIDUAL'),
                    const Divider(color: Colors.white10, height: 16),
                    _buildInfoRow('Base Currency', account?.baseCurrency ?? 'XAF'),
                    const Divider(color: Colors.white10, height: 16),
                    _buildInfoRow(
                        'Status', account?.status ?? 'ACTIVE', color: AppTheme.positive),
                    if (user?.dateOfBirth != null) ...[
                      const Divider(color: Colors.white10, height: 16),
                      _buildInfoRow(
                          'Birth Date', DateFormatter.formatDate(user!.dateOfBirth)),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // Settings Action Items
              Container(
                decoration: BoxDecoration(
                  color: AppTheme.surface,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Column(
                  children: [
                    ListTile(
                      leading: const Icon(Icons.language_rounded,
                          color: AppTheme.primary),
                      title: const Text('Language (Langue)',
                          style: TextStyle(color: AppTheme.onSurface)),
                      subtitle: Text(
                        user?.preferredLanguage == UserLanguage.fr
                            ? 'Français'
                            : 'English',
                        style: const TextStyle(color: AppTheme.muted, fontSize: 12),
                      ),
                      trailing: const Icon(Icons.chevron_right,
                          color: AppTheme.muted),
                      onTap: () => _showLanguageSelector(context),
                    ),
                    const Divider(color: Colors.white10, height: 1),
                    ListTile(
                      leading: const Icon(Icons.lock_reset_rounded,
                          color: AppTheme.primary),
                      title: const Text('Change Password',
                          style: TextStyle(color: AppTheme.onSurface)),
                      trailing: const Icon(Icons.chevron_right,
                          color: AppTheme.muted),
                      onTap: () => _showChangePasswordModal(context),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 32),

              // Logout Button
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppTheme.negative,
                  side: const BorderSide(color: AppTheme.negative),
                  minimumSize: const Size(double.infinity, 50),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                icon: const Icon(Icons.logout_rounded),
                label: const Text('Sign Out of EXS'),
                onPressed: () async {
                  await auth.logout();
                  if (context.mounted) {
                    context.go('/login');
                  }
                },
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
        ),
      ),
    );
  }

  Widget _buildInfoRow(String label, String value, {Color? color}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: const TextStyle(color: AppTheme.muted, fontSize: 13)),
        Text(
          value,
          style: TextStyle(
            color: color ?? AppTheme.onSurface,
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

// ── Change Password Modal ─────────────────────────────────────────────────────

class _ChangePasswordModal extends StatefulWidget {
  const _ChangePasswordModal();

  @override
  State<_ChangePasswordModal> createState() => _ChangePasswordModalState();
}

class _ChangePasswordModalState extends State<_ChangePasswordModal> {
  final _currentController = TextEditingController();
  final _newController = TextEditingController();
  bool _isLoading = false;

  @override
  void dispose() {
    _currentController.dispose();
    _newController.dispose();
    super.dispose();
  }

  Future<void> _handleChange() async {
    final cur = _currentController.text;
    final n = _newController.text;
    if (cur.isEmpty || n.length < 6) return;

    setState(() => _isLoading = true);
    final auth = context.read<AuthProvider>();
    final success = await auth.changePassword(
      currentPassword: cur,
      newPassword: n,
    );
    setState(() => _isLoading = false);

    if (success && mounted) {
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: AppTheme.surface,
          content: Text(
            'Password updated successfully!',
            style: TextStyle(color: AppTheme.primary),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: 24,
        right: 24,
        top: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Change Password',
                style: TextStyle(
                  color: AppTheme.onSurface,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              IconButton(
                icon: const Icon(Icons.close, color: AppTheme.muted),
                onPressed: () => Navigator.pop(context),
              ),
            ],
          ),
          const SizedBox(height: 18),
          TextFormField(
            controller: _currentController,
            obscureText: true,
            style: const TextStyle(color: AppTheme.onSurface),
            decoration: const InputDecoration(
              labelText: 'Current Password',
            ),
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _newController,
            obscureText: true,
            style: const TextStyle(color: AppTheme.onSurface),
            decoration: const InputDecoration(
              labelText: 'New Password (min 6 characters)',
            ),
          ),
          const SizedBox(height: 24),
          ElevatedButton(
            onPressed: _isLoading ? null : _handleChange,
            child: _isLoading
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('Update Password'),
          ),
        ],
      ),
    );
  }
}
