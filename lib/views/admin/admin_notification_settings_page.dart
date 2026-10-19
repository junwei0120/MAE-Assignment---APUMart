import 'package:apumart/views/admin/widgets/admin_design.dart';
import 'package:apumart/widgets/toast.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

class AdminNotificationSettingsPage extends StatefulWidget {
  const AdminNotificationSettingsPage({super.key});

  @override
  State<AdminNotificationSettingsPage> createState() =>
      _AdminNotificationSettingsPageState();
}

class _AdminNotificationSettingsPageState
    extends State<AdminNotificationSettingsPage> {
  final _user = FirebaseAuth.instance.currentUser;
  final _firestore = FirebaseFirestore.instance;

  bool _loading = true;

  // Toggle States
  bool _pushEnabled = true;
  bool _systemAlerts = true;
  bool _sellerAlerts = true;
  bool _orderAlerts = true;

  @override
  void initState() {
    super.initState();
    _loadPreferences();
  }

  Future<void> _loadPreferences() async {
    if (_user == null) return;

    try {
      final doc = await _firestore.collection('users').doc(_user.uid).get();
      final data = doc.data() ?? {};
      final prefs = data['notificationPreferences'] as Map<String, dynamic>? ?? {};

      setState(() {
        _pushEnabled = prefs['push'] ?? true;
        _systemAlerts = prefs['system'] ?? true;
        _sellerAlerts = prefs['seller'] ?? true;
        _orderAlerts = prefs['order'] ?? true;
        _loading = false;
      });
    } catch (e) {
      setState(() => _loading = false);
      debugPrint('Load prefs error: $e');
    }
  }

  Future<void> _savePreference(String key, bool value) async {
    if (_user == null) return;

    // Update local state instantly for a snappy UI
    setState(() {
      switch (key) {
        case 'push': _pushEnabled = value; break;
        case 'system': _systemAlerts = value; break;
        case 'seller': _sellerAlerts = value; break;
        case 'order': _orderAlerts = value; break;
      }
    });

    try {
      await _firestore.collection('users').doc(_user.uid).set({
        'notificationPreferences': {
          'push': _pushEnabled,
          'system': _systemAlerts,
          'seller': _sellerAlerts,
          'order': _orderAlerts,
        }
      }, SetOptions(merge: true));

      if (!mounted) return;
      Toast.showSuccess(
        'Notification settings updated',
        context,
        const Icon(Icons.done, size: 18),
      );
    } catch (e) {
      if (!mounted) return;
      Toast.showError(
        'Could not save settings',
        context,
        const Icon(Icons.error, size: 18),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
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
          'Notifications',
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w600,
            letterSpacing: -0.3,
            color: colors.onSurface,
          ),
        ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(AdminDesign.lg),
              children: [
                // ---------------- MASTER TOGGLE ----------------
                _buildToggleCard(
                  context,
                  title: 'Push Notifications',
                  subtitle: 'Allow APU Mart to send notifications to your device.',
                  icon: Icons.notifications_active_outlined,
                  value: _pushEnabled,
                  onChanged: (v) => _savePreference('push', v),
                ),

                const SizedBox(height: AdminDesign.xl),

                // ---------------- CATEGORIES ----------------
                Text(
                  'Categories',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.3,
                    color: colors.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: AdminDesign.md),

                Container(
                  decoration: AdminDesign.cardDecoration(context),
                  child: Column(
                    children: [
                      _buildListTile(
                        context,
                        title: 'System Alerts',
                        subtitle: 'App updates and admin alerts.',
                        icon: Icons.shield_outlined,
                        value: _systemAlerts && _pushEnabled,
                        enabled: _pushEnabled,
                        onChanged: (v) => _savePreference('system', v),
                      ),
                      const Divider(height: 1, indent: 60),
                      _buildListTile(
                        context,
                        title: 'Seller Applications',
                        subtitle: 'New sellers requesting to join.',
                        icon: Icons.storefront_outlined,
                        value: _sellerAlerts && _pushEnabled,
                        enabled: _pushEnabled,
                        onChanged: (v) => _savePreference('seller', v),
                      ),
                      const Divider(height: 1, indent: 60),
                      _buildListTile(
                        context,
                        title: 'Order Updates',
                        subtitle: 'New orders and cancellations.',
                        icon: Icons.shopping_bag_outlined,
                        value: _orderAlerts && _pushEnabled,
                        enabled: _pushEnabled,
                        onChanged: (v) => _savePreference('order', v),
                      ),
                    ],
                  ),
                ),
              ],
            ),
    );
  }

  // ---------------------------------------------------------
  // HELPERS
  // ---------------------------------------------------------

  Widget _buildToggleCard(
    BuildContext context, {
    required String title,
    required String subtitle,
    required IconData icon,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    final colors = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.all(AdminDesign.lg),
      decoration: AdminDesign.cardDecoration(context),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: colors.primary.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: colors.primary, size: 24),
          ),
          const SizedBox(width: AdminDesign.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: colors.onSurface,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: 12,
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AdminDesign.md),
          CupertinoSwitch(
            value: value,
            activeTrackColor: colors.primary,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }

  Widget _buildListTile(
    BuildContext context, {
    required String title,
    required String subtitle,
    required IconData icon,
    required bool value,
    required bool enabled,
    required ValueChanged<bool> onChanged,
  }) {
    final colors = Theme.of(context).colorScheme;

    return Material(
      color: Colors.transparent,
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AdminDesign.lg,
          vertical: AdminDesign.xs,
        ),
        leading: Icon(
          icon,
          size: 22,
          color: enabled ? colors.onSurfaceVariant : colors.outline,
        ),
        title: Text(
          title,
          style: TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w500,
            color: enabled ? colors.onSurface : colors.outline,
          ),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 2),
          child: Text(
            subtitle,
            style: TextStyle(
              fontSize: 11.5,
              color: enabled ? colors.onSurfaceVariant : colors.outline,
            ),
          ),
        ),
        trailing: CupertinoSwitch(
          value: value,
          activeTrackColor: colors.primary,
          onChanged: enabled ? onChanged : null,
        ),
        onTap: enabled ? () => onChanged(!value) : null,
      ),
    );
  }
}