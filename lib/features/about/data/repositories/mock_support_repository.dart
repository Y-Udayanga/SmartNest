// SPDX-License-Identifier: MIT

import 'dart:async';
import 'package:flutter/foundation.dart';

import '../models/support_request_model.dart';
import '../../../auth/data/models/user_profile_model.dart';

class MockSupportRepository {
  MockSupportRepository._privateConstructor();
  static final MockSupportRepository instance = MockSupportRepository._privateConstructor();

  final List<SupportRequestModel> _requests = [];
  final ValueNotifier<List<SupportRequestModel>> notifier = ValueNotifier([]);

  // Seed optional – start empty
  void seed(UserProfileModel user) {
    // No pre‑loaded requests for demo; just ensure notifier is set.
    _notify();
  }

  List<SupportRequestModel> getAllRequests() => List.unmodifiable(_requests);

  void submitRequest(SupportRequestModel request) {
    _requests.add(request);
    _notify();
  }

  void updateStatus(String id, SupportStatus newStatus) {
    final idx = _requests.indexWhere((r) => r.id == id);
    if (idx != -1) {
      _requests[idx] = _requests[idx].copyWith(status: newStatus);
      _notify();
    }
  }

  void _notify() => notifier.value = List.unmodifiable(_requests);
}

