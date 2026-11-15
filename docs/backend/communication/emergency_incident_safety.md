# Emergency Incident Records & Safety States

## Overview

SmartNest maintains controlled nursery incident records (`emergency_alerts/{id}`) with unambiguous safety states, append-only immutable audit logging, and strict role/classroom access control.

## Schema Contract: `emergency_alerts/{id}`

| Field | Type | Description |
|---|---|---|
| `id` | `String` | Stable document ID (`alert_${nurseryId}_${timestamp}` or Firestore auto ID). |
| `nurseryId` | `String` | Server-validated nursery tenant identifier. |
| `title` | `String` | Incident headline / drill summary. |
| `description` | `String` | Detailed situation description and instructions. |
| `category` | `String` | `medical`, `fireEvacuation`, `severeWeather`, `securityConcern`, `generalSafety`. |
| `severity` | `String` | `low`, `medium`, `high`, `critical`. |
| `audience` | `String` | `allParents`, `allTeachers`, `classroomParents`, `classroomTeachers`, `everyone`. |
| `classroomId` | `String?` | Optional affected classroom. Mandatory when audience is classroom-specific. |
| `status` | `String` | `draft`, `active`, `resolved`, `cancelled` (plus `activeDemo`, `resolvedDemo`, `cancelledDemo` for local mock compatibility). |
| `importance` | `String` | `normal`, `important`. |
| `createdAt` | `Timestamp` | Creation timestamp. |
| `updatedAt` | `Timestamp` | Latest state transition timestamp. |
| `eventTimestamp` | `Timestamp` | When the incident or drill occurs. |
| `createdByUserId` | `String` | Verified Auth UID of the author. Cannot be forged. |
| `safetyInstructions`| `String?` | Emergency steps and evacuation routes. |
| `isSimulated` | `Boolean` | Flag indicating simulated/drill incident (`true` in dev/staging). |
| `dispatchStatus` | `String` | Decoupled dispatch state: `simulated_no_dispatch` (never falsely claims external push). |
| `resolvedAt` | `Timestamp?` | Timestamp of formal incident resolution. |
| `resolutionNote` | `String?` | Mandatory resolution report entered by authorized staff. |
| `auditTrail` | `List<Map>` | Append-only list of state transitions (`action`, `actorUid`, `actorRole`, `timestamp`, `note`). |

---

## State Transitions & Role Authorization

```mermaid
stateDiagram-v2
    [*] --> Draft: Create (Admin or Assigned Teacher)
    Draft --> Active: Activate (Admin or Assigned Teacher)
    Active --> Resolved: Resolve (Admin or Assigned Teacher with Resolution Note)
    Draft --> Cancelled: Cancel (Admin or Assigned Teacher)
    Active --> Cancelled: Cancel (Admin or Assigned Teacher)
    Resolved --> [*]
    Cancelled --> [*]
```

### Access Matrix

| Role | Create Draft | Activate Alert | Resolve Alert | Cancel Alert | View Scope |
|---|---|---|---|---|---|
| **Admin** | Any in nursery | Any in nursery | Any in nursery (with notes) | Any in nursery | All incidents in nursery |
| **Teacher** | Assigned classroom only | Assigned classroom only | Assigned classroom only (with notes) | Assigned classroom only | Own drafts, general nursery incidents, and assigned classroom incidents |
| **Parent** | **DENIED** | **DENIED** | **DENIED** | **DENIED** | Non-draft incidents for `everyone`, `allParents`, or child's enrolled classroom |

---

## Audit Trail Immutability

Every mutation (`create`, `activate`, `resolve`, `cancel`) records an entry in `auditTrail`:
- `action`: `created` | `activated` | `resolved` | `cancelled`
- `actorUid`: caller's verified Auth UID
- `actorRole`: caller's verified token role
- `timestamp`: server-verified timestamp
- `note`: optional context or mandatory resolution explanation

Client updates cannot delete, modify, or reorder previous audit entries. The validator enforces strict prefix matching on all updates.

---

## Simulation Decoupling & Dev UI Policy

Requirement 3 requires unambiguous distinction between real dispatches and drills:
1. `isSimulated: true` indicates a test/drill event.
2. The UI renders `SimulatedAlertBanner` to clearly mark simulated records.
3. External dispatches (SMS/cellular/push) are marked `dispatchStatus: 'simulated_no_dispatch'`. Creating an alert record never claims external delivery without actual delivery channel confirmation.

