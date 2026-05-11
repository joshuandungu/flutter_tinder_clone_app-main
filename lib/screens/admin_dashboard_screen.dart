import 'package:flutter/material.dart';
import 'package:flutter_tinder_clone_app/services/api_service.dart';
import 'package:flutter_tinder_clone_app/common/color_constants.dart';

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({Key? key}) : super(key: key);

  @override
  _AdminDashboardScreenState createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text("Admin Management"),
          backgroundColor: ColorConstants.kPrimary,
          bottom: const TabBar(
            tabs: [
              Tab(icon: Icon(Icons.people), text: "Users"),
              Tab(icon: Icon(Icons.category), text: "Categories"),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _buildUserManagement(),
            _buildCategoryManagement(),
          ],
        ),
      ),
    );
  }

  Widget _buildUserManagement() {
    return FutureBuilder<List<dynamic>>(
      future: ApiService.fetchAllUsers(),
      builder: (context, snapshot) {
        if (!snapshot.hasData)
          return const Center(child: CircularProgressIndicator());
        final users = snapshot.data!;
        return ListView.builder(
          itemCount: users.length,
          itemBuilder: (context, index) {
            final user = users[index];
            return ListTile(
              leading: CircleAvatar(
                backgroundImage: (user['images'] != null &&
                        (user['images'] as List).isNotEmpty)
                    ? NetworkImage(user['images'][0])
                    : const AssetImage('assets/images/profile.png')
                        as ImageProvider,
              ),
              title: Text(user['name'] ?? 'No Name'),
              subtitle: Text(
                  "${user['email'] ?? ''} • Status: ${user['status'] ?? 'active'}"),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    icon: Icon(
                      user['status'] == 'suspended'
                          ? Icons.play_circle_outline
                          : Icons.block,
                      color: user['status'] == 'suspended'
                          ? Colors.green
                          : Colors.orange,
                    ),
                    tooltip:
                        user['status'] == 'suspended' ? "Unsuspend" : "Suspend",
                    onPressed: () => _toggleUserStatus(
                        user['_id'], user['status'] ?? 'active'),
                  ),
                  IconButton(
                    icon: const Icon(Icons.delete, color: Colors.red),
                    onPressed: () => _confirmDelete(user['_id'], 'user'),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildCategoryManagement() {
    return Scaffold(
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showCategoryDialog(),
        backgroundColor: ColorConstants.kPrimary,
        child: const Icon(Icons.add),
      ),
      body: FutureBuilder<List<dynamic>>(
        future: ApiService.fetchCategories(),
        builder: (context, snapshot) {
          if (!snapshot.hasData)
            return const Center(child: CircularProgressIndicator());
          final categories = snapshot.data!;
          return ListView.builder(
            itemCount: categories.length,
            itemBuilder: (context, index) {
              final cat = categories[index];
              return ListTile(
                title: Text(cat['name']),
                subtitle: Text("Type: ${cat['type']}"),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.edit, color: Colors.blue),
                      onPressed: () => _showCategoryDialog(category: cat),
                    ),
                    IconButton(
                      icon: const Icon(Icons.delete, color: Colors.grey),
                      onPressed: () => _confirmDelete(cat['_id'], 'category'),
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }

  void _showCategoryDialog({dynamic category}) {
    final nameController =
        TextEditingController(text: category != null ? category['name'] : '');
    final valueController =
        TextEditingController(text: category != null ? category['value'] : '');
    String selectedType = category != null ? category['type'] : 'interest';

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title:
              Text(category == null ? "Add New Category" : "Update Category"),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameController,
                  decoration:
                      const InputDecoration(labelText: "Name (e.g. Hiking)"),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  value: selectedType,
                  decoration: const InputDecoration(labelText: "Type"),
                  items: [
                    'interest',
                    'hobby',
                    'gender',
                    'looking_for',
                    'app_info'
                  ]
                      .map((type) =>
                          DropdownMenuItem(value: type, child: Text(type)))
                      .toList(),
                  onChanged: (val) => setDialogState(() => selectedType = val!),
                ),
                if (selectedType == 'app_info')
                  TextField(
                    controller: valueController,
                    decoration: const InputDecoration(labelText: "Value"),
                  ),
              ],
            ),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text("Cancel")),
            ElevatedButton(
              onPressed: () async {
                final data = {
                  'name': nameController.text,
                  'type': selectedType,
                  'value': valueController.text,
                };
                final success = category == null
                    ? await ApiService.addCategory(data)
                    : await ApiService.updateCategory(category['_id'], data);

                if (success) {
                  if (mounted) {
                    Navigator.pop(context);
                    setState(() {}); // Refresh the list
                  }
                }
              },
              child: Text(category == null ? "Add" : "Update"),
            )
          ],
        ),
      ),
    );
  }

  void _toggleUserStatus(String id, String currentStatus) async {
    String newStatus = currentStatus == 'active' ? 'suspended' : 'active';
    final success = await ApiService.adminUpdateUserStatus(id, newStatus);
    if (success) {
      setState(() {});
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("User account $newStatus successfully.")),
      );
    }
  }

  void _confirmDelete(String id, String type) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text("Delete $type?"),
        content:
            Text("Are you sure you want to permanently delete this $type?"),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("Cancel")),
          TextButton(
              onPressed: () async {
                bool success = false;
                if (type == 'user') {
                  success = await ApiService.adminDeleteUser(id);
                } else {
                  success = await ApiService.deleteCategory(id);
                }

                if (mounted) {
                  Navigator.pop(context);
                  if (success) {
                    setState(() {});
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                          content: Text(
                              "${type[0].toUpperCase()}${type.substring(1)} deleted successfully.")),
                    );
                  } else {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                          content: Text("Action failed. Please try again.")),
                    );
                  }
                }
              },
              child: const Text("Delete", style: TextStyle(color: Colors.red))),
        ],
      ),
    );
  }
}
