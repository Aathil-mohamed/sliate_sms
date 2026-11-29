import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../services/auth_service.dart';
import '../../services/firestore_service.dart';
import '../../core/theme.dart';
import '../../core/constants.dart';
import '../../models/admin_model.dart';

class ManageAdminsScreen extends StatefulWidget {
  const ManageAdminsScreen({super.key});

  @override
  State<ManageAdminsScreen> createState() => _ManageAdminsScreenState();
}

class _ManageAdminsScreenState extends State<ManageAdminsScreen> {
  @override
  void initState() {
    super.initState();
  }

  void _showAddAdminDialog() {
    final nameCtrl = TextEditingController();
    final emailCtrl = TextEditingController();
    final passwordCtrl = TextEditingController();
    String selectedRole = AdminRole.deptAdmin.value;
    String? selectedDept;
    bool obscurePassword = true;
    String? errorMsg;
    bool isCreating = false;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Text(
            'Add Admin',
            style: TextStyle(
                color: SlateTheme.primaryDeepIndigo,
                fontWeight: FontWeight.bold),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Full Name',
                    prefixIcon: Icon(Icons.person),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: emailCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Email',
                    prefixIcon: Icon(Icons.email),
                  ),
                  keyboardType: TextInputType.emailAddress,
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: passwordCtrl,
                  obscureText: obscurePassword,
                  decoration: InputDecoration(
                    labelText: 'Password',
                    prefixIcon: const Icon(Icons.lock),
                    suffixIcon: IconButton(
                      icon: Icon(obscurePassword
                          ? Icons.visibility
                          : Icons.visibility_off),
                      onPressed: () =>
                          setS(() => obscurePassword = !obscurePassword),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: selectedRole,
                  decoration: const InputDecoration(labelText: 'Role'),
                  items: AdminRole.values
                      .map((r) => DropdownMenuItem(
                          value: r.value, child: Text(r.displayName)))
                      .toList(),
                  onChanged: (v) => setS(() {
                    selectedRole = v!;
                    if (selectedRole == AdminRole.superAdmin.value) {
                      selectedDept = null;
                    }
                  }),
                ),
                if (selectedRole == AdminRole.deptAdmin.value) ...[
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: selectedDept,
                    decoration:
                        const InputDecoration(labelText: 'Department'),
                    items: AppDepartment.allNames
                        .map((d) =>
                            DropdownMenuItem(value: d, child: Text(d)))
                        .toList(),
                    onChanged: (v) => setS(() => selectedDept = v),
                  ),
                ],
                if (errorMsg != null) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: SlateTheme.error.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      errorMsg!,
                      style: const TextStyle(color: SlateTheme.error, fontSize: 13),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: isCreating ? null : () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: SlateTheme.primaryDeepIndigo,
              ),
              onPressed: isCreating
                  ? null
                  : () async {
                      if (nameCtrl.text.isEmpty ||
                          emailCtrl.text.isEmpty ||
                          passwordCtrl.text.isEmpty) {
                        setS(() => errorMsg = 'Please fill in all fields.');
                        return;
                      }
                      if (passwordCtrl.text.length < 6) {
                        setS(() => errorMsg = 'Password must be at least 6 characters.');
                        return;
                      }
                      if (selectedRole == AdminRole.deptAdmin.value &&
                          selectedDept == null) {
                        setS(() => errorMsg = 'Please select a department.');
                        return;
                      }
                      setS(() {
                        isCreating = true;
                        errorMsg = null;
                      });
                      try {
                        final auth = Provider.of<AuthService>(
                            context, listen: false);
                        await auth.createAdminAccount(
                          name: nameCtrl.text.trim(),
                          email: emailCtrl.text.trim(),
                          password: passwordCtrl.text,
                          role: selectedRole,
                          department: selectedDept,
                        );
                        if (ctx.mounted) Navigator.pop(ctx);
                      } catch (e) {
                        setS(() {
                          isCreating = false;
                          errorMsg = e.toString().replaceAll('Exception: ', '');
                        });
                      }
                    },
              child: isCreating
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                          color: Colors.white, strokeWidth: 2))
                  : const Text('Add', style: TextStyle(color: Colors.white)),
            ),
          ],
        ),
      ),
    );
  }

  void _showEditAdminDialog(AdminModel admin) {
    final nameCtrl = TextEditingController(text: admin.name);
    final emailCtrl = TextEditingController(text: admin.email);
    String selectedRole = admin.role;
    String? selectedDept = admin.department;
    String? errorMsg;
    bool isSaving = false;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Text(
            'Edit Admin',
            style: TextStyle(
                color: SlateTheme.primaryDeepIndigo,
                fontWeight: FontWeight.bold),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Full Name',
                    prefixIcon: Icon(Icons.person),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: emailCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Email',
                    prefixIcon: Icon(Icons.email),
                  ),
                  keyboardType: TextInputType.emailAddress,
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: selectedRole,
                  decoration: const InputDecoration(labelText: 'Role'),
                  items: AdminRole.values
                      .map((r) => DropdownMenuItem(
                          value: r.value, child: Text(r.displayName)))
                      .toList(),
                  onChanged: (v) => setS(() {
                    selectedRole = v!;
                    if (selectedRole == AdminRole.superAdmin.value) {
                      selectedDept = null;
                    }
                  }),
                ),
                if (selectedRole == AdminRole.deptAdmin.value) ...[
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: selectedDept,
                    decoration:
                        const InputDecoration(labelText: 'Department'),
                    items: AppDepartment.allNames
                        .map((d) =>
                            DropdownMenuItem(value: d, child: Text(d)))
                        .toList(),
                    onChanged: (v) => setS(() => selectedDept = v),
                  ),
                ],
                if (errorMsg != null) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: SlateTheme.error.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      errorMsg!,
                      style: const TextStyle(color: SlateTheme.error, fontSize: 13),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: isSaving ? null : () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: SlateTheme.primaryDeepIndigo,
              ),
              onPressed: isSaving
                  ? null
                  : () async {
                      if (nameCtrl.text.isEmpty || emailCtrl.text.isEmpty) {
                        setS(() => errorMsg = 'Please fill in all fields.');
                        return;
                      }
                      if (selectedRole == AdminRole.deptAdmin.value &&
                          selectedDept == null) {
                        setS(() => errorMsg = 'Please select a department.');
                        return;
                      }
                      setS(() {
                        isSaving = true;
                        errorMsg = null;
                      });
                      try {
                        final fs = Provider.of<FirestoreService>(
                            context, listen: false);
                        
                        final updatedAdmin = AdminModel(
                          id: admin.id,
                          name: nameCtrl.text.trim(),
                          email: emailCtrl.text.trim(),
                          role: selectedRole,
                          department: selectedRole == AdminRole.superAdmin.value ? null : selectedDept,
                          createdAt: admin.createdAt,
                        );
                        await fs.updateAdminProfile(updatedAdmin);
                        if (ctx.mounted) Navigator.pop(ctx);
                      } catch (e) {
                        setS(() {
                          isSaving = false;
                          errorMsg = e.toString().replaceAll('Exception: ', '');
                        });
                      }
                    },
              child: isSaving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                          color: Colors.white, strokeWidth: 2))
                  : const Text('Save', style: TextStyle(color: Colors.white)),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _deleteAdmin(AdminModel admin) async {
    final fs = Provider.of<FirestoreService>(context, listen: false);
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Delete Admin'),
        content: Text('Remove ${admin.name} from admin list?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
                backgroundColor: SlateTheme.error),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirm == true) {
      await fs.deleteAdminProfile(admin.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final fs = Provider.of<FirestoreService>(context, listen: false);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Manage Admins'),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showAddAdminDialog,
        icon: const Icon(Icons.person_add),
        label: const Text('Add Admin'),
      ),
      body: StreamBuilder<List<AdminModel>>(
        stream: fs.getAdminsStream(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }
          final admins = snapshot.data ?? [];
          if (admins.isEmpty) {
            return const Center(
              child: Text('No admins found.\nAdd the first admin.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: SlateTheme.textSecondary)),
            );
          }
          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: admins.length,
            itemBuilder: (_, i) {
              final a = admins[i];
              return Container(
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: SlateTheme.surface,
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: const [
                    BoxShadow(
                        color: SlateTheme.cardShadow,
                        blurRadius: 6,
                        offset: Offset(0, 2)),
                  ],
                ),
                child: ListTile(
                  contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16, vertical: 8),
                  leading: CircleAvatar(
                    backgroundColor: a.isSuperAdmin
                        ? SlateTheme.accentGold
                        : SlateTheme.primaryLighter,
                    child: Icon(
                      a.isSuperAdmin
                          ? Icons.shield
                          : Icons.person,
                      color: a.isSuperAdmin
                          ? SlateTheme.primaryDeepIndigo
                          : SlateTheme.primaryDeepIndigo,
                    ),
                  ),
                  title: Text(a.name,
                      style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          color: SlateTheme.textPrimary)),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(a.email,
                          style: const TextStyle(
                              fontSize: 12,
                              color: SlateTheme.textSecondary)),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          _RoleBadge(label: a.roleDisplayName,
                              isSuperAdmin: a.isSuperAdmin),
                          if (a.department != null) ...[
                            const SizedBox(width: 6),
                            _DeptBadge(dept: a.department!),
                          ],
                        ],
                      ),
                    ],
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.edit_outlined,
                            color: SlateTheme.primaryDeepIndigo),
                        onPressed: () => _showEditAdminDialog(a),
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete_outline,
                            color: SlateTheme.error),
                        onPressed: () => _deleteAdmin(a),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class _RoleBadge extends StatelessWidget {
  final String label;
  final bool isSuperAdmin;
  const _RoleBadge({required this.label, required this.isSuperAdmin});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: isSuperAdmin
            ? SlateTheme.accentLightGold
            : SlateTheme.primaryLighter,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w600,
          color: isSuperAdmin
              ? SlateTheme.accentDarkGold
              : SlateTheme.primaryDeepIndigo,
        ),
      ),
    );
  }
}

class _DeptBadge extends StatelessWidget {
  final String dept;
  const _DeptBadge({required this.dept});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: SlateTheme.successLight,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        dept,
        style: const TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w600,
          color: SlateTheme.success,
        ),
      ),
    );
  }
}
