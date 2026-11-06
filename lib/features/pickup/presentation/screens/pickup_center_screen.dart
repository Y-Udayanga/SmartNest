// SPDX-License-Identifier: MIT

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/repositories/mock_pickup_repository.dart';
import '../../data/models/pickup_models.dart';
import '../../../auth/data/models/user_model.dart'; // Assuming a mock Auth repository provides currentUser
import '../../../auth/data/repositories/mock_auth_repository.dart'; // placeholder for obtaining current user
import '../widgets/contact_card.dart';
import '../widgets/add_contact_form.dart';

class PickupCenterScreen extends StatefulWidget {
  const PickupCenterScreen({Key? key}) : super(key: key);

  @override
  State<PickupCenterScreen> createState() => _PickupCenterScreenState();
}

class _PickupCenterScreenState extends State<PickupCenterScreen> {
  late UserModel _currentUser;
  String? _selectedChildId;

  @override
  void initState() {
    super.initState();
    // In this mock demo we fetch the current user from a mock auth repo
    _currentUser = MockAuthRepository.instance.currentUser!;
    // Seed the pickup repo with demo data for this user
    MockPickupRepository.instance.seed(_currentUser);
    // Default to first child if any
    if (_currentUser.childIds.isNotEmpty) {
      _selectedChildId = _currentUser.childIds.first;
    }
  }

  @override
  Widget build(BuildContext context) {
    final repo = MockPickupRepository.instance;
    final contacts = _selectedChildId == null
        ? []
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
                    itemBuilder: (context, index) => ContactCard(contact: contacts[index]),
                  ),
          ),
        ],
      ),
      floatingActionButton: _currentUser.role == UserRole.parent
          ? FloatingActionButton.extended(
              onPressed: () async {
                final newContact = await showModalBottomSheet<PickupContactModel>(
                  context: context,
                  isScrollControlled: true,
                  builder: (_) => AddContactForm(
                    childId: _selectedChildId!,
                    createdByUserId: _currentUser.id,
                  ),
                );
                if (newContact != null) {
                  repo.addContact(newContact);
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
              items: _currentUser.childIds
                  .map((id) => DropdownMenuItem(value: id, child: Text('Child $id')))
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
}

