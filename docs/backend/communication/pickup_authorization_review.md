# Authorized Child Pickup & Offline Release Verification

## Overview

SmartNest decouples in-app pickup contact records from physical child-release verification. App documents serve as authorization manifests and scheduling requests, but **never** act as sole proof of identity or automated release authority. Real child-handover requires mandatory offline in-person verification by nursery staff.

## Schema Contracts

### 1. `pickup_authorizations/{id}`

| Field | Type | Description |
|---|---|---|
| `id` | `String` | Stable ID (`auth_${nurseryId}_${studentId}_${timestamp}`). |
| `nurseryId` | `String` | Server-verified nursery tenant identifier. |
| `studentId` | `String` | Student Auth / record ID. |
| `guardianUid` | `String` | Auth UID of requesting guardian. |
| `fullName` | `String` | Authorized contact full legal name. |
| `relationship` | `String` | Relationship enum (`mother`, `father`, `grandparent`, `guardian`, `familyMember`, `otherApprovedAdult`). |
| `phoneNumber` | `String` | Contact phone number for phone check. |
| `avatarUrl` | `String?` | Optional reference photo for face matching. |
| `startDate` | `Timestamp` | Record creation date. |
| `expiresAt` | `Timestamp?` | Expiration date/time after which contact is automatically invalid. |
| `status` | `String` | `draft`, `pendingReview`, `approved`, `revoked`, `expired` (plus `approvedDemo` for mock compatibility). |
| `reviewedBy` | `String?` | Verified Auth UID of staff member who completed offline review. |
| `reviewedAt` | `Timestamp?` | Timestamp of staff review approval. |
| `reviewNotes` | `String?` | Mandatory offline verification notes (e.g. government ID document, in-person consent check). |
| `revokedAt` | `Timestamp?` | Timestamp when contact was revoked by guardian or staff. |
| `revokedBy` | `String?` | Auth UID of party who executed revocation. |
| `verificationMethod` | `String` | `offline_in_person_id` (explicitly rejecting QR code / simple UI clicks as sole release authority). |
| `updatedAt` | `Timestamp` | Record last updated timestamp. |

### 2. `pickup_requests/{id}`

| Field | Type | Description |
|---|---|---|
| `id` | `String` | Stable request ID (`req_${nurseryId}_${studentId}_${timestamp}`). |
| `nurseryId` | `String` | Verified nursery tenant ID. |
| `studentId` | `String` | Associated child ID. |
| `contactId` | `String` | Reference to an approved, unexpired `pickup_authorizations/{id}`. |
| `guardianUid` | `String` | Verified Auth UID of scheduling guardian. |
| `plannedPickup` | `Timestamp` | Scheduled pickup date and time. |
| `note` | `String?` | Optional schedule context (e.g. "early appointment"). |
| `status` | `String` | `pending`, `reviewed`, `cancelled`, `expired`. |
| `createdAt` | `Timestamp` | Schedule request submission timestamp. |

---

## Authorization & State Rules

1. **Parent Contact Request**: Parents can only submit authorization requests for children linked to their verified Auth UID (`parentLinkedStudents.contains(studentId)`). The contact starts in `pendingReview`. Parents **cannot** self-approve contacts.
2. **Staff Offline Review**: Only authorized staff (assigned classroom teachers or nursery admins) can transition a contact to `approved`. Approval requires non-empty `reviewNotes` and valid government ID / in-person verification.
3. **Expiry Enforcement**: Once `expiresAt` passes, a contact cannot be approved and cannot be used to create new pickup schedule requests.
4. **Guardian Revocation**: A guardian can revoke an authorized contact for their child at any time. Revocation records `revokedAt` and `revokedBy`. Revoked contacts immediately become ineligible for future pickups.
5. **No Solo-QR Child Handover**: A software display, QR code, or screenshot is never accepted by nursery staff as sole release authority without matching government photo ID or pre-verified physical recognition.

