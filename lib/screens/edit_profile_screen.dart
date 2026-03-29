import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/jeevika_providers.dart';
import '../models/jeevika_models.dart';
import '../theme/app_theme.dart';
import '../services/jeevika_firebase_service.dart';

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameController;
  late List<String> _skills;

  @override
  void initState() {
    super.initState();
    final user = Provider.of<JeevikaAuthProvider>(context, listen: false).jeevikaUser;
    _nameController = TextEditingController(text: user?.name ?? '');
    _skills = List<String>.from(user?.skills ?? []);
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  void _saveProfile() async {
    if (_formKey.currentState!.validate()) {
      final authProvider = Provider.of<JeevikaAuthProvider>(context, listen: false);
      final user = authProvider.jeevikaUser;

      if (user != null) {
        final updatedUser = user.copyWith(
          name: _nameController.text,
          skills: _skills,
        );

        await JeevikaFirebaseService.updateJeevikaUser(updatedUser);

        // Reload user data
        await authProvider.loadJeevikaUser(user.userId);

        if (mounted) {
          Navigator.of(context).pop();
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = Provider.of<JeevikaAuthProvider>(context, listen: false).jeevikaUser;
    final isWorker = user?.role == 'worker';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Edit Profile'),
        actions: [
          IconButton(
            onPressed: _saveProfile,
            icon: const Icon(Icons.save),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(labelText: 'Name'),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please enter your name';
                  }
                  return null;
                },
              ),
              if (isWorker)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 24),
                    Text('Skills', style: AppTextStyles.subheading),
                    const SizedBox(height: 16),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: JobCategory.categories.map((skill) {
                        final isSelected = _skills.contains(skill);
                        return ChoiceChip(
                          label: Text(skill),
                          selected: isSelected,
                          onSelected: (selected) {
                            setState(() {
                              if (selected) {
                                _skills.add(skill);
                              } else {
                                _skills.remove(skill);
                              }
                            });
                          },
                        );
                      }).toList(),
                    ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}
