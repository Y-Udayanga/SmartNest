import 'dart:async';

import 'package:flutter/material.dart';

import '../../data/repositories/admin_student_callable.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/smart_nest_palette.dart';

import '../../../../core/localization/app_strings.dart';
class PendingAccountsPanel extends StatefulWidget {
  const PendingAccountsPanel({super.key, this.call = callAdminRead});
  final Future<Map<String, dynamic>> Function(String, Map<String, Object?>)
  call;
  @override
  State<PendingAccountsPanel> createState() => _PendingAccountsPanelState();
}

class _PendingAccountsPanelState extends State<PendingAccountsPanel> {
  List<Map<String, dynamic>> _accounts = [];
  bool _loading = true;
  String? _error, _approving;
  Timer? _timer;
  int _request = 0;
  @override
  void initState() {
    super.initState();
    _load();
    _timer = Timer.periodic(const Duration(seconds: 30), (_) {
      if (_approving == null && !_loading) _load();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _request++;
    super.dispose();
  }

  Future<void> _load() async {
    final request = ++_request;
    try {
      final rows = <Map<String, dynamic>>[];
      String? cursor;
      do {
        final data = await widget.call('adminListPendingAccounts', {
          'cursor': ?cursor,
        });
        rows.addAll(
          (data['accounts'] as List).map(
            (row) => Map<String, dynamic>.from(row as Map),
          ),
        );
        cursor = data['nextCursor'] as String?;
        if (!mounted || request != _request) return;
      } while (cursor != null);
      setState(() {
        _accounts = rows;
        _loading = false;
        _error = null;
      });
    } catch (error) {
      if (mounted && request == _request) {
        setState(() {
          _loading = false;
          _error = error is AdminStudentWriteException
              ? error.message
              : 'Could not load registrations. Tap refresh to retry.';
        });
      }
    }
  }

  Future<void> _approve(Map<String, dynamic> row) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Approve this account?'),
        content: Text(
          'Grant ${row['role']} access to ${row['fullName']} (${row['email']}) in your nursery.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text('Cancel'.tr()),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text('Approve'.tr()),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() {
      _approving = row['uid'] as String;
      _error = null;
    });
    try {
      await widget.call('adminApproveAccount', {
        'email': row['email'],
        'role': row['role'],
      });
      await _load();
    } catch (error) {
      if (mounted) {
        setState(
          () => _error = error is AdminStudentWriteException
              ? error.message
              : 'Approval failed. Please retry.',
        );
      }
    } finally {
      if (mounted) setState(() => _approving = null);
    }
  }

  @override
  Widget build(BuildContext context) => Card(
    color: context.palette.card,
    elevation: context.palette.isDark ? 0 : 1,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(18),
      side: BorderSide(color: context.palette.border),
    ),
    child: Padding(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.person_add_alt_1_rounded,
                color: AppColors.lavenderDark,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Pending account approvals (${_accounts.length})',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: context.palette.textPrimary,
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Refresh pending approvals',
                onPressed: _loading ? null : _load,
                icon: const Icon(Icons.refresh_rounded),
              ),
            ],
          ),
          Text(
            'New parent and teacher registrations. Updates every 30 seconds.',
            style: TextStyle(color: context.palette.textSecondary, fontSize: 12),
          ),
          const SizedBox(height: 12),
          if (_loading)
            const LinearProgressIndicator()
          else if (_error != null)
            Text(_error!, style: const TextStyle(color: AppColors.error))
          else if (_accounts.isEmpty)
            Text(
              'No accounts are waiting for approval.',
              style: TextStyle(color: context.palette.textSecondary),
            )
          else
            ..._accounts.map(
              (row) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      row['fullName'] as String,
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: context.palette.textPrimary,
                      ),
                    ),
                    Text(
                      '${row['email']} · ${row['role']}',
                      style: TextStyle(color: context.palette.textSecondary),
                    ),
                    const SizedBox(height: 6),
                    FilledButton.icon(
                      key: ValueKey('approve-${row['uid']}'),
                      onPressed: _approving != null
                          ? null
                          : () => _approve(row),
                      icon: const Icon(Icons.verified_user_outlined, size: 16),
                      label: Text(
                        _approving == row['uid']
                            ? 'Approving…'
                            : 'Review and approve',
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    ),
  );
}
