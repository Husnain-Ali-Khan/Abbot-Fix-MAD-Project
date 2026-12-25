import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/service_category.dart';
import '../../services/app_state.dart';
import '../../widgets/common_widgets.dart';

/// Admin adds/edits service categories and activates/deactivates them.
/// A deactivated service disappears from the customer app immediately.
class ServicesManagementScreen extends StatelessWidget {
  const ServicesManagementScreen({super.key});

  void _addServiceDialog(BuildContext context) {
    final nameController = TextEditingController();
    final descriptionController = TextEditingController();
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Add new service'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameController,
              decoration: const InputDecoration(
                labelText: 'Service name',
                hintText: 'e.g. Mechanic',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: descriptionController,
              decoration: const InputDecoration(
                labelText: 'Description',
                hintText: 'e.g. Car and bike repair',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              final name = nameController.text.trim();
              if (name.isEmpty) return;
              context.read<AppState>().addService(
                ServiceCategory(
                  id: name.toLowerCase().replaceAll(' ', '_'),
                  name: name,
                  description: descriptionController.text.trim(),
                ),
              );
              Navigator.of(dialogContext).pop();
            },
            child: const Text('Add Service'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();

    return Scaffold(
      appBar: AppBar(title: const Text('Services')),
      floatingActionButton: FloatingActionButton.extended(
        icon: const Icon(Icons.add),
        label: const Text('Add Service'),
        onPressed: () => _addServiceDialog(context),
      ),
      body: ListView(
        children: [
          const DemoModeBanner(),
          const SizedBox(height: 10),
          for (final service in state.services)
            Card(
              margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: const Color(0xFFE6F2ED),
                  child: Icon(
                    serviceIcon(service.iconName),
                    color: const Color(0xFF0E7C5B),
                  ),
                ),
                title: Text(
                  service.name,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: Text(service.description),
                trailing: Switch(
                  value: service.isActive,
                  activeThumbColor: const Color(0xFF16A34A),
                  onChanged: (_) => state.toggleServiceActive(service.id),
                ),
              ),
            ),
          const SizedBox(height: 90),
        ],
      ),
    );
  }
}
