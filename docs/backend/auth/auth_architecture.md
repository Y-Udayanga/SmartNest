# SmartNest Auth Architecture & Firebase Adapter Specification

**Branch:** `backend/auth`  
**Document Owner:** Authentication & Profiles Backend Team  
**Scope:** `lib/features/auth/**` & `functions/src/modules/auth/**`

---

## 1. Overview & Objectives

This document specifies the production Firebase Authentication adapter for SmartNest, replacing direct local mock dependencies with server-authoritative authentication, Firebase Custom Claims verification, and reactive session streaming.

### Key Architectural Principles

1. **Server-Authoritative RBAC via Custom Claims:**  
   Roles (`parent`, `teacher`, `admin`) and tenant scopes (`nurseryId`) are issued **exclusively** by the Firebase Admin SDK inside trusted Cloud Functions.
2. **Display Mirror vs Authority Separation:**  
   The Firestore `users/{uid}.role` property is strictly a display mirror for administrative UI convenience. It has **zero privilege authority**.
3. **Quarantine for Unverified Roles:**  
   If a user is authenticated in Firebase Auth but lacks valid custom claims (e.g. `claims['role'] == null` or contains an unrecognized string), they are **never defaulted to Parent**. Instead, their state is set to `AuthStatus.pendingRole` and all protected screens are blocked, routing them to `PendingRoleScreen`.
4. **Reactivity:**  
   State is exposed via broadcast streams:
   - `authStateStream`: emits explicit `AuthState` transitions.
   - `userProfileStream`: emits synced `UserProfileModel?`.
   - `tokenClaimsStream`: emits decoded custom claims.

---

## 2. Authentication States & Lifecycle

```
[ App Launch ]
      │
      ▼
AuthState.initializing
      │
      ├──> (No session / signed out) ───> AuthState.unauthenticated
      │
      └──> (Firebase user exists)
                  │
                  ▼
          Reload session & fetch token claims (getIdTokenResult(true))
                  │
                  ├──> [Account Disabled / Revoked] ──> AuthState.error / unauthenticated
                  ├──> [Claims Missing / Malformed] ──> AuthState.pendingRole (Quarantine)
                  └──> [Claims Valid ('parent'|'teacher'|'admin')] ──> AuthState.authenticated
```

---

## 3. Error Handling & Exception Mapping

`FirebaseAuthRepository` maps all low-level `FirebaseAuthException` codes to user-friendly, security-conscious `AuthException` objects:

| Firebase Code | User-Facing Message | Resulting State |
|---|---|---|
| `user-not-found`, `wrong-password`, `invalid-credential` | "Invalid email or password. Please verify your credentials." | `AuthStatus.error` |
| `user-disabled` | "This account has been disabled. Please contact your administrator." | `AuthStatus.error` + logout |
| `network-request-failed` | "Network connection failed. Please check your internet connection." | `AuthStatus.error` |
| `email-already-in-use` | "An account with this email address already exists." | `AuthStatus.error` |
| `too-many-requests` | "Too many attempts. Please try again later." | `AuthStatus.error` |

---

## 4. Test Matrix & Verification

Unit and widget tests located in `test/backend/auth/`:
- `firebase_auth_repository_test.dart`: Covers signed-out, missing claims, malformed claims, account-disabled, network failure, session refresh, and streams.
- `role_guard_test.dart`: Verifies that pending/unverified roles are blocked from `ParentMainScaffold`, `TeacherMainScaffold`, and `AdminPlaceholderScreen`.
- `user_role_test.dart`: Validates safe parsing without silent fallback to Parent.

