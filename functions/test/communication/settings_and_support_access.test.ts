import test from "node:test";
import assert from "node:assert/strict";
import {
  validateSettingsWrite,
  submitSupportRequest,
  canReadSupportRequest,
  VerifiedCaller,
} from "../../src/modules/communication/settings_and_support_access.js";

const nurseryId = "nursery_1";

const userA: VerifiedCaller = {
  uid: "user_a",
  role: "parent",
  nurseryId,
};

const userB: VerifiedCaller = {
  uid: "user_b",
  role: "parent",
  nurseryId,
};

const adminA: VerifiedCaller = {
  uid: "admin_a",
  role: "admin",
  nurseryId,
};

test("communication settings and support requests access", async (t) => {
  await t.test("enforces strict user isolation on settings writes", () => {
    // User A attempts to write settings for User B
    assert.throws(
      () => {
        validateSettingsWrite({
          caller: userA,
          targetUid: userB.uid,
          settingsInput: {
            locale: "sinhala",
            themePreference: "dark",
          },
        });
      },
      /PERMISSION_DENIED.*User isolation violation/
    );

    // User A writing own settings succeeds
    const settings = validateSettingsWrite({
      caller: userA,
      targetUid: userA.uid,
      settingsInput: {
        locale: "sinhala",
        themePreference: "dark",
        textScaleFactor: 1.2,
      },
    });

    assert.equal(settings.userId, userA.uid);
    assert.equal(settings.locale, "sinhala");
    assert.equal(settings.themePreference, "dark");
    assert.equal(settings.textScaleFactor, 1.2);
  });

  await t.test("prevents privilege escalation or sensitive account field writes", () => {
    assert.throws(
      () => {
        validateSettingsWrite({
          caller: userA,
          targetUid: userA.uid,
          settingsInput: {
            role: "admin",
          },
        });
      },
      /PERMISSION_DENIED.*privileged account attribute/
    );

    assert.throws(
      () => {
        validateSettingsWrite({
          caller: userA,
          targetUid: userA.uid,
          settingsInput: {
            nurseryId: "nursery_forged",
          },
        });
      },
      /PERMISSION_DENIED.*privileged account attribute/
    );
  });

  await t.test("preserves supported locales and clamps text scale bounds", () => {
    // Tamil locale supported
    const tamilSettings = validateSettingsWrite({
      caller: userA,
      targetUid: userA.uid,
      settingsInput: {
        locale: "tamil",
      },
    });
    assert.equal(tamilSettings.locale, "tamil");

    // Invalid locale falls back to english
    const fallbackSettings = validateSettingsWrite({
      caller: userA,
      targetUid: userA.uid,
      settingsInput: {
        locale: "french",
      },
    });
    assert.equal(fallbackSettings.locale, "english");

    // Extreme textScaleFactor is clamped between 0.8 and 2.0
    const clampedMax = validateSettingsWrite({
      caller: userA,
      targetUid: userA.uid,
      settingsInput: {
        textScaleFactor: 9.9,
      },
    });
    assert.equal(clampedMax.textScaleFactor, 2.0);

    const clampedMin = validateSettingsWrite({
      caller: userA,
      targetUid: userA.uid,
      settingsInput: {
        textScaleFactor: 0.1,
      },
    });
    assert.equal(clampedMin.textScaleFactor, 0.8);
  });

  await t.test("submits support ticket with sanitized inputs and decoupled email", () => {
    const ticket = submitSupportRequest({
      caller: userA,
      input: {
        subject: "Invoice question",
        message: "Need help with fee payment receipt.",
        category: "account",
        userName: "John Doe",
        email: "john@example.com",
      },
    });

    assert.equal(ticket.ownerUid, userA.uid);
    assert.equal(ticket.nurseryId, nurseryId);
    assert.equal(ticket.status, "submitted");
    assert.equal(ticket.deliveryStatus, "persisted_no_email_dispatch");
  });

  await t.test("rejects unsafe input and enforces length limits on support tickets", () => {
    // XSS attempt with script tag
    assert.throws(
      () => {
        submitSupportRequest({
          caller: userA,
          input: {
            subject: "Malicious <script>alert(1)</script>",
            message: "Hello",
            userName: "Hacker",
            email: "h@bad.com",
          },
        });
      },
      /INVALID_ARGUMENT.*Unsafe input detected/
    );

    // Subject over 150 chars
    assert.throws(
      () => {
        submitSupportRequest({
          caller: userA,
          input: {
            subject: "A".repeat(151),
            message: "Valid body",
            userName: "Tester",
            email: "t@test.com",
          },
        });
      },
      /INVALID_ARGUMENT.*subject cannot exceed 150/
    );

    // Message over 2000 chars
    assert.throws(
      () => {
        submitSupportRequest({
          caller: userA,
          input: {
            subject: "Valid subject",
            message: "B".repeat(2001),
            userName: "Tester",
            email: "t@test.com",
          },
        });
      },
      /INVALID_ARGUMENT.*message cannot exceed 2000/
    );
  });

  await t.test("enforces support ticket read isolation", () => {
    const ticket = submitSupportRequest({
      caller: userA,
      input: {
        subject: "Private inquiry",
        message: "Personal details",
        userName: "Alice",
        email: "alice@test.com",
      },
    });

    // Owner can read
    assert.equal(
      canReadSupportRequest({
        caller: userA,
        request: ticket,
      }),
      true
    );

    // Nursery admin can read
    assert.equal(
      canReadSupportRequest({
        caller: adminA,
        request: ticket,
      }),
      true
    );

    // Another parent cannot read
    assert.equal(
      canReadSupportRequest({
        caller: userB,
        request: ticket,
      }),
      false
    );
  });
});

