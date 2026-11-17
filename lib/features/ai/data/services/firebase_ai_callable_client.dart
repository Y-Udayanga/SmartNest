import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_app_check/firebase_app_check.dart';

import '../contracts/ai_callable_client.dart';

/// Invokes one callable and returns the raw data, or throws a transport error.
typedef AiCallableInvoke = Future<Object?> Function(
  String name,
  Map<String, Object?> body,
);

/// Firebase callable adapter for `generateAi`.
///
/// The default path uses [FirebaseFunctions]. Tests pass [invoke] so they do
/// not need a live project. This class does not read a Gemini key and does not
/// add role, nursery, or child fields to the body.
class FirebaseAiCallableClient implements AiCallableClient {
  final AiCallableInvoke? invoke;
  final bool? readyOverride;
  final Duration timeout;

  const FirebaseAiCallableClient({
    this.invoke,
    this.readyOverride,
    this.timeout = const Duration(seconds: 35),
  });

  @override
  bool get isReady {
    if (readyOverride != null) return readyOverride!;
    if (invoke != null) return true;
    try {
      return Firebase.apps.isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<Map<String, Object?>> call(
    String name,
    Map<String, Object?> body,
  ) async {
    if (invoke == null && !isReady) {
      throw const AiCallableTransportException(AiCallableTransportKind.unbound);
    }
    try {
      final raw = invoke == null
          ? await _callFunction(name, body)
          : await invoke!(name, body);
      return normalizeAiCallableData(raw);
    } on AiCallableTransportException {
      rethrow;
    } on FirebaseException catch (error) {
      throw mapAiCallableTransport(code: error.code, message: error.message);
    } catch (error) {
      throw mapAiCallableTransport(code: 'unknown', message: error.toString());
    }
  }

  Future<Object?> _callFunction(String name, Map<String, Object?> body) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      throw const AiCallableTransportException(
        AiCallableTransportKind.unauthenticated,
      );
    }
    await user.getIdToken();
    try {
      var token = await FirebaseAppCheck.instance.getToken();
      if (token == null || token.split('.').length != 3) {
        token = await FirebaseAppCheck.instance.getToken(true);
      }
      if (token == null || token.split('.').length != 3) {
        throw StateError('Invalid installation attestation');
      }
    } catch (_) {
      throw const AiCallableTransportException(
        AiCallableTransportKind.unavailable,
        message: 'This app installation could not be verified. Reopen the updated app and try again.',
      );
    }
    if (FirebaseAuth.instance.currentUser?.uid != user.uid) {
      throw const AiCallableTransportException(
        AiCallableTransportKind.unauthenticated,
      );
    }
    final callable = FirebaseFunctions.instanceFor(region: 'us-central1')
        .httpsCallable(name, options: HttpsCallableOptions(timeout: timeout));
    final result = await callable.call(body);
    return result.data;
  }
}

/// Turns callable data into the map the gateway parser accepts.
Map<String, Object?> normalizeAiCallableData(Object? data) {
  if (data == null) {
    throw const AiCallableTransportException(
      AiCallableTransportKind.empty,
      message: 'The assistant returned an empty response. Nothing was saved.',
    );
  }
  if (data is! Map) {
    throw const AiCallableTransportException(AiCallableTransportKind.failed);
  }
  final mapped = <String, Object?>{};
  for (final entry in data.entries) {
    final key = entry.key;
    if (key is! String) {
      throw const AiCallableTransportException(AiCallableTransportKind.failed);
    }
    mapped[key] = entry.value;
  }
  if (mapped.isEmpty) {
    throw const AiCallableTransportException(
      AiCallableTransportKind.empty,
      message: 'The assistant returned an empty response. Nothing was saved.',
    );
  }
  final output = mapped['output'];
  final blank = output == null || (output is String && output.trim().isEmpty);
  if (mapped['generationState'] == 'completed' && blank) {
    throw const AiCallableTransportException(
      AiCallableTransportKind.empty,
      message: 'The assistant returned an empty response. Nothing was saved.',
    );
  }
  return mapped;
}
