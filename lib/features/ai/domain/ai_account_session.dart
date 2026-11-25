import 'package:flutter/foundation.dart';

import '../../auth/data/models/user_role.dart';
import '../../auth/data/repositories/mock_auth_repository.dart';
import '../data/contracts/ai_callable_contract.dart';
import '../data/models/ai_feature_type.dart';
import 'ai_feature_access.dart';

/// Signed-in person for AI access.
///
/// [trusted] accounts take [role] and [nurseryId] from Firebase ID token
/// claims. A missing or unknown role stays null and is not treated as parent.
class AiAccount {
  final String id;
  final UserRole? role;
  final String fullName;
  final String email;
  final String avatarEmoji;
  final String? nurseryId;
  final bool trusted;

  const AiAccount({
    required this.id,
    required this.role,
    required this.fullName,
    required this.email,
    required this.avatarEmoji,
    required this.nurseryId,
    required this.trusted,
  });

  bool get hasNursery => nurseryId != null && nurseryId!.trim().isNotEmpty;
}

/// Identity used by AI screens and [AIController].
///
/// Production reads [applyTrustedClaims]. Demonstration tests call
/// [useDemonstration], which is the only path that reads [MockAuthRepository].
class AiAccountSession extends ChangeNotifier {
  AiAccountSession._();

  static final AiAccountSession instance = AiAccountSession._();

  AiAccount? _trusted;
  bool _demonstration = false;
  bool _demoListening = false;

  bool get isDemonstration => _demonstration;

  AiAccount? get account => _demonstration ? _demoAccount() : _trusted;

  UserRole? get role => account?.role;

  String? get userId => account?.id;

  String get displayName {
    final name = account?.fullName.trim();
    if (name == null || name.isEmpty) return 'there';
    return name.split(' ').first;
  }

  String get avatarEmoji {
    final emoji = account?.avatarEmoji;
    if (emoji == null || emoji.isEmpty) return '👤';
    return emoji;
  }

  /// Feature visibility. Trusted accounts also need a nursery claim.
  bool allows(AIFeatureType feature) {
    final current = account;
    if (current == null) return false;
    if (current.trusted && !current.hasNursery) return false;
    return AIFeatureAccess.allows(current.role, feature);
  }

  /// Isolated demonstration tests. Production startup does not call this.
  void useDemonstration() {
    _demonstration = true;
    if (!_demoListening) {
      MockAuthRepository.instance.addListener(_onDemoChanged);
      _demoListening = true;
    }
    notifyListeners();
  }

  /// Return to the Firebase claim session and ignore the mock repository.
  void useTrustedSession() {
    _demonstration = false;
    notifyListeners();
  }

  /// Apply role and nursery from a verified ID token. Unknown roles stay null.
  void applyTrustedClaims({
    required String uid,
    required Object? roleClaim,
    required Object? nurseryClaim,
    String displayName = 'SmartNest User',
    String email = '',
  }) {
    final caller = VerifiedAiCaller.fromClaims(
      uid: uid,
      role: roleClaim,
      nurseryId: nurseryClaim,
    );
    if (caller.uid.isEmpty) {
      _trusted = null;
    } else {
      _trusted = AiAccount(
        id: caller.uid,
        role: caller.role,
        fullName: displayName.trim().isEmpty ? 'SmartNest User' : displayName.trim(),
        email: email.trim(),
        avatarEmoji: '👤',
        nurseryId: caller.nurseryId,
        trusted: true,
      );
    }
    if (!_demonstration) notifyListeners();
  }

  void _onDemoChanged() {
    if (_demonstration) notifyListeners();
  }

  AiAccount? _demoAccount() {
    final user = MockAuthRepository.instance.currentUser;
    if (user == null) return null;
    final emoji = user.avatarEmoji.trim();
    return AiAccount(
      id: user.id,
      role: user.role,
      fullName: user.fullName,
      email: user.email,
      avatarEmoji: emoji.isEmpty ? '👤' : emoji,
      nurseryId: null,
      trusted: false,
    );
  }
}
