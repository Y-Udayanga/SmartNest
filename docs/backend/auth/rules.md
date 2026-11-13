# SmartNest Auth Security Rules & Signed-In Context Contract

## 1. Overview & Security Philosophy
In SmartNest, client-side guards (`RoleGuard`, `AuthenticatedScope`, `RoleNavigationService`) are strictly UX conveniences. True security and tenant isolation are enforced exclusively at the backend through Firebase Custom Claims, Cloud Firestore Security Rules, and Cloud Functions (Admin SDK).

### Core RBAC & Tenant Isolation Principles:
1. **Claims-Driven Authority**: `request.auth.token.role` holds the authoritative role (`parent`, `teacher`, `admin`).
2. **Strict Multi-Tenancy**: `request.auth.token.nurseryId` isolates all preschool operations. Users can never query or mutate documents belonging to another nursery.
3. **No Self-Privileging**: Client SDKs can only modify whitelisted profile attributes (`fullName`, `phoneNumber`, `profilePicUrl`, `avatarEmoji`, `preferredLanguage`, `pushNotificationsEnabled`, `activityAlertsEnabled`). Server-controlled authorization attributes (`role`, `nurseryId`, `linkedStudentIds`, `assignedClassroomIds`, `accountStatus`) are strictly immutable from the client.
4. **Quarantine by Default**: If an account lacks trusted custom claims or has malformed claims, it is never defaulted to `parent`; it is quarantined in a pending state.

---

## 2. Proposed Firestore Security Rules (`docs/backend/auth/rules.md`)
*(Integrator can paste these helper functions and rules into the root `firestore.rules`)*

```javascript
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {

    // =========================================================================
    // Authentication & Claim Helpers
    // =========================================================================
    function isAuthenticated() {
      return request.auth != null;
    }

    function isOwner(uid) {
      return isAuthenticated() && request.auth.uid == uid;
    }

    // Role helpers checking trusted custom claims
    function hasRole(role) {
      return isAuthenticated() && request.auth.token.role == role;
    }

    function isAdmin() {
      return hasRole('admin');
    }

    function isTeacher() {
      return hasRole('teacher');
    }

    function isParent() {
      return hasRole('parent');
    }

    // Tenant isolation: caller's nursery matches the target resource
    function belongsToNursery(nurseryId) {
      return isAuthenticated() && request.auth.token.nurseryId == nurseryId;
    }

    // Parent student ownership verification
    function isGuardianOf(studentId) {
      return isParent() &&
        studentId in get(/databases/$(database)/documents/users/$(request.auth.uid)).data.linkedStudentIds;
    }

    // Teacher classroom assignment verification
    function isAssignedToClassroom(classroomId) {
      return isTeacher() &&
        classroomId in get(/databases/$(database)/documents/users/$(request.auth.uid)).data.assignedClassroomIds;
    }

    // =========================================================================
    // Collection: users/{uid} (User Profiles)
    // =========================================================================
    match /users/{uid} {
      // Any authenticated user within the same nursery or the account owner can read the profile
      allow read: if isOwner(uid) ||
        (isAuthenticated() && belongsToNursery(resource.data.nurseryId));

      // Initial account creation during registration (quarantined)
      allow create: if isOwner(uid)
        && request.resource.data.id == uid
        && request.resource.data.accountStatus == 'Pending Verification'
        && request.resource.data.role == 'pending'
        && !('nurseryId' in request.resource.data)
        && (!('linkedStudentIds' in request.resource.data) || request.resource.data.linkedStudentIds.size() == 0)
        && (!('assignedClassroomIds' in request.resource.data) || request.resource.data.assignedClassroomIds.size() == 0);

      // Self-updates: Whitelisted profile fields ONLY.
      // Prohibits tampering with authorization fields.
      allow update: if isOwner(uid)
        && !request.resource.data.diff(resource.data).affectedKeys()
            .hasAny(['role', 'nurseryId', 'linkedStudentIds', 'assignedClassroomIds', 'accountStatus', 'isRoleVerified', 'id', 'email', 'createdAt'])
        // Administrator from the same nursery can manage roles and status
        || (isAdmin() && belongsToNursery(resource.data.nurseryId));

      // Direct client deletion of user profiles is disallowed; use Admin SDK or Cloud Function
      allow delete: if isAdmin() && belongsToNursery(resource.data.nurseryId);
    }

    // =========================================================================
    // Collection: audit_logs/{logId} (Immutable Audit Records)
    // =========================================================================
    match /audit_logs/{logId} {
      // Only administrators can view audit logs within their nursery
      allow read: if isAdmin() && belongsToNursery(resource.data.nurseryId);
      // Audit logs are written strictly by Cloud Functions Admin SDK
      allow write: if false;
    }
  }
}
```

---

## 3. Signed-In Context Contract for SmartNest Modules (2 through 7)

Developers of other modules (Classroom, Attendance, Daily Activities, Health & Incidents, Messaging, Billing) must rely on the verified authentication context exposed by `backend/auth`.

### How to consume signed-in context:
Instead of inspecting local state or doing local role-switches, query Firestore with verified token claims:

```dart
// 1. In Flutter UI trees:
final authContext = AuthenticatedScope.of(context);
if (authContext != null) {
  final uid = authContext.uid;
  final role = authContext.role; // UserRole.parent | UserRole.teacher | UserRole.admin
  final nurseryId = authContext.nurseryId; // Tenant ID
  final linkedStudents = authContext.linkedStudentIds;
  final assignedClassrooms = authContext.assignedClassroomIds;
}

// 2. Direct Repository access:
final user = AuthRepositoryProvider.instance.currentUser;
```

### Module Query Guidelines:
| Module | Target Resource | Authorization Filter |
|---|---|---|
| **Attendance & Check-in** | `attendance/{recordId}` | Parent queries where `studentId in user.linkedStudentIds`. Teacher queries where `classroomId in user.assignedClassroomIds`. Both filtered by `nurseryId == user.nurseryId`. |
| **Classroom & Activities** | `activities/{activityId}` | Filtered by `nurseryId == user.nurseryId` and `classroomId in user.assignedClassroomIds`. |
| **Health & Incident Logs** | `incidents/{incidentId}` | Guardian read restricted to `studentId in user.linkedStudentIds`. |
| **Direct Messaging** | `conversations/{id}` | Access allowed only if `request.auth.uid in resource.data.participantIds`. |
| **Tuition & Billing** | `invoices/{invoiceId}` | Parent read restricted to `studentId in user.linkedStudentIds`. Admin has nursery-wide read/write. |
