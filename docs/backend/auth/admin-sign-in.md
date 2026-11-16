# Administrator sign-in

The public sign-in page offers Parent and Teacher choices. These choices never fill credentials or grant access. Every account uses the same email/password form; its verified Firebase custom claims determine the destination.

Firebase project: poetic-nova-514015-q5
Administrator email: admin.smartnest@admin.com
Administrator UID: rqCVNKRsJRNgLNiDIqVYwsL8Ata2
Nursery: SmartNest Preschool (smartnest)

The Firebase account, users profile, nursery document, and role=admin/nurseryId=smartnest claims were provisioned. The account password has been configured and email/password sign-in was verified. For future password changes, run scripts/set-admin-password.ps1 in PowerShell. The script prompts twice with hidden input, checks the exact account identity, and sends the password directly to Firebase over HTTPS. No password is stored in application code.

Runtime startup uses FirebaseAuthRepository. Failed live sign-in cannot fall back to a demo account. Mock repositories remain test fixtures.

The registered SmartNest Web configuration is installed in the ignored lib/firebase_options.dart file. Other checkouts must obtain their own Firebase configuration.

Validation: the final combined login, role selection, recovery, and authentication security suite passed 86 tests. Focused authentication analysis reported no issues. Live email/password sign-in was verified successfully.
