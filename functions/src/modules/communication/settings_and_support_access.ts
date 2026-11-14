/**
 * Server-side user settings preferences and customer support ticket access control.
 *
 * Persists users/{uid}/settings/main with non-sensitive theme, locale, and notification preferences.
 * Persists support_requests/{id} with verified ownerUid, nurseryId, and sanitized content,
 * ensuring no false promises of external email dispatch.
 */

export interface VerifiedCaller {
  uid: string;
  role: "parent" | "teacher" | "admin";
  nurseryId: string;
}

export type AppLocale = "english" | "sinhala" | "tamil";
export type AppThemePreference = "system" | "light" | "dark";

export interface ScopedSettings {
  userId: string;
  locale: AppLocale;
  themePreference: AppThemePreference;
  notificationPreferences: Record<string, boolean>;
  reducedMotion: boolean;
  textScaleFactor: number;
  updatedAt: string;
}

export type SupportCategory = "account" | "technical" | "feedback" | "other";
export type SupportStatus = "submitted" | "underReview" | "closed";

export interface ScopedSupportRequest {
  id: string;
  nurseryId: string;
  ownerUid: string;
  userName: string;
  email: string;
  category: SupportCategory;
  subject: string;
  message: string;
  screenshotUrl?: string | null;
  status: SupportStatus;
  deliveryStatus: string;
  createdAt: string;
  updatedAt?: string | null;
  resolutionNotes?: string | null;
}

const forbiddenSettingsKeys = [
  "role",
  "nurseryId",
  "linkedStudentIds",
  "assignedClassroomIds",
  "isEmailVerified",
  "status",
];

export function sanitizeSupportContent(
  text: string,
  maxLength = 2000
): string {
  let cleaned = text
    .replace(/<script\b[^<]*(?:(?!<\/script>)<[^<]*)*<\/script>/gi, "")
    .replace(/<iframe\b[^<]*(?:(?!<\/iframe>)<[^<]*)*<\/iframe>/gi, "")
    .replace(/javascript:/gi, "")
    .trim();
  if (cleaned.length > maxLength) {
    cleaned = cleaned.substring(0, maxLength);
  }
  return cleaned;
}

/**
 * Validates and normalizes user settings updates for `users/{uid}/settings/main`.
 * Enforces strict user isolation and rejects privilege escalation attempts.
 */
export function validateSettingsWrite(params: {
  caller: VerifiedCaller;
  targetUid: string;
  settingsInput: Record<string, unknown>;
}): ScopedSettings {
  const { caller, targetUid, settingsInput } = params;

  if (caller.uid !== targetUid) {
    throw new Error(
      "PERMISSION_DENIED: User isolation violation: cannot write settings for another user."
    );
  }

  // Reject privilege escalation or sensitive account field tampering
  for (const forbidden of forbiddenSettingsKeys) {
    if (forbidden in settingsInput) {
      throw new Error(
        `PERMISSION_DENIED: Cannot modify privileged account attribute '${forbidden}' in settings.`
      );
    }
  }

  let locale: AppLocale = "english";
  if (
    settingsInput.locale === "english" ||
    settingsInput.locale === "sinhala" ||
    settingsInput.locale === "tamil"
  ) {
    locale = settingsInput.locale;
  }

  let theme: AppThemePreference = "system";
  if (
    settingsInput.themePreference === "light" ||
    settingsInput.themePreference === "dark" ||
    settingsInput.themePreference === "system"
  ) {
    theme = settingsInput.themePreference;
  }

  const rawScale = settingsInput.textScaleFactor;
  let scale = 1.0;
  if (typeof rawScale === "number" && !isNaN(rawScale)) {
    scale = Math.min(Math.max(rawScale, 0.8), 2.0);
  }

  const notifs: Record<string, boolean> = {
    teacherMessages: true,
    nurseryAnnouncements: true,
    classroomActivities: true,
    events: true,
    feeReminders: true,
    noncriticalUpdates: true,
  };

  if (
    settingsInput.notificationPreferences &&
    typeof settingsInput.notificationPreferences === "object"
  ) {
    const rawNotifs = settingsInput.notificationPreferences as Record<
      string,
      unknown
    >;
    for (const [k, v] of Object.entries(rawNotifs)) {
      if (typeof v === "boolean") {
        notifs[k] = v;
      }
    }
  }

  const now = new Date().toISOString();

  return {
    userId: caller.uid,
    locale,
    themePreference: theme,
    notificationPreferences: notifs,
    reducedMotion: Boolean(settingsInput.reducedMotion),
    textScaleFactor: scale,
    updatedAt: now,
  };
}

/**
 * Validates and constructs an audited support request ticket.
 */
export function submitSupportRequest(params: {
  caller: VerifiedCaller;
  input: {
    subject: string;
    message: string;
    category?: SupportCategory;
    userName: string;
    email: string;
    screenshotUrl?: string | null;
  };
}): ScopedSupportRequest {
  const { caller, input } = params;

  if (!input.subject || input.subject.trim().length === 0) {
    throw new Error("INVALID_ARGUMENT: Support request subject cannot be empty.");
  }

  if (input.subject.length > 150) {
    throw new Error(
      "INVALID_ARGUMENT: Support request subject cannot exceed 150 characters."
    );
  }

  if (!input.message || input.message.trim().length === 0) {
    throw new Error("INVALID_ARGUMENT: Support request message cannot be empty.");
  }

  if (input.message.length > 2000) {
    throw new Error(
      "INVALID_ARGUMENT: Support request message cannot exceed 2000 characters."
    );
  }

  // Reject malicious tags
  if (/<script\b|<iframe\b|javascript:/i.test(`${input.subject} ${input.message}`)) {
    throw new Error(
      "INVALID_ARGUMENT: Unsafe input detected (script or iframe tags)."
    );
  }

  const cleanSubject = sanitizeSupportContent(input.subject, 150);
  const cleanMessage = sanitizeSupportContent(input.message, 2000);
  const now = new Date().toISOString();
  const requestId = `sup_${caller.nurseryId}_${Date.now()}`;

  return {
    id: requestId,
    nurseryId: caller.nurseryId,
    ownerUid: caller.uid,
    userName: input.userName.trim(),
    email: input.email.trim(),
    category: input.category || "other",
    subject: cleanSubject,
    message: cleanMessage,
    screenshotUrl: input.screenshotUrl ?? null,
    status: "submitted",
    deliveryStatus: "persisted_no_email_dispatch", // Decoupled external delivery
    createdAt: now,
  };
}

/**
 * Access check for reading a support request ticket.
 */
export function canReadSupportRequest(params: {
  caller: VerifiedCaller;
  request: ScopedSupportRequest;
}): boolean {
  const { caller, request } = params;

  if (caller.nurseryId !== request.nurseryId) {
    return false;
  }

  if (caller.uid === request.ownerUid) {
    return true;
  }

  if (caller.role === "admin") {
    return true;
  }

  return false;
}

