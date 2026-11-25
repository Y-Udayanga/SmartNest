import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../data/repositories/admin_student_callable.dart';

import '../../../../core/localization/app_strings.dart';
class ApproveAccountDialog extends StatefulWidget {
  const ApproveAccountDialog({super.key});

  @override
  State<ApproveAccountDialog> createState() => _ApproveAccountDialogState();
}

class _ApproveAccountDialogState extends State<ApproveAccountDialog> {
  final _email = TextEditingController();
  String _role = 'parent';
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _approve() async {
    if (!_email.text.trim().contains('@')) {
      setState(() => _error = 'Enter the email used to register.');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final result = await callAdminRead('adminApproveAccount', {
        'email': _email.text.trim(),
        'role': _role,
      });
      if (result['success'] != true) {
        throw StateError('Account approval failed.');
      }
      if (!mounted) return;
      final accountId = result['uid'] as String;
      final messenger = ScaffoldMessenger.of(context);
      Navigator.pop(context);
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            'Account approved. Link the parent to a student or assign the teacher to a classroom.',
          ),
          action: SnackBarAction(
            label: 'Copy account ID',
            onPressed: () => Clipboard.setData(ClipboardData(text: accountId)),
          ),
        ),
      );
    } catch (error) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = error is AdminStudentWriteException
              ? error.message
              : 'Could not approve the account. Please retry.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text('Approve registered account'.tr()),
    content: SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            'Verify the person belongs to your preschool before granting access.',
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _email,
            enabled: !_saving,
            keyboardType: TextInputType.emailAddress,
            decoration: const InputDecoration(labelText: 'Registered email'),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: _role,
            decoration: const InputDecoration(labelText: 'Requested role'),
            items: const [
              DropdownMenuItem(value: 'parent', child: Text('Parent')),
              DropdownMenuItem(value: 'teacher', child: Text('Teacher')),
            ],
            onChanged: _saving
                ? null
                : (value) => setState(() => _role = value!),
          ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Text(
                _error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
        ],
      ),
    ),
    actions: [
      TextButton(
        onPressed: _saving ? null : () => Navigator.pop(context),
        child: Text('Cancel'.tr()),
      ),
      FilledButton(
        onPressed: _saving ? null : _approve,
        child: Text(_saving ? 'Approving…' : 'Approve account'),
      ),
    ],
  );
}
