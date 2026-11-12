// SPDX-License-Identifier: MIT

import 'package:flutter/material.dart';

import '../../data/models/support_request_model.dart';
import '../../data/repositories/firestore_support_repository.dart';
import '../../data/repositories/mock_support_repository.dart';
import '../../../auth/data/models/user_profile_model.dart';
import '../../../auth/data/repositories/mock_auth_repository.dart';

/// Support Center Screen for submitting and tracking support requests.
class SupportCenterScreen extends StatefulWidget {
  final FirestoreSupportRepository? liveRepository;

  const SupportCenterScreen({super.key, this.liveRepository});

  @override
  State<SupportCenterScreen> createState() => _SupportCenterScreenState();
}

class _SupportCenterScreenState extends State<SupportCenterScreen> {
  UserProfileModel? _currentUser;
  bool _isLoading = false;
  String? _errorMessage;
  List<SupportRequestModel> _requests = [];

  final _formKey = GlobalKey<FormState>();
  SupportCategory _category = SupportCategory.technical;
  String _subject = '';
  String _message = '';

  @override
  void initState() {
    super.initState();
    _currentUser = MockAuthRepository.instance.currentUser;
    if (widget.liveRepository != null) {
      _loadLiveRequests();
    } else {
      _loadMockRequests();
    }
  }

  void _loadMockRequests() {
    final list = MockSupportRepository.instance.getAllRequests();
    setState(() => _requests = list);
  }

  Future<void> _loadLiveRequests() async {
    if (widget.liveRepository == null) return;
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final list = await widget.liveRepository!.getMyRequests();
      if (mounted) {
        setState(() {
          _requests = list;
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

  Future<void> _submitTicket() async {
    final form = _formKey.currentState;
    if (form == null || !form.validate()) return;
    form.save();

    final cleanSubject = SupportRequestModel.sanitizeContent(_subject);
    final cleanMessage = SupportRequestModel.sanitizeContent(_message);
    final now = DateTime.now();

    try {
      if (widget.liveRepository != null) {
        await widget.liveRepository!.submitRequest(
          subject: cleanSubject,
          message: cleanMessage,
          category: _category,
          userName: _currentUser?.fullName ?? 'Parent User',
          email: _currentUser?.email ?? 'parent@example.com',
        );
        _loadLiveRequests();
      } else {
        final req = SupportRequestModel(
          id: 'sup_${now.microsecondsSinceEpoch}',
          userId: _currentUser?.id ?? 'caller_user',
          userName: _currentUser?.fullName ?? 'Parent User',
          email: _currentUser?.email ?? 'parent@example.com',
          category: _category,
          subject: cleanSubject,
          message: cleanMessage,
          status: SupportStatus.submitted,
          createdAt: now,
          deliveryStatus: 'persisted_no_email_dispatch',
        );
        MockSupportRepository.instance.submitRequest(req);
        _loadMockRequests();
      }
      form.reset();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Support request submitted for admin review.'),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Submission failed: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Help & Support'),
        leading: const BackButton(),
        actions: [
          if (widget.liveRepository != null)
            IconButton(
              icon: const Icon(Icons.refresh),
              onPressed: _loadLiveRequests,
            ),
        ],
      ),
      body: Column(
        children: [
          _buildDeliveryDisclaimer(),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                _buildSubmitForm(),
                const Divider(height: 32),
                const Text(
                  'My Support Requests',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                _buildRequestsList(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDeliveryDisclaimer() {
    return Container(
      width: double.infinity,
      color: Colors.amber.shade50,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      child: Row(
        children: [
          Icon(
            Icons.mark_email_read_outlined,
            color: Colors.amber.shade900,
            size: 18,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'deliveryStatus: persisted_no_email_dispatch — Requests are securely stored for staff review. No real-world email dispatch is promised.',
              style: TextStyle(
                fontSize: 11,
                color: Colors.amber.shade900,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSubmitForm() {
    return Card(
      elevation: 1,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Submit a Ticket',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<SupportCategory>(
                initialValue: _category,
                decoration: const InputDecoration(
                  labelText: 'Category',
                  border: OutlineInputBorder(),
                ),
                items: SupportCategory.values
                    .map(
                      (cat) => DropdownMenuItem(
                        value: cat,
                        child: Text(cat.name.toUpperCase()),
                      ),
                    )
                    .toList(),
                onChanged: (val) {
                  if (val != null) setState(() => _category = val);
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                decoration: const InputDecoration(
                  labelText: 'Subject (max 150 chars)',
                  border: OutlineInputBorder(),
                ),
                maxLength: 150,
                validator: (val) => (val == null || val.trim().isEmpty)
                    ? 'Please enter a subject'
                    : null,
                onSaved: (val) => _subject = val ?? '',
              ),
              const SizedBox(height: 8),
              TextFormField(
                decoration: const InputDecoration(
                  labelText: 'Message (max 2000 chars)',
                  border: OutlineInputBorder(),
                ),
                maxLines: 4,
                maxLength: 2000,
                validator: (val) => (val == null || val.trim().isEmpty)
                    ? 'Please enter a message'
                    : null,
                onSaved: (val) => _message = val ?? '',
              ),
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: _submitTicket,
                icon: const Icon(Icons.send),
                label: const Text('Submit Request'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRequestsList() {
    if (_isLoading) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(16),
          child: CircularProgressIndicator(),
        ),
      );
    }
    if (_errorMessage != null) {
      return Padding(
        padding: const EdgeInsets.all(16),
        child: Text(
          'Error: $_errorMessage',
          style: const TextStyle(color: Colors.red),
        ),
      );
    }
    if (_requests.isEmpty) {
      return const Padding(
        padding: EdgeInsets.all(16),
        child: Text(
          'No support requests submitted yet.',
          style: TextStyle(color: Colors.grey),
        ),
      );
    }
    return ListView.separated(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: _requests.length,
      separatorBuilder: (_, _) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        final req = _requests[index];
        return Card(
          elevation: 0.5,
          child: ListTile(
            title: Text(
              req.subject,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            subtitle: Text(
              '${req.category.name.toUpperCase()} - ${req.message}',
            ),
            trailing: Chip(
              label: Text(
                req.status.name,
                style: const TextStyle(fontSize: 10),
              ),
              backgroundColor: req.status == SupportStatus.submitted
                  ? Colors.blue.shade100
                  : req.status == SupportStatus.underReview
                  ? Colors.orange.shade100
                  : Colors.grey.shade200,
            ),
          ),
        );
      },
    );
  }
}
