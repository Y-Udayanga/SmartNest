// SPDX-License-Identifier: MIT

import 'dart:async';

import 'package:smartnest/features/about/data/models/support_request_model.dart';
import 'package:smartnest/features/settings/data/models/settings_model.dart';
import 'package:smartnest/features/settings/data/sources/settings_security_ports.dart';

class MemorySettingsStore implements SettingsStorePort {
  final Map<String, SettingsModel> _settings = {};
  final StreamController<Map<String, SettingsModel>> _controller =
      StreamController<Map<String, SettingsModel>>.broadcast();

  @override
  Future<SettingsModel?> getSettings(String uid) async {
    return _settings[uid];
  }

  @override
  Future<void> saveSettings(SettingsModel settings) async {
    _settings[settings.userId] = settings;
    _controller.add(Map.unmodifiable(_settings));
  }

  @override
  Stream<SettingsModel?> watchSettings(String uid) {
    late StreamController<SettingsModel?> scoped;
    scoped = StreamController<SettingsModel?>.broadcast(
      onListen: () {
        if (!scoped.isClosed) scoped.add(_settings[uid]);
      },
    );

    _controller.stream.listen((map) {
      if (!scoped.isClosed) {
        scoped.add(map[uid]);
      }
    });

    return scoped.stream;
  }
}

class MemorySupportStore implements SupportStorePort {
  final Map<String, SupportRequestModel> _requests = {};
  final StreamController<List<SupportRequestModel>> _controller =
      StreamController<List<SupportRequestModel>>.broadcast();

  @override
  Future<void> saveSupportRequest(SupportRequestModel request) async {
    _requests[request.id] = request;
    _emit();
  }

  @override
  Future<SupportRequestModel?> getSupportRequest(String id) async {
    return _requests[id];
  }

  @override
  Future<List<SupportRequestModel>> listSupportRequests({
    required String nurseryId,
    String? ownerUid,
    SupportStatus? status,
  }) async {
    return _requests.values.where((r) {
      if (r.nurseryId != nurseryId) return false;
      if (ownerUid != null && r.ownerUid != ownerUid) return false;
      if (status != null && r.status != status) return false;
      return true;
    }).toList();
  }

  @override
  Stream<List<SupportRequestModel>> watchSupportRequests({
    required String nurseryId,
    String? ownerUid,
  }) {
    late StreamController<List<SupportRequestModel>> scoped;
    scoped = StreamController<List<SupportRequestModel>>.broadcast(
      onListen: () async {
        final initial = await listSupportRequests(
          nurseryId: nurseryId,
          ownerUid: ownerUid,
        );
        if (!scoped.isClosed) scoped.add(initial);
      },
    );

    _controller.stream.listen((_) async {
      if (!scoped.isClosed) {
        final updated = await listSupportRequests(
          nurseryId: nurseryId,
          ownerUid: ownerUid,
        );
        scoped.add(updated);
      }
    });

    return scoped.stream;
  }

  void _emit() {
    _controller.add(List.unmodifiable(_requests.values));
  }
}

