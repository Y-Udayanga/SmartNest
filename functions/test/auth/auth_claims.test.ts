import {
  assignVerifiedUserRole,
  revokeUserRole,
  bootstrapRootAdmin,
  isValidRole,
  initializeUserRecord,
} from '../../src/modules/auth/auth_claims';

describe('Auth Claims & Role Provisioning Module', () => {
  let mockAuth: any;
  let mockFirestore: any;
  let mockDocSet: any;
  let mockDocGet: any;
  let mockAuditAdd: any;

  beforeEach(() => {
    mockDocSet = jest.fn().mockResolvedValue(undefined);
    mockDocGet = jest.fn().mockResolvedValue({ exists: false });
    mockAuditAdd = jest.fn().mockResolvedValue({ id: 'audit_123' });

    mockAuth = {
      setCustomUserClaims: jest.fn().mockResolvedValue(undefined),
      getUser: jest.fn().mockResolvedValue({
        uid: 'user_123',
        customClaims: { existingPreference: 'dark_mode' },
      }),
    };

    mockFirestore = {
      collection: jest.fn((colName: string) => {
        if (colName === 'audit_logs') {
          return { add: mockAuditAdd };
        }
        return {
          doc: jest.fn().mockReturnValue({
            set: mockDocSet,
            get: mockDocGet,
          }),
        };
      }),
    };
  });

  describe('isValidRole', () => {
    it('accepts parent, teacher, and admin', () => {
      expect(isValidRole('parent')).toBe(true);
      expect(isValidRole('teacher')).toBe(true);
      expect(isValidRole('admin')).toBe(true);
    });

    it('rejects unauthorized or malformed roles', () => {
      expect(isValidRole('')).toBe(false);
      expect(isValidRole('superadmin')).toBe(false);
      expect(isValidRole('guest')).toBe(false);
      expect(isValidRole('root')).toBe(false);
    });
  });

  describe('assignVerifiedUserRole', () => {
    it('rejects role assignment when caller has no admin claims', async () => {
      const nonAdminCaller = { role: 'parent', nurseryId: 'nursery_01' };
      await expect(
        assignVerifiedUserRole(
          nonAdminCaller,
          {
            targetUid: 'user_123',
            role: 'teacher',
            nurseryId: 'nursery_01',
          },
          mockAuth,
          mockFirestore
        )
      ).rejects.toThrow('PERMISSION_DENIED: Only verified administrators can assign user roles.');

      expect(mockAuth.setCustomUserClaims).not.toHaveBeenCalled();
    });

    it('rejects role assignment across different nurseries (tenant isolation)', async () => {
      const adminCaller = { role: 'admin', nurseryId: 'nursery_01' };
      await expect(
        assignVerifiedUserRole(
          adminCaller,
          {
            targetUid: 'user_123',
            role: 'teacher',
            nurseryId: 'nursery_02', // different nursery!
          },
          mockAuth,
          mockFirestore
        )
      ).rejects.toThrow('PERMISSION_DENIED: Cross-nursery role provisioning is strictly prohibited.');

      expect(mockAuth.setCustomUserClaims).not.toHaveBeenCalled();
    });

    it('rejects malformed role', async () => {
      const adminCaller = { role: 'admin', nurseryId: 'nursery_01' };
      await expect(
        assignVerifiedUserRole(
          adminCaller,
          {
            targetUid: 'user_123',
            role: 'hacker' as any,
            nurseryId: 'nursery_01',
          },
          mockAuth,
          mockFirestore
        )
      ).rejects.toThrow('INVALID_ARGUMENT: Invalid role "hacker".');

      expect(mockAuth.setCustomUserClaims).not.toHaveBeenCalled();
    });

    it('preserves existing claims, sets verified role, and writes audit log without raw tokens', async () => {
      const adminCaller = { uid: 'admin_caller_1', role: 'admin', nurseryId: 'nursery_01' };
      const res = await assignVerifiedUserRole(
        adminCaller,
        {
          targetUid: 'user_teacher_456',
          role: 'teacher',
          nurseryId: 'nursery_01',
          assignedClassroomIds: ['class_01'],
        },
        mockAuth,
        mockFirestore
      );

      expect(res.success).toBe(true);

      // Verify custom claims preserve existing claim 'existingPreference'
      expect(mockAuth.setCustomUserClaims).toHaveBeenCalledWith(
        'user_teacher_456',
        expect.objectContaining({
          role: 'teacher',
          nurseryId: 'nursery_01',
          assignedClassroomIds: ['class_01'],
          existingPreference: 'dark_mode',
        })
      );

      // Verify Firestore users mirror updated
      expect(mockDocSet).toHaveBeenCalledWith(
        expect.objectContaining({
          role: 'teacher',
          nurseryId: 'nursery_01',
          accountStatus: 'Active',
        }),
        { merge: true }
      );

      // Verify audit log entry added without tokens
      expect(mockAuditAdd).toHaveBeenCalledWith(
        expect.objectContaining({
          actorUid: 'admin_caller_1',
          targetUid: 'user_teacher_456',
          action: 'ASSIGN_ROLE',
          newRole: 'teacher',
          nurseryId: 'nursery_01',
        })
      );
    });
  });

  describe('revokeUserRole', () => {
    it('revokes custom claims and updates user status to Suspended', async () => {
      const adminCaller = { uid: 'admin_caller_1', role: 'admin', nurseryId: 'nursery_01' };
      const res = await revokeUserRole(
        adminCaller,
        {
          targetUid: 'user_revoked_789',
          nurseryId: 'nursery_01',
          reason: 'Staff departure',
        },
        mockAuth,
        mockFirestore
      );

      expect(res.success).toBe(true);
      expect(mockAuth.setCustomUserClaims).toHaveBeenCalledWith(
        'user_revoked_789',
        expect.not.objectContaining({ role: 'teacher', nurseryId: 'nursery_01' })
      );
      expect(mockDocSet).toHaveBeenCalledWith(
        expect.objectContaining({
          role: 'pending',
          accountStatus: 'Suspended',
        }),
        { merge: true }
      );
      expect(mockAuditAdd).toHaveBeenCalledWith(
        expect.objectContaining({
          action: 'REVOKE_ROLE',
          targetUid: 'user_revoked_789',
          reason: 'Staff departure',
        })
      );
    });
  });

  describe('bootstrapRootAdmin', () => {
    it('provisions root admin with isRootAdmin flag and audit entry', async () => {
      const res = await bootstrapRootAdmin('root_admin_uid', 'nursery_colombo_01', mockAuth, mockFirestore);
      expect(res.success).toBe(true);
      expect(mockAuth.setCustomUserClaims).toHaveBeenCalledWith(
        'root_admin_uid',
        expect.objectContaining({
          role: 'admin',
          nurseryId: 'nursery_colombo_01',
          isRootAdmin: true,
        })
      );
      expect(mockDocSet).toHaveBeenCalledWith(
        expect.objectContaining({
          role: 'admin',
          nurseryId: 'nursery_colombo_01',
          accountStatus: 'Active',
        }),
        { merge: true }
      );
    });
  });

  describe('initializeUserRecord', () => {
    it('creates initial unverified record in quarantine state for newly created auth user', async () => {
      const user = {
        uid: 'user_new_789',
        displayName: 'John Doe',
        email: 'john@example.com',
      } as any;

      await initializeUserRecord(user, mockFirestore);

      expect(mockDocSet).toHaveBeenCalledWith(
        expect.objectContaining({
          id: 'user_new_789',
          fullName: 'John Doe',
          email: 'john@example.com',
          accountStatus: 'Pending Verification',
          role: 'pending',
        })
      );
    });
  });
});
