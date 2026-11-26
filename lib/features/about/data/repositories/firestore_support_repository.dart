// SPDX-License-Identifier: MIT

import 'dart:async';

import 'package:smartnest/features/about/data/models/support_request_model.dart';
import 'package:smartnest/features/communication/data/sources/conversation_security_ports.dart'
    show CallerSessionSource;
import 'package:smartnest/features/settings/data/sources/settings_security_ports.dart';
import 'package:smartnest/features/settings/domain/settings_security.dart';

/// Scoped live repository for customer support tickets persisted at `support_requests/{id}`.
class FirestoreSupportRepository {
  FirestoreSupportRepository({required this.session, required this.store});

  final CallerSessionSource session;
  final SupportStorePort store;

  Future<VerifiedCaller> _requireCaller() async {
    final caller = await session.currentCaller();
    if (caller == null) {
      throw const SupportAccessDenied(
        'unauthenticated',
        'A verified authentication session is required.',
      );
    }
    return caller;
  }

  /// Submits a support request, sanitizing content and enforcing input bounds.
  Future<SupportRequestModel> submitRequest({
    required String subject,
    required String message,
    required SupportCategory category,
    required String userName,
    required String email,
    String? screenshotUrl,
  }) async {
    final caller = await _requireCaller();

    final sanitizedSubject = SupportRequestModel.sanitizeContent(
      subject,
      maxLength: 150,
    );
    final sanitizedMessage = SupportRequestModel.sanitizeContent(
      message,
      maxLength: 2000,
    );

    final now = DateTime.now();
    final requestId =
        'sup_${caller.nurseryId}_${caller.uid}_${now.microsecondsSinceEpoch}';

    final request = SupportRequestModel(
      id: requestId,
      nurseryId: caller.nurseryId,
      userId: caller.uid,
      userName: userName.trim(),
      email: email.trim(),
      category: category,
      subject: sanitizedSubject,
      message: sanitizedMessage,
      screenshotUrl: screenshotUrl,
      status: SupportStatus.submitted,
      deliveryStatus:
          'persisted_no_email_dispatch', // Decoupled external delivery
      createdAt: now,
    );

    SupportSecurityValidator.validateSubmitRequest(
      caller: caller,
      request: request,
    );

    await store.saveSupportRequest(request);
    return request;
  }

  /// Retrieves support requests submitted by the authenticated caller.
  Future<List<SupportRequestModel>> getMyRequests() async {
    final caller = await _requireCaller();
    return store.listSupportRequests(
      nurseryId: caller.nurseryId,
      ownerUid: caller.uid,
    );
  }

  /// Real-time stream of support requests submitted by the authenticated caller.
  Stream<List<SupportRequestModel>> watchMyRequests() async* {
    final caller = await _requireCaller();
    yield* store.watchSupportRequests(
      nurseryId: caller.nurseryId,
      ownerUid: caller.uid,
    );
  }

  /// Retrieves a specific support request, verifying user or nursery admin authorization.
  Future<SupportRequestModel?> getRequestById(String id) async {
    final caller = await _requireCaller();
    final request = await store.getSupportRequest(id);
    if (request == null) return null;

    if (!SupportSecurityValidator.canReadSupportRequest(
      caller: caller,
      request: request,
    )) {
      throw const SupportAccessDenied(
        'permission-denied',
        'You are not authorized to view this support request.',
      );
    }

    return request;
  }
}
