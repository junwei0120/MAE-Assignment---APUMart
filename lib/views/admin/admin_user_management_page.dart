import 'package:apumart/viewmodels/admin/admin_user_management_viewmodel.dart';
import 'package:apumart/views/admin/widgets/admin_design.dart';
import 'package:apumart/views/admin/widgets/admin_search_bar.dart';
import 'package:apumart/widgets/toast.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

class AdminUserManagementPage extends StatelessWidget {
  const AdminUserManagementPage({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => AdminUserManagementViewModel(),
      child: const _UserManagementView(),
    );
  }
}

class _UserManagementView extends StatelessWidget {
  const _UserManagementView();

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<AdminUserManagementViewModel>();
    final colors = Theme.of(context).colorScheme;
    final isNarrow = MediaQuery.of(context).size.width < 600;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // ----------------------------------------------------------
        // HEADER: Title + Add User Button (inline)
        // ----------------------------------------------------------
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AdminDesign.lg,
            AdminDesign.xl,
            AdminDesign.lg,
            AdminDesign.md,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Manage Users',
                          style: TextStyle(
                            fontSize: isNarrow ? 20 : 24,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.5,
                            color: colors.onSurface,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          isNarrow
                              ? 'Moderate accounts'
                              : 'View, search, and moderate user accounts',
                          style: TextStyle(
                            fontSize: 12,
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AdminDesign.sm),

                  // 👇 + Add User Button
                  FilledButton(
                    onPressed: () => _showCreateUserDialog(context, vm),
                    style: FilledButton.styleFrom(
                      backgroundColor: colors.primary,
                      foregroundColor: colors.onPrimary,
                      padding: EdgeInsets.symmetric(
                        horizontal: isNarrow ? 14 : 20,
                        vertical: 12,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius:
                            BorderRadius.circular(AdminDesign.radiusSm),
                      ),
                      textStyle: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.person_add_alt_1,
                            size: isNarrow ? 16 : 18),
                        if (!isNarrow) ...[
                          const SizedBox(width: 6),
                          const Text('Add User'),
                        ] else ...[
                          const SizedBox(width: 4),
                          const Text('Add'),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AdminDesign.lg),

              AdminSearchBar(
                hint: 'Search by name or email…',
                onChanged: vm.setSearchQuery,
              ),
              const SizedBox(height: AdminDesign.md),
              SizedBox(
                height: 38,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: UserFilter.values.map((f) {
                    final label = switch (f) {
                      UserFilter.all => 'All',
                      UserFilter.buyers => 'Buyers',
                      UserFilter.sellers => 'Sellers',
                      UserFilter.admins => 'Admins',
                    };
                    final selected = vm.filter == f;
                    return Padding(
                      padding: const EdgeInsets.only(right: AdminDesign.sm),
                      child: ChoiceChip(
                        label: Text(label),
                        selected: selected,
                        onSelected: (_) => vm.setFilter(f),
                        labelStyle: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w500,
                          color: selected ? colors.onPrimary : colors.onSurface,
                        ),
                        selectedColor: colors.primary,
                        backgroundColor: colors.surfaceContainerHighest,
                        side: BorderSide(
                          color: colors.outlineVariant.withValues(alpha: 0.5),
                        ),
                        showCheckmark: false,
                      ),
                    );
                  }).toList(),
                ),
              ),
            ],
          ),
        ),

        // ----------------------------------------------------------
        // USER LIST
        // ----------------------------------------------------------
        Expanded(
          child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: vm.watchUsers(),
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return Center(child: Text('Error: ${snapshot.error}'));
              }
              if (!snapshot.hasData) {
                return const Center(child: CircularProgressIndicator());
              }
              final users = vm.applyFilters(snapshot.data!.docs);
              if (users.isEmpty) {
                return const AdminEmptyState(
                  icon: Icons.people_outline,
                  title: 'No users found',
                  subtitle: 'Try changing the filter or search query.',
                );
              }
              return ListView.separated(
                padding: const EdgeInsets.fromLTRB(
                  AdminDesign.lg,
                  AdminDesign.sm,
                  AdminDesign.lg,
                  AdminDesign.xl,
                ),
                itemCount: users.length,
                separatorBuilder: (_, __) =>
                    const SizedBox(height: AdminDesign.sm),
                itemBuilder: (context, i) {
                  final doc = users[i];
                  final data = doc.data();
                  final name = (data['userName'] ?? 'Unknown').toString();
                  final email = (data['email'] ?? '').toString();
                  final isBanned = data['banned'] == true;
                  final roles = (data['roles'] as List?)?.join(', ') ?? '';

                  return Container(
                    padding: const EdgeInsets.all(AdminDesign.md),
                    decoration: AdminDesign.cardDecoration(context),
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 20,
                          backgroundColor:
                              colors.primary.withValues(alpha: 0.12),
                          child: Text(
                            name.isNotEmpty ? name[0].toUpperCase() : '?',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: colors.primary,
                            ),
                          ),
                        ),
                        const SizedBox(width: AdminDesign.md),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                name,
                                style: TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w600,
                                  color: colors.onSurface,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                email,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: colors.onSurfaceVariant,
                                ),
                              ),
                              if (roles.isNotEmpty) ...[
                                const SizedBox(height: 4),
                                Text(
                                  roles.toUpperCase(),
                                  style: TextStyle(
                                    fontSize: 9.5,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 0.5,
                                    color: colors.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: 'Manage',
                          onPressed: () => _showActions(
                            context,
                            vm,
                            doc.id,
                            data,
                            isBanned,
                          ),
                          icon: Icon(
                            Icons.more_vert,
                            size: 20,
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }

  // ============================================================
  // CREATE USER DIALOG
  // ============================================================
  void _showCreateUserDialog(
    BuildContext context,
    AdminUserManagementViewModel vm,
  ) {
    final nameCtrl = TextEditingController();
    final emailCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    final passCtrl = TextEditingController();
    String selectedRole = 'buyer';
    final formKey = GlobalKey<FormState>();
    final colors = Theme.of(context).colorScheme;

    showDialog(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setStateDialog) => AlertDialog(
          backgroundColor: colors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AdminDesign.radiusLg),
          ),
          title: Text(
            'Create New User',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: colors.onSurface,
            ),
          ),
          content: Form(
            key: formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: nameCtrl,
                    decoration: const InputDecoration(labelText: 'Full Name'),
                    validator: (v) =>
                        (v == null || v.trim().isEmpty) ? 'Required' : null,
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: emailCtrl,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(labelText: 'Email'),
                    validator: (v) => (v == null || !v.contains('@'))
                        ? 'Enter a valid email'
                        : null,
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: phoneCtrl,
                    keyboardType: TextInputType.phone,
                    decoration:
                        const InputDecoration(labelText: 'Phone Number'),
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: passCtrl,
                    obscureText: true,
                    decoration: const InputDecoration(
                      labelText: 'Temporary Password',
                    ),
                    validator: (v) =>
                        (v == null || v.length < 6) ? 'Min 6 chars' : null,
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    initialValue: selectedRole,
                    decoration: const InputDecoration(labelText: 'Role'),
                    items: const [
                      DropdownMenuItem(value: 'buyer', child: Text('Buyer')),
                      DropdownMenuItem(value: 'seller', child: Text('Seller')),
                      DropdownMenuItem(value: 'admin', child: Text('Admin')),
                    ],
                    onChanged: (v) {
                      if (v != null) {
                        setStateDialog(() => selectedRole = v);
                      }
                    },
                  ),
                ],
              ),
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

                final outcome = await vm.createUser(
                  email: emailCtrl.text,
                  password: passCtrl.text,
                  userName: nameCtrl.text,
                  phone: phoneCtrl.text,
                  roles: [selectedRole],
                );

                if (!context.mounted) return;
                if (outcome.ok) {
                  Toast.showSuccess(
                    'User created',
                    context,
                    const Icon(Icons.done),
                  );
                } else {
                  Toast.showError(
                    outcome.error ?? 'Failed',
                    context,
                    const Icon(Icons.error),
                  );
                }
              },
              child: const Text('Create'),
            ),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // ACTIONS BOTTOM SHEET (Edit / Ban / Delete)
  // ============================================================
  void _showActions(
    BuildContext context,
    AdminUserManagementViewModel vm,
    String uid,
    Map<String, dynamic> data,
    bool isBanned,
  ) {
    final colors = Theme.of(context).colorScheme;

    showModalBottomSheet(
      context: context,
      backgroundColor: colors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              margin: const EdgeInsets.only(top: AdminDesign.md),
              decoration: BoxDecoration(
                color: colors.outlineVariant,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: AdminDesign.md),
            ListTile(
              leading: Icon(Icons.edit_outlined, color: colors.primary),
              title: Text(
                'Edit User',
                style: TextStyle(color: colors.onSurface),
              ),
              onTap: () {
                Navigator.pop(sheetContext);
                _showEditDialog(context, vm, uid, data);
              },
            ),
            ListTile(
              leading: Icon(
                isBanned ? Icons.check_circle : Icons.block,
                color: isBanned ? Colors.green : Colors.orange,
              ),
              title: Text(
                isBanned ? 'Un-ban user' : 'Ban user',
                style: TextStyle(color: colors.onSurface),
              ),
              onTap: () async {
                Navigator.pop(sheetContext);
                final outcome = await vm.setBanned(uid, banned: !isBanned);
                if (!context.mounted) return;
                if (outcome.ok) {
                  Toast.showSuccess(
                    isBanned ? 'User un-banned' : 'User banned',
                    context,
                    const Icon(Icons.done),
                  );
                } else {
                  Toast.showError(
                    outcome.error ?? 'Failed',
                    context,
                    const Icon(Icons.error),
                  );
                }
              },
            ),
            ListTile(
              leading: const Icon(Icons.delete_outline, color: Colors.red),
              title: const Text(
                'Delete User',
                style: TextStyle(color: Colors.red),
              ),
              onTap: () {
                Navigator.pop(sheetContext);
                _confirmDelete(context, vm, uid);
              },
            ),
            const SizedBox(height: AdminDesign.sm),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // EDIT USER DIALOG
  // ============================================================
  void _showEditDialog(
    BuildContext context,
    AdminUserManagementViewModel vm,
    String uid,
    Map<String, dynamic> data,
  ) {
    final nameCtrl =
        TextEditingController(text: data['userName']?.toString() ?? '');
    final phoneCtrl =
        TextEditingController(text: data['phone']?.toString() ?? '');
    final emailCtrl =
        TextEditingController(text: data['email']?.toString() ?? '');
    final passwordCtrl = TextEditingController();
    final originalEmail = data['email']?.toString() ?? '';

    final formKey = GlobalKey<FormState>();
    final colors = Theme.of(context).colorScheme;

    showDialog(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setStateDialog) {
          final emailChanged = emailCtrl.text.trim().toLowerCase() !=
              originalEmail.trim().toLowerCase();

          return AlertDialog(
            backgroundColor: colors.surface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AdminDesign.radiusLg),
            ),
            title: Text(
              'Edit User',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: colors.onSurface,
              ),
            ),
            content: Form(
              key: formKey,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextFormField(
                      controller: nameCtrl,
                      decoration: const InputDecoration(labelText: 'Full Name'),
                      validator: (v) => (v == null || v.trim().isEmpty)
                          ? 'Enter a name'
                          : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: emailCtrl,
                      keyboardType: TextInputType.emailAddress,
                      onChanged: (_) => setStateDialog(() {}),
                      decoration: const InputDecoration(
                        labelText: 'Email Address',
                        helperText:
                            'Changing this updates the user\'s login email.',
                      ),
                      validator: (v) => (v == null || !v.contains('@'))
                          ? 'Enter a valid email'
                          : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: phoneCtrl,
                      keyboardType: TextInputType.phone,
                      decoration: const InputDecoration(
                        labelText: 'Phone Number',
                      ),
                    ),
                    if (emailChanged) ...[
                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.orange.withValues(alpha: 0.10),
                          borderRadius:
                              BorderRadius.circular(AdminDesign.radiusSm),
                          border: Border.all(
                            color: Colors.orange.withValues(alpha: 0.3),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: const [
                                Icon(
                                  Icons.warning_amber_rounded,
                                  color: Colors.orange,
                                  size: 18,
                                ),
                                SizedBox(width: 6),
                                Text(
                                  'Email change requires password',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.orange,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Firebase requires the user\'s current '
                              'password to change their email.',
                              style: TextStyle(
                                fontSize: 11.5,
                                color: colors.onSurfaceVariant,
                              ),
                            ),
                            const SizedBox(height: 10),
                            TextFormField(
                              controller: passwordCtrl,
                              obscureText: true,
                              decoration: const InputDecoration(
                                labelText: 'Current Password',
                                isDense: true,
                              ),
                              validator: (v) => (v == null || v.isEmpty)
                                  ? 'Password required'
                                  : null,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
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

                  final outcome = await vm.updateUser(
                    uid: uid,
                    userName: nameCtrl.text,
                    phone: phoneCtrl.text,
                    newEmail: emailCtrl.text,
                    currentEmail: originalEmail,
                    currentPassword:
                        passwordCtrl.text.isEmpty ? null : passwordCtrl.text,
                  );

                  if (!context.mounted) return;
                  if (outcome.ok) {
                    Toast.showSuccess(
                      emailChanged
                          ? 'User updated. Verification email sent.'
                          : 'User updated',
                      context,
                      const Icon(Icons.done),
                    );
                  } else {
                    Toast.showError(
                      outcome.error ?? 'Failed',
                      context,
                      const Icon(Icons.error),
                    );
                  }
                },
                child: const Text('Save'),
              ),
            ],
          );
        },
      ),
    );
  }

  // ============================================================
  // DELETE CONFIRMATION
  // ============================================================
  void _confirmDelete(
    BuildContext context,
    AdminUserManagementViewModel vm,
    String uid,
  ) {
    final colors = Theme.of(context).colorScheme;

    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: colors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AdminDesign.radiusLg),
        ),
        title: Text(
          'Delete User?',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: colors.onSurface,
          ),
        ),
        content: Text(
          'This will permanently remove the user\'s data from Firestore. '
          'Note: This does not delete their login credentials.',
          style: TextStyle(color: colors.onSurfaceVariant),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () async {
              Navigator.pop(dialogContext);
              final outcome = await vm.deleteUser(uid);
              if (!context.mounted) return;
              if (outcome.ok) {
                Toast.showSuccess(
                  'User deleted',
                  context,
                  const Icon(Icons.done),
                );
              } else {
                Toast.showError(
                  outcome.error ?? 'Failed',
                  context,
                  const Icon(Icons.error),
                );
              }
            },
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }
}