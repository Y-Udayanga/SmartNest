# SmartNest Authentication & Roles Module Handoff Specification

**Branch:** `backend/auth`  
**Author:** Dineth (Auth Backend Specialist)  
**Status:** Completed & Verified  

---

## 1. Module Scope & Deliverables
The `backend/auth` module owns the entire authentication lifecycle, RBAC custom claim provisioning, profile read/write security, and role-guarded navigation for SmartNest.

### Exclusive Module Assets Provided:
1. **Dart / Flutter Layer:**
   - `lib/features/auth/data/models/user_role.dart`: Safe RBAC parser (`tryParse`, strict fallback).
   - `lib/features/auth/data/models/user_profile_model.dart`: Frozen v1 schema mapping, editable field whitelist, and protected field tamper protection (`sanitizeProfileUpdate`).
   - `lib/features/auth/data/models/auth_state.dart`: Explicit states (`initializing`, `unauthenticated`, `authenticating`, `authenticated`, `pendingRole`, `error`).
   - `lib/features/auth/data/repositories/auth_repository.dart`: Injectable repository abstraction and `AuthRepositoryProvider`.
   - `lib/features/auth/data/repositories/firebase_auth_repository.dart`: Production Firebase Auth adapter with claim streams, session refresh, and exception mapping.
   - `lib/features/auth/data/repositories/mock_auth_repository.dart`: Local development mock repository with non-production test accounts.
   - `lib/features/auth/presentation/screens/pending_role_screen.dart`: Quarantine screen blocking unverified users.
   - `lib/features/auth/presentation/widgets/role_guard.dart`: Role-guarded presentation wrapper.
   - `lib/features/auth/presentation/widgets/authenticated_scope.dart`: Descendant context provider.
   - All auth screens migrated: `login_screen.dart`, `splash_screen.dart`, `register_screen.dart`, `forgot_password_screen.dart`, `role_selection_screen.dart`, `user_profile_screen.dart`, `edit_profile_screen.dart`.

2. **Cloud Functions / Admin SDK Layer:**
   - `functions/src/modules/auth/auth_claims.ts`: Role assignment (`assignVerifiedUserRole`), revocation (`revokeUserRole`), root bootstrap (`bootstrapRootAdmin`), and quarantine initialization.
   - `functions/src/modules/auth/bootstrap_admin.ts`: Local Admin SDK CLI script for root admin provisioning.
   - `functions/src/modules/auth/emulator_seed.ts`: Seed script for Firebase Auth & Firestore emulators.

3. **Contracts & Documentation:**
   - `docs/backend/auth/rules.md`: Proposed Firestore security rules for `users/{uid}` and signed-in context contract for Modules 2–7.
   - `docs/backend/auth/auth_architecture.md`: Comprehensive RBAC architecture document.

---

## 2. Integrator Action Items

In accordance with repository boundaries, the following root files have been left untouched for the lead integrator:

### A. Root `firestore.rules`
Incorporate the rule blocks from `docs/backend/auth/rules.md` into your root `firestore.rules`:
- Ensure helper functions `hasRole`, `isAdmin`, `isTeacher`, `isParent`, `belongsToNursery` are placed in the global rules scope.
- Enforce the restricted update rule prohibiting client modification of `role`, `nurseryId`, `linkedStudentIds`, `assignedClassroomIds`, `accountStatus`.

### B. Root `functions/src/index.ts`
Re-export the auth module callables:
```typescript
export * from './modules/auth';
```

### C. Live Firebase Activation in `lib/main.dart`
When deploying in live Firebase mode:
```dart
import 'package:smartnest/features/auth/data/repositories/auth_repository.dart';
import 'package:smartnest/features/auth/data/repositories/firebase_auth_repository.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  // Switch AuthRepositoryProvider to production Firebase adapter:
  AuthRepositoryProvider.setInstance(FirebaseAuthRepository.instance);

  runApp(const SmartNestApp());
}
```

---

## 3. Running with Firebase Emulator Suite

### 1. Launch Firebase Emulators:
```bash
firebase emulators:start --only auth,firestore,functions
```

### 2. Seed Development Users:
Run the emulator seed script to provision Admin, Teacher, Parent, and Pending accounts:
```bash
npx ts-node functions/src/modules/auth/emulator_seed.ts
```

### Pre-configured Seed Credentials:
| Role | Email | Password | Custom Claims | Status |
|---|---|---|---|---|
| **Admin** | `admin@smartnest.demo` | `DemoPassword123!` | `{ role: 'admin', nurseryId: 'nursery_colombo_01', isRootAdmin: true }` | Active |
| **Teacher** | `teacher@smartnest.demo` | `DemoPassword123!` | `{ role: 'teacher', nurseryId: 'nursery_colombo_01', assignedClassroomIds: ['class_explorers_01'] }` | Active |
| **Parent** | `parent@smartnest.demo` | `DemoPassword123!` | `{ role: 'parent', nurseryId: 'nursery_colombo_01', linkedStudentIds: ['student_amaya_01'] }` | Active |
| **Pending** | `pending@smartnest.demo` | `DemoPassword123!` | None (Quarantined) | Pending Verification |

---

## 4. Verification and Test Results
All unit and widget test suites execute cleanly:
- `test/backend/auth/user_role_test.dart`
- `test/backend/auth/role_guard_test.dart`
- `test/backend/auth/firebase_auth_repository_test.dart`
- `test/backend/auth/login_navigation_test.dart`
- `test/backend/auth/registration_approval_test.dart`
- `test/backend/auth/user_profile_security_test.dart`
- `test/backend/auth/password_reset_test.dart`
- `test/backend/auth/role_guard_widget_test.dart`
- `test/backend/auth/auth_integration_test.dart`
- `flutter analyze lib/features/auth test/backend/auth`: **0 issues found**.
