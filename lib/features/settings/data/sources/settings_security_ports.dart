// SPDX-License-Identifier: MIT

import 'package:smartnest/features/about/data/models/support_request_model.dart';
import 'package:smartnest/features/settings/data/models/settings_model.dart';

abstract class SettingsStorePort {
  Future<SettingsModel?> getSettings(String uid);
  Future<void> saveSettings(SettingsModel settings);
  Stream<SettingsModel?> watchSettings(String uid);
}

abstract class SupportStorePort {
  Future<void> saveSupportRequest(SupportRequestModel request);
  Future<SupportRequestModel?> getSupportRequest(String id);
  Future<List<SupportRequestModel>> listSupportRequests({
    required String nurseryId,
    String? ownerUid,
    SupportStatus? status,
  });
  Stream<List<SupportRequestModel>> watchSupportRequests({
    required String nurseryId,
    String? ownerUid,
  });
}

