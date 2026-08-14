import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../services/firestore_service.dart';
import '../../services/auth_service.dart';
import '../../core/theme.dart';
import '../../models/id_card_template_model.dart';

class IdTemplateScreen extends StatefulWidget {
  const IdTemplateScreen({super.key});

  @override
  State<IdTemplateScreen> createState() => _IdTemplateScreenState();
}

class _IdTemplateScreenState extends State<IdTemplateScreen> {
  List<IdCardTemplate> _templates = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadTemplates();
  }

  Future<void> _loadTemplates() async {
    setState(() => _isLoading = true);
    final fs = Provider.of<FirestoreService>(context, listen: false);
    _templates = await fs.getIdCardTemplates();
    setState(() => _isLoading = false);
  }

  void _showAddTemplateDialog() {
    final nameCtrl = TextEditingController();
    String selectedColor = '#2D2680';

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Text('Create ID Template'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(labelText: 'Template Name'),
              ),
              const SizedBox(height: 16),
              const Text('Select Primary Color:', style: TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _colorPickerItem('#2D2680', selectedColor, (val) => setS(() => selectedColor = val)),
                  _colorPickerItem('#F5A623', selectedColor, (val) => setS(() => selectedColor = val)),
                  _colorPickerItem('#27AE60', selectedColor, (val) => setS(() => selectedColor = val)),
                  _colorPickerItem('#E74C3C', selectedColor, (val) => setS(() => selectedColor = val)),
                  _colorPickerItem('#8E44AD', selectedColor, (val) => setS(() => selectedColor = val)),
                ],
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                if (nameCtrl.text.isEmpty) return;
                final fs = Provider.of<FirestoreService>(context, listen: false);
                final auth = Provider.of<AuthService>(context, listen: false);
                final template = IdCardTemplate(
                  id: '',
                  name: nameCtrl.text.trim(),
                  primaryColor: selectedColor,
                  createdBy: auth.currentUser?.uid ?? '',
                  createdAt: DateTime.now(),
                );
                await fs.createIdCardTemplate(template);
                if (context.mounted) Navigator.pop(ctx);
                _loadTemplates();
              },
              child: const Text('Create'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _colorPickerItem(String hex, String selected, ValueChanged<String> onTap) {
    final isSelected = hex == selected;
    return GestureDetector(
      onTap: () => onTap(hex),
      child: Container(
        width: 32,
        height: 32,
        decoration: BoxDecoration(
          color: Color(int.parse(hex.replaceFirst('#', '0xFF'))),
          shape: BoxShape.circle,
          border: isSelected ? Border.all(color: Colors.black, width: 2.5) : null,
        ),
      ),
    );
  }

  Future<void> _deleteTemplate(String id) async {
    await Provider.of<FirestoreService>(context, listen: false).deleteIdCardTemplate(id);
    _loadTemplates();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('ID Templates')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showAddTemplateDialog,
        icon: const Icon(Icons.add),
        label: const Text('Create Template'),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _templates.isEmpty
              ? const Center(child: Text('No custom templates found.\nCreate one to get started.', textAlign: TextAlign.center))
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: _templates.length,
                  itemBuilder: (_, i) {
                    final t = _templates[i];
                    final colorVal = Color(int.parse(t.primaryColor.replaceFirst('#', '0xFF')));
                    return Card(
                      child: ListTile(
                        leading: CircleAvatar(backgroundColor: colorVal),
                        title: Text(t.name),
                        subtitle: Text('Primary: ${t.primaryColor}'),
                        trailing: IconButton(
                          icon: const Icon(Icons.delete_outline, color: SlateTheme.error),
                          onPressed: () => _deleteTemplate(t.id),
                        ),
                      ),
                    );
                  },
                ),
    );
  }
}
