// SPDX-License-Identifier: MIT

import 'package:flutter/material.dart';

import '../../data/repositories/mock_pickup_repository.dart';
import '../../data/models/pickup_models.dart';
import '../../../auth/data/models/user_profile_model.dart';
import '../../../auth/data/models/user_role.dart';
import '../../../auth/data/repositories/mock_auth_repository.dart';

class PickupCenterScreen extends StatefulWidget {
  const PickupCenterScreen({super.key});

  @override
  State<PickupCenterScreen> createState() => _PickupCenterScreenState();
}

class _PickupCenterScreenState extends State<PickupCenterScreen> {
  UserProfileModel? _currentUser;
  String? _selectedChildId;

  @override
  void initState() {
    super.initState();
    // In this mock demo we fetch the current user from a mock auth repo
    final user = MockAuthRepository.instance.currentUser;
    _currentUser = user;
    if (user != null) {
      MockPickupRepository.instance.seed(user);
      _selectedChildId = user.linkedChildren.firstOrNull;
    }
  }

  @override
  Widget build(BuildContext context) {
    final repo = MockPickupRepository.instance;
    final contacts = _selectedChildId == null
        ? <PickupContactModel>[]
        : repo.getContactsForChild(_selectedChildId!);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Authorized Child Pickup'),
        leading: BackButton(),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header with child selector
          _buildHeader(),
          const Divider(),
          // Contact list
          Expanded(
            child: contacts.isEmpty
                ? Center(child: Text('No authorized contacts for this child.'))
                : ListView.builder(
                    itemCount: contacts.length,
                    itemBuilder: (context, index) {
                      final contact = contacts[index];
                      return ListTile(
                        title: Text(contact.fullName),
                        subtitle: Text(contact.phoneNumber),
                        trailing: Text(contact.relationship.name),
                      );
                    },
                  ),
          ),
        ],
      ),
      floatingActionButton:
          _currentUser?.role == UserRole.parent && _selectedChildId != null
          ? FloatingActionButton.extended(
              onPressed: () async {
                final contact = await _addContact(
                  _selectedChildId!,
                  _currentUser!.id,
                );
                if (contact != null && mounted) {
                  setState(() => repo.addContact(contact));
                }
              },
              icon: const Icon(Icons.add),
              label: const Text('Add Contact'),
            )
          : null,
    );
  }

  Widget _buildHeader() {
    // Simple child selector (dropdown) for demo purposes
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Row(
        children: [
          const Icon(Icons.child_care, size: 36),
          const SizedBox(width: 12),
          Expanded(
            child: DropdownButton<String>(
              isExpanded: true,
              value: _selectedChildId,
              hint: const Text('Select child'),
              items: (_currentUser?.linkedChildren ?? const <String>[])
                  .map(
                    (id) =>
                        DropdownMenuItem(value: id, child: Text('Child $id')),
                  )
                  .toList(),
              onChanged: (val) {
                setState(() {
                  _selectedChildId = val;
                });
              },
            ),
          ),
        ],
      ),
    );
  }

  Future<PickupContactModel?> _addContact(String childId, String userId) {
    final formKey = GlobalKey<FormState>();
    var name = '';
    var phone = '';
    var relationship = PickupRelationship.otherApprovedAdult;

    return showDialog<PickupContactModel>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Add Pickup Contact'),
        content: Form(
          key: formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  decoration: const InputDecoration(labelText: 'Full name'),
                  onSaved: (value) => name = value!.trim(),
                  validator: (value) =>
                      value!.trim().isEmpty ? 'Enter a name' : null,
                ),
                TextFormField(
                  decoration: const InputDecoration(labelText: 'Phone number'),
                  keyboardType: TextInputType.phone,
                  onSaved: (value) => phone = value!.trim(),
                  validator: (value) =>
                      value!.trim().isEmpty ? 'Enter a phone number' : null,
                ),
                DropdownButtonFormField<PickupRelationship>(
                  initialValue: relationship,
                  decoration: const InputDecoration(labelText: 'Relationship'),
                  items: PickupRelationship.values
                      .map(
                        (value) => DropdownMenuItem(
                          value: value,
                          child: Text(value.name),
                        ),
                      )
                      .toList(),
                  onChanged: (value) => relationship = value!,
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
            onPressed: () {
              final form = formKey.currentState!;
              if (!form.validate()) return;
              form.save();
              final now = DateTime.now();
              Navigator.pop(
                dialogContext,
                PickupContactModel(
                  id: 'contact_${now.microsecondsSinceEpoch}',
                  childId: childId,
                  fullName: name,
                  relationship: relationship,
                  phoneNumber: phone,
                  startDate: now,
                  createdByUserId: userId,
                ),
              );
            },
            child: const Text('Add Contact'),
          ),
        ],
      ),
    );
  }
}
