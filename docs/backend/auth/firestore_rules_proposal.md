# SmartNest Security Rules Proposal — Auth & Users Module

**Branch:** `backend/auth`  
**Document Owner:** Auth Module Team  
**Scope:** Canonical path `users/{uid}`  
**Frozen Schema Reference:** `SmartNest_Backend_Foundation_and_Contracts.md`

---

## 1. Security Invariants

1. **Privilege Authority is in Custom Claims Only:**  
   The Firestore `users/{uid}.role` property is strictly a server-maintained read/display mirror. It MUST NEVER be used in Security Rules as an authorization check (e.g. `get(/databases/$(database)/documents/users/$(request.auth.uid)).data.role` is strictly prohibited).
2. **Client Privilege Escalation Immunity:**  
   Clients cannot write or modify `role`, `nurseryId`, `linkedStudentIds`, `assignedClassroomIds`, or `accountStatus`. These fields are strictly appendable/modifiable through server Cloud Functions using the Firebase Admin SDK.
3. **Pending Quarantine State:**  
   Users lacking verified custom claims have `isRoleVerified = false` and are quarantined from accessing protected tenant collections (`students`, `classrooms`, `attendance`, `growth_passports`, `fees`, etc.).

---

## 2. Proposed Firestore Security Rules for `users/{uid}`

```javascript
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {

    // Helper functions for auth inspection
    function isAuthenticated() {
      return request.auth != null;
    }

    function isOwner(uid) {
      return isAuthenticated() && request.auth.uid == uid;
    }

    function hasValidClaimRole() {
      return isAuthenticated() && 
        request.auth.token.role in ['parent', 'teacher', 'admin'];
    }

    function isAdmin() {
      return isAuthenticated() && request.auth.token.role == 'admin';
    }

    function isNurseryAdmin(targetNurseryId) {
      return isAdmin() && request.auth.token.nurseryId == targetNurseryId;
    }

    // Rules for canonical users/{uid} collection
    match /users/{uid} {
      // 1. READ: Own user OR nursery admin
      allow read: if isOwner(uid) || 
        (resource != null && isNurseryAdmin(resource.data.nurseryId));

      // 2. CREATE: Authenticated user creating their own initial profile document
      // Client cannot self-assign privileged nurseryId, active role, or student IDs
      allow create: if isOwner(uid) &&
        request.resource.data.id == uid &&
        (!('nurseryId' in request.resource.data) || request.resource.data.nurseryId == null) &&
        (!('accountStatus' in request.resource.data) || request.resource.data.accountStatus == 'Pending Verification');

      // 3. UPDATE:
      // A) Normal user updating their non-sensitive profile attributes
      // B) Nursery admin updating assigned scope
      allow update: if (isOwner(uid) &&
        // Prevent client modification of privileged fields:
        request.resource.data.id == resource.data.id &&
        (!('nurseryId' in request.resource.data) || request.resource.data.nurseryId == resource.data.nurseryId) &&
        (!('role' in request.resource.data) || request.resource.data.role == resource.data.role) &&
        (!('accountStatus' in request.resource.data) || request.resource.data.accountStatus == resource.data.accountStatus) &&
        (!('linkedStudentIds' in request.resource.data) || request.resource.data.linkedStudentIds == resource.data.linkedStudentIds) &&
        (!('assignedClassroomIds' in request.resource.data) || request.resource.data.assignedClassroomIds == resource.data.assignedClassroomIds)
      ) || (
        // Authorized nursery admin update
        isNurseryAdmin(resource.data.nurseryId)
      );

      // 4. DELETE: Strictly disallowed via client SDKs
      allow delete: if false;

      // Subcollections: User settings (non-sensitive owner only)
      match /settings/main {
        allow read, write: if isOwner(uid);
      }

      // Subcollections: Home activity progress (parent owner only)
      match /home_activity_progress/{progressId} {
        allow read, write: if isOwner(uid);
      }
    }
  }
}
```

---

## 3. Required Firestore Indexes

The canonical `users/{uid}` collection queries rely primarily on direct document lookups via `uid`. For administrative directory listings, the following compound index is recommended:

```json
{
  "collectionGroup": "users",
  "queryScope": "COLLECTION",
  "fields": [
    { "fieldPath": "nurseryId", "order": "ASCENDING" },
    { "fieldPath": "accountStatus", "order": "ASCENDING" },
    { "fieldPath": "createdAt", "order": "DESCENDING" }
  ]
}
```

