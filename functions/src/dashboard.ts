// Configure the runtime before imported modules construct callable handlers.
import './dashboard_runtime';

export { adminApproveAccount } from './modules/auth/approve_account';
export { adminListPendingAccounts } from './modules/auth/pending_accounts';
export { adminStudentEnrollment } from './modules/admin/student-enrollment';
export { adminStaffEmployment } from './modules/admin/staff-employment';
export { adminClassroomManagement } from './modules/admin/classroom-management';
export { adminBilling } from './modules/admin/billing-ledger';
export { adminNurseryEvents, parentNurseryEvents } from './modules/admin/nursery-events';
export { mutateTeacherDailyActivity } from './modules/teacher/daily_activity_callable.mjs';
export { mutateTeacherLessonPlan } from './modules/teacher/lesson_plan_callable.mjs';
export { mutateTeacherClassroom } from './modules/teacher/classroom_operations_callable.mjs';
