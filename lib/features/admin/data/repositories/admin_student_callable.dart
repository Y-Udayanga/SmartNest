import 'dart:async';
import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
// The foundation will replace this transport with the shared cloud_functions
// dependency. http is already resolved by the existing Firebase dependencies.
// ignore: depend_on_referenced_packages
import 'package:http/http.dart' as http;

typedef AdminStudentCallable = Future<void> Function(Map<String, Object?> data);

class AdminStudentWriteException implements Exception {
  const AdminStudentWriteException(this.message);

  final String message;
}

/// Uses Firebase's callable wire protocol until the shared SDK is available.
Future<void> callAdminStudentEnrollment(Map<String, Object?> data) async {
  final auth = FirebaseAuth.instance;
  final user = auth.currentUser;
  final token = await user?.getIdToken();
  if (token == null || auth.currentUser?.uid != user?.uid) {
    throw const AdminStudentWriteException('Sign in to manage enrollment.');
  }

  final project = auth.app.options.projectId;
  const region = String.fromEnvironment(
    'SMARTNEST_FUNCTIONS_REGION',
    defaultValue: 'us-central1',
  );
  const emulatorHost = String.fromEnvironment(
    'SMARTNEST_FUNCTIONS_EMULATOR_HOST',
  );
  const emulatorPort = int.fromEnvironment(
    'SMARTNEST_FUNCTIONS_EMULATOR_PORT',
    defaultValue: 5001,
  );
  const callable = 'adminStudentEnrollment';
  if (!RegExp(r'^[a-z0-9-]+$').hasMatch(project) ||
      !RegExp(r'^[a-z0-9-]+$').hasMatch(region)) {
    throw const AdminStudentWriteException('Invalid Functions configuration.');
  }
  final Uri endpoint;
  if (kDebugMode && emulatorHost.isNotEmpty) {
    if (!const {'localhost', '127.0.0.1', '10.0.2.2'}.contains(emulatorHost)) {
      throw const AdminStudentWriteException(
        'Invalid Functions emulator host.',
      );
    }
    endpoint = Uri(
      scheme: 'http',
      host: emulatorHost,
      port: emulatorPort,
      pathSegments: [project, region, callable],
    );
  } else {
    endpoint = Uri.https('$region-$project.cloudfunctions.net', '/$callable');
  }

  final request = http.Request('POST', endpoint)
    ..followRedirects = false
    ..headers.addAll({
      'Authorization': 'Bearer $token',
      'Content-Type': 'application/json',
    })
    ..body = jsonEncode({'data': data});
  final client = http.Client();
  try {
    final response = await client
        .send(request)
        .then(http.Response.fromStream)
        .timeout(const Duration(seconds: 30));
    final payload = jsonDecode(response.body);
    if (payload is Map && payload['error'] is Map) {
      final error = payload['error'] as Map;
      final status = error['status'];
      final message = error['message'];
      if (message is String &&
          const {
            'INVALID_ARGUMENT',
            'FAILED_PRECONDITION',
            'ALREADY_EXISTS',
            'NOT_FOUND',
            'PERMISSION_DENIED',
            'UNAUTHENTICATED',
          }.contains(status)) {
        throw AdminStudentWriteException(message);
      }
    }
    if (response.statusCode != 200 ||
        payload is! Map ||
        payload['result'] is! Map ||
        (payload['result'] as Map)['studentId'] is! String) {
      throw const AdminStudentWriteException(
        'Enrollment service is unavailable.',
      );
    }
  } on TimeoutException {
    throw const AdminStudentWriteException(
      'The enrollment request timed out. Check the student list before retrying.',
    );
  } finally {
    client.close();
  }
}
