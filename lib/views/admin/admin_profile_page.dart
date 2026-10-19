import 'package:apumart/services/authentication/auth_service.dart';
import 'package:apumart/views/admin/admin_notification_settings_page.dart';
import 'package:apumart/views/admin/widgets/admin_design.dart';
import 'package:apumart/views/admin/widgets/admin_section_container.dart';
import 'package:apumart/views/auth/login_page.dart';
import 'package:apumart/views/shared/change_password_page.dart';
import 'package:apumart/widgets/toast.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class AdminProfilePage extends StatelessWidget {
  const AdminProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    final authService = AuthService();
    final colors = Theme.of(context).colorScheme;
    final brightness = Theme.of(context).brightness;

    return Scaffold(
      backgroundColor: brightness == Brightness.light
          ? colors.surfaceContainerLow
          : colors.surface,
      appBar: AppBar(
        backgroundColor: brightness == Brightness.light
            ? colors.surfaceContainerLowest
            : colors.surfaceContainerHigh,
        foregroundColor: colors.onSurface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        shape: Border(
          bottom: BorderSide(
            color: colors.outlineVariant.withValues(alpha: 0.3),
            width: 1,
          ),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Admin Profile',
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w600,
            letterSpacing: -0.3,
            color: colors.onSurface,
          ),
        ),
      ),
      body: user == null
          ? const Center(child: Text('Not logged in'))
          : StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
              stream: FirebaseFirestore.instance
                  .collection('users')
                  .doc(user.uid)
                  .snapshots(),
              builder: (context, snapshot) {
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                final data = snapshot.data!.data() ?? {};
                final name = data['userName']?.toString() ?? 'Admin';
                final email = data['email']?.toString() ?? user.email ?? '';
                final phone = data['phone']?.toString() ?? 'Not set';
                final roles = (data['roles'] as List?)?.join(', ') ?? 'admin';
                final createdAt = data['createAt'];
                final createdLabel = createdAt is Timestamp
                    ? _formatDate(createdAt.toDate())
                    : 'Unknown';

                return SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(
                    AdminDesign.lg,
                    AdminDesign.xl,
                    AdminDesign.lg,
                    AdminDesign.xxl,
                  ),
                  child: Column(
                    children: [
                      // Avatar
                      Container(
                        width: 108,
                        height: 108,
                        decoration: BoxDecoration(
                          color: colors.primary.withValues(alpha: 0.12),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: colors.primary.withValues(alpha: 0.25),
                            width: 2,
                          ),
                        ),
                        child: Icon(
                          Icons.admin_panel_settings,
                          size: 52,
                          color: colors.primary,
                        ),
                      ),
                      const SizedBox(height: AdminDesign.md),
                      Text(
                        name,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.3,
                          color: colors.onSurface,
                        ),
                      ),
                      const SizedBox(height: AdminDesign.xs),
                      Text(
                        email,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 13,
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: AdminDesign.xl),

                      // Personal Information (with Edit Button)
                      AdminSectionContainer(
                        title: 'Personal Information',
                        trailing: TextButton.icon(
                          onPressed: () =>
                              _showEditDialog(context, user.uid, data),
                          style: TextButton.styleFrom(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AdminDesign.sm,
                            ),
                            minimumSize: Size.zero,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                          icon: Icon(
                            Icons.edit,
                            size: 14,
                            color: colors.primary,
                          ),
                          label: Text(
                            'Edit',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: colors.primary,
                            ),
                          ),
                        ),
                        children: [
                          AdminSectionContainer.infoRow(
                            context,
                            'Full Name',
                            name,
                          ),
                          AdminSectionContainer.infoRow(
                            context,
                            'Email Address',
                            email,
                          ),
                          AdminSectionContainer.infoRow(
                            context,
                            'Phone Number',
                            phone,
                          ),
                          AdminSectionContainer.infoRow(
                            context,
                            'Role',
                            _capitalize(roles),
                          ),
                        ],
                      ),

                      const SizedBox(height: AdminDesign.lg),

                      // Account Settings
                      AdminSectionContainer(
                        title: 'Account Settings',
                        children: [
                          _actionTile(
                            context,
                            icon: Icons.lock_outline,
                            label: 'Change Password',
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) =>
                                      ChangePasswordPage(data: data),
                                ),
                              );
                            },
                          ),
                          _actionTile(
                            context,
                            icon: Icons.notifications_none,
                            label: 'Notification Settings',
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) =>
                                      const AdminNotificationSettingsPage(),
                                ),
                              );
                            },
                          ),
                        ],
                      ),

                      const SizedBox(height: AdminDesign.lg),

                      // System Information
                      AdminSectionContainer(
                        title: 'System Information',
                        trailing: AdminStatusPill(status: 'approved'),
                        children: [
                          AdminSectionContainer.infoRow(
                            context,
                            'Account Status',
                            'Active',
                          ),
                          AdminSectionContainer.infoRow(
                            context,
                            'Created Date',
                            createdLabel,
                          ),
                          AdminSectionContainer.infoRow(
                            context,
                            'Last Login',
                            'Today',
                          ),
                        ],
                      ),

                      const SizedBox(height: AdminDesign.xl),

                      // Logout
                      SizedBox(
                        width: double.infinity,
                        height: 52,
                        child: ElevatedButton.icon(
                          onPressed: () async {
                            await authService.logout();
                            if (!context.mounted) return;
                            Navigator.pushAndRemoveUntil(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const LoginPage(),
                              ),
                              (route) => false,
                            );
                          },
                          icon: Icon(Icons.logout, color: colors.error),
                          label: Text(
                            'Log Out',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: colors.error,
                            ),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: colors.error.withValues(
                              alpha: 0.08,
                            ),
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(
                                AdminDesign.radiusSm,
                              ),
                              side: BorderSide(
                                color: colors.error.withValues(alpha: 0.20),
                                width: 1,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
    );
  }

  // ---------------------------------------------------------
  // EDIT DIALOG
  // ---------------------------------------------------------
  void _showEditDialog(
    BuildContext context,
    String uid,
    Map<String, dynamic> data,
  ) {
    final nameCtrl = TextEditingController(
      text: data['userName']?.toString() ?? '',
    );
    final phoneCtrl = TextEditingController(
      text: data['phone']?.toString() ?? '',
    );
    final formKey = GlobalKey<FormState>();
    final colors = Theme.of(context).colorScheme;

    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: colors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AdminDesign.radiusLg),
        ),
        title: Text(
          'Edit Profile',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: colors.onSurface,
          ),
        ),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: nameCtrl,
                decoration: const InputDecoration(labelText: 'Full Name'),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Enter a name' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: phoneCtrl,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(labelText: 'Phone Number'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              if (!formKey.currentState!.validate()) return;
              Navigator.pop(dialogContext);

              try {
                await FirebaseFirestore.instance
                    .collection('users')
                    .doc(uid)
                    .update({
                      'userName': nameCtrl.text.trim(),
                      'phone': phoneCtrl.text.trim(),
                    });
                if (!context.mounted) return;
                Toast.showSuccess(
                  'Profile updated',
                  context,
                  const Icon(Icons.done),
                );
              } catch (e) {
                if (!context.mounted) return;
                Toast.showError(
                  'Update failed: $e',
                  context,
                  const Icon(Icons.error),
                );
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------
  // HELPERS
  // ---------------------------------------------------------
  Widget _actionTile(
    BuildContext context, {
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    final colors = Theme.of(context).colorScheme;
    return InkWell(
      borderRadius: BorderRadius.circular(AdminDesign.radiusSm),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AdminDesign.md),
        child: Row(
          children: [
            Icon(icon, size: 20, color: colors.onSurfaceVariant),
            const SizedBox(width: AdminDesign.md),
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w500,
                  color: colors.onSurface,
                ),
              ),
            ),
            Icon(Icons.chevron_right, size: 18, color: colors.onSurfaceVariant),
          ],
        ),
      ),
    );
  }

  String _formatDate(DateTime date) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return '${date.day.toString().padLeft(2, '0')} '
        '${months[date.month - 1]} ${date.year}';
  }

  String _capitalize(String value) {
    if (value.isEmpty) return value;
    return value
        .split(', ')
        .map(
          (word) =>
              word.isEmpty ? word : word[0].toUpperCase() + word.substring(1),
        )
        .join(', ');
  }
}
