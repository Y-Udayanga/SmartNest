// SPDX-License-Identifier: MIT

import 'package:flutter/material.dart';

import '../../data/models/pickup_models.dart';
import '../../data/repositories/firestore_pickup_repository.dart';
import '../../data/repositories/mock_pickup_repository.dart';
import '../../../auth/data/models/user_profile_model.dart';
import '../../../auth/data/models/user_role.dart';
import '../../../auth/data/repositories/mock_auth_repository.dart';

import '../../../../core/localization/app_strings.dart';
class PickupCenterScreen extends StatefulWidget {
  final FirestorePickupRepository? liveRepository;
  final UserRole? forcedRole;

  const PickupCenterScreen({super.key, this.liveRepository, this.forcedRole});

  @override
  State<PickupCenterScreen> createState() => _PickupCenterScreenState();
}

class _PickupCenterScreenState extends State<PickupCenterScreen> {
  UserProfileModel? _currentUser;
  String? _selectedChildId;
  bool _isLoading = false;
  String? _errorMessage;
  List<PickupContactModel> _liveContacts = [];

  @override
  void initState() {
    super.initState();
    final user = MockAuthRepository.instance.currentUser;
    _currentUser = user;
    if (user != null) {
      MockPickupRepository.instance.seed(user);
      _selectedChildId = user.linkedChildren.firstOrNull ?? 'child_1';
    } else {
      _selectedChildId = 'child_1';
    }

    if (widget.liveRepository != null && _selectedChildId != null) {
      _loadLiveContacts();
    }
  }

  Future<void> _loadLiveContacts() async {
    if (widget.liveRepository == null || _selectedChildId == null) return;
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final records = await widget.liveRepository!.getContactsForChild(
        _selectedChildId!,
      );
      if (mounted) {
        setState(() {
          _liveContacts = records;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = e.toString();
          _isLoading = false;
        });
      }
    }
  }

  UserRole get _effectiveRole =>
      widget.forcedRole ?? _currentUser?.role ?? UserRole.parent;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Authorized Child Pickup'),
        leading: const BackButton(),
        actions: [
          if (widget.liveRepository != null)
            IconButton(
              icon: const Icon(Icons.refresh),
              onPressed: _loadLiveContacts,
            ),
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildOfflineVerificationNotice(),
          _buildHeader(),
          const Divider(height: 1),
          Expanded(child: _buildBody()),
        ],
      ),
      floatingActionButton: _buildFloatingActionButton(),
    );
  }

  Widget _buildOfflineVerificationNotice() {
    return Container(
      width: double.infinity,
      color: Colors.amber.shade100,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      child: Row(
        children: [
          Icon(
            Icons.verified_user_outlined,
            color: Colors.amber.shade900,
            size: 20,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Physical ID Required: Digital records or QR codes do NOT prove identity. Nursery staff verify government-issued photo ID offline at release.',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: Colors.amber.shade900,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    final children = _currentUser?.linkedChildren ?? const <String>['child_1'];
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Row(
        children: [
          const Icon(Icons.child_care, size: 36),
          const SizedBox(width: 12),
          Expanded(
            child: DropdownButton<String>(
              isExpanded: true,
              value: children.contains(_selectedChildId)
                  ? _selectedChildId
                  : children.firstOrNull,
              hint: Text('Select child'.tr()),
              items: children
                  .map(
                    (id) =>
                        DropdownMenuItem(value: id, child: Text('Child $id')),
                  )
                  .toList(),
              onChanged: (val) {
                setState(() {
                  _selectedChildId = val;
                });
                if (widget.liveRepository != null) {
                  _loadLiveContacts();
                }
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBody() {
    if (widget.liveRepository != null) {
      if (_isLoading) {
        return const Center(child: CircularProgressIndicator());
      }
      if (_errorMessage != null) {
        return Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Error loading contacts: $_errorMessage',
                style: const TextStyle(color: Colors.red),
              ),
              const SizedBox(height: 8),
              FilledButton(
                onPressed: _loadLiveContacts,
                child: Text('Retry'.tr()),
              ),
            ],
          ),
        );
      }
      if (_liveContacts.isEmpty) {
        return const Center(
          child: Text('No authorized contacts for this child.'),
        );
      }
      return ListView.builder(
        itemCount: _liveContacts.length,
        itemBuilder: (context, index) {
          final contact = _liveContacts[index];
          return ListTile(
            title: Text(contact.fullName),
            subtitle: Text(
              '${contact.phoneNumber} • ${contact.relationship.name}',
            ),
            trailing: _buildLiveTrailingAction(contact),
          );
        },
      );
    }

    final repo = MockPickupRepository.instance;
    final contacts = _selectedChildId == null
        ? <PickupContactModel>[]
        : repo.getContactsForChild(_selectedChildId!);

    if (contacts.isEmpty) {
      return const Center(
        child: Text('No authorized contacts for this child.'),
      );
    }

    return ListView.builder(
      itemCount: contacts.length,
      itemBuilder: (context, index) {
        final contact = contacts[index];
        return ListTile(
          title: Text(contact.fullName),
          subtitle: Text(contact.phoneNumber),
          trailing: Text(contact.relationship.name),
        );
      },
    );
  }

  Widget? _buildLiveTrailingAction(PickupContactModel contact) {
    if (_effectiveRole == UserRole.parent &&
        contact.status == AuthorizationStatus.approved) {
      return TextButton(
        onPressed: () async {
          await widget.liveRepository!.revokeAuthorization(
            contactId: contact.id,
            reason: 'Revoked by guardian in app',
          );
          _loadLiveContacts();
        },
        child: const Text('Revoke', style: TextStyle(color: Colors.red)),
      );
    }

    if ((_effectiveRole == UserRole.teacher ||
            _effectiveRole == UserRole.admin) &&
        contact.status == AuthorizationStatus.pendingReview) {
      return FilledButton(
        onPressed: () async {
          await widget.liveRepository!.approveAuthorization(
            contactId: contact.id,
            reviewNotes: 'Offline government ID verified at nursery desk',
          );
          _loadLiveContacts();
        },
        child: const Text('Verify & Approve'),
      );
    }

    return Chip(
      label: Text(contact.status.name),
      backgroundColor: contact.status == AuthorizationStatus.approved
          ? Colors.green.shade100
          : contact.status == AuthorizationStatus.revoked
          ? Colors.red.shade100
          : Colors.grey.shade200,
    );
  }

  Widget? _buildFloatingActionButton() {
    if (_effectiveRole != UserRole.parent || _selectedChildId == null) {
      return null;
    }

    return FloatingActionButton.extended(
      onPressed: () async {
        final contact = await _addContact(
          _selectedChildId!,
          _currentUser?.id ?? 'guardian_demo',
        );
        if (contact != null && mounted) {
          if (widget.liveRepository != null) {
            await widget.liveRepository!.requestAuthorization(
              childId: contact.childId,
              fullName: contact.fullName,
              relationship: contact.relationship,
              phoneNumber: contact.phoneNumber,
            );
            _loadLiveContacts();
          } else {
            setState(() => MockPickupRepository.instance.addContact(contact));
          }
        }
      },
      icon: const Icon(Icons.add),
      label: Text('Add Contact'.tr()),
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
        title: Text('Add Pickup Contact'.tr()),
        content: Form(
          key: formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  decoration: InputDecoration(labelText: 'Full name'.tr()),
                  onSaved: (value) => name = value!.trim(),
                  validator: (value) =>
                      value!.trim().isEmpty ? 'Enter a name' : null,
                ),
                TextFormField(
                  decoration: InputDecoration(labelText: 'Phone number'.tr()),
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
            child: Text('Cancel'.tr()),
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
            child: Text('Add Contact'.tr()),
          ),
        ],
      ),
    );
  }
}
