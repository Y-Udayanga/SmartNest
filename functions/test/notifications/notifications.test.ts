import assert from 'node:assert/strict';
import test from 'node:test';
import {notificationPlan,notificationRecipients} from '../../src/notifications';
const users=[{id:'admin',role:'admin',status:'active'},{id:'teacher',role:'teacher',status:'active'},
 {id:'parent',role:'parent',status:'active',linkedStudentClassroomIds:['room']},
 {id:'other',role:'parent',status:'active',linkedStudentClassroomIds:['other-room']},
 {id:'inactive',role:'parent',status:'inactive'}];
const students=[{id:'child',guardianUids:['parent','inactive']}];
const rooms=[{id:'room',staffUids:['teacher']}];
test('attendance changes notify only the linked family, assigned teachers and nursery admins',()=>{
 const plan=notificationPlan('attendance','record',{status:'absent'},{nurseryId:'nursery',studentId:'child',classroomId:'room',status:'present'})!;
 assert.deepEqual(notificationRecipients(plan,users,students,rooms),['admin','teacher','parent']);
});
test('classroom changes target parents assigned to that classroom',()=>{
 const plan=notificationPlan('classrooms','room',{capacity:10},{nurseryId:'nursery',capacity:12})!;
 assert.deepEqual(notificationRecipients(plan,users,students,rooms),['admin','teacher','parent']);
});
test('draft learning records and unchanged profiles do not generate notification noise',()=>{
 assert.equal(notificationPlan('daily_activities','record',undefined,{nurseryId:'nursery',publicationStatus:'draft'}),undefined);
 assert.equal(notificationPlan('users','parent',{accountStatus:'Active'},{accountStatus:'Active',linkedStudentClassroomIds:['room']}),undefined);
});
test('registration notices go to admins and approval goes only to the account owner',()=>{
 const pending=notificationPlan('users','parent',undefined,{role:'parent',accountStatus:'Pending Verification'})!;
 assert.deepEqual(notificationRecipients(pending,users,[],[]),['admin']);
 const approved=notificationPlan('users','parent',{accountStatus:'Pending Verification'},{accountStatus:'Active'})!;
 assert.deepEqual(notificationRecipients(approved,users,[],[]),['parent']);
});
