import 'package:apumart/services/authentication/auth_service.dart';
import 'package:apumart/views/admin/widgets/admin_design.dart';
import 'package:apumart/views/admin/widgets/admin_section_container.dart';
import 'package:apumart/views/auth/login_page.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

/// Admin Profile page.
///
/// Matches the wireframe (Figure 8) with:
/// - Large circular avatar
/// - Name + email
/// - Personal Information card
/// - Account Settings card
/// - System Information card
/// - Log Out button
///
/// Fully theme-aware (light + dark) via AdminDesign + colorScheme.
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
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (!snapshot.hasData) {
                  return const Center(child: Text('User not found'));
                }

                final data = snapshot.data!.data() ?? {};
                final name = data['userName']?.toString() ?? 'Admin';
                final email =
                    data['email']?.toString() ?? user.email ?? '';
                final phone = data['phone']?.toString() ?? 'Not set';
                final roles =
                    (data['roles'] as List?)?.join(', ') ?? 'admin';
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
                      // --------------------------------------------------
                      // Avatar
                      // --------------------------------------------------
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

                      // --------------------------------------------------
                      // Name + email
                      // --------------------------------------------------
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

                      // --------------------------------------------------
                      // Personal Information
                      // --------------------------------------------------
                      AdminSectionContainer(
                        title: 'Personal Information',
                        children: [
                          AdminSectionContainer.infoRow(
                              context, 'Full Name', name),
                          AdminSectionContainer.infoRow(
                              context, 'Email Address', email),
                          AdminSectionContainer.infoRow(
                              context, 'Phone Number', phone),
                          AdminSectionContainer.infoRow(
                              context, 'Role', _capitalize(roles)),
                        ],
                      ),

                      const SizedBox(height: AdminDesign.lg),

                      // --------------------------------------------------
                      // Account Settings
                      // --------------------------------------------------
                      AdminSectionContainer(
                        title: 'Account Settings',
                        children: [
                          _actionTile(
                            context,
                            icon: Icons.lock_outline,
                            label: 'Change Password',
                            onTap: () {
                              // TODO: Navigate to ChangePasswordPage
                            },
                          ),
                          _actionTile(
                            context,
                            icon: Icons.notifications_none,
                            label: 'Notification Settings',
                            onTap: () {
                              // TODO: Navigate to notification settings
                            },
                          ),
                        ],
                      ),

                      const SizedBox(height: AdminDesign.lg),

                      // --------------------------------------------------
                      // System Information
                      // --------------------------------------------------
                      AdminSectionContainer(
                        title: 'System Information',
                        trailing: AdminStatusPill(status: 'approved'),
                        children: [
                          AdminSectionContainer.infoRow(
                              context, 'Account Status', 'Active'),
                          AdminSectionContainer.infoRow(
                              context, 'Created Date', createdLabel),
                          AdminSectionContainer.infoRow(
                              context, 'Last Login', 'Today'),
                        ],
                      ),

                      const SizedBox(height: AdminDesign.xl),

                      // --------------------------------------------------
                      // Logout button
                      // --------------------------------------------------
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
                            backgroundColor:
                                colors.error.withValues(alpha: 0.08),
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(
                                  AdminDesign.radiusSm),
                              side: BorderSide(
                                color:
                                    colors.error.withValues(alpha: 0.20),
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

  // ---------------------------------------------------------------------
  // Helpers
  // ---------------------------------------------------------------------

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
            Icon(
              Icons.chevron_right,
              size: 18,
              color: colors.onSurfaceVariant,
            ),
          ],
        ),
      ),
    );
  }

  String _formatDate(DateTime date) {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    return '${date.day.toString().padLeft(2, '0')} '
        '${months[date.month - 1]} ${date.year}';
  }

  String _capitalize(String value) {
    if (value.isEmpty) return value;
    return value
        .split(', ')
        .map((word) => word.isEmpty
            ? word
            : word[0].toUpperCase() + word.substring(1))
        .join(', ');
  }
}