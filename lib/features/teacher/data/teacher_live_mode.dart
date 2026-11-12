import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

bool useLiveTeacherData() {
  const mode = String.fromEnvironment('SMARTNEST_DATA_MODE');
  if (kReleaseMode || mode == 'firebase') return true;
  if (Firebase.apps.isEmpty) return false;
  return mode != 'demo' || FirebaseAuth.instance.currentUser != null;
}
