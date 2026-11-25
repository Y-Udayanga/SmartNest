import {getApps, initializeApp} from 'firebase-admin/app';
import {FieldValue, getFirestore, type Firestore} from 'firebase-admin/firestore';
import {onDocumentWritten} from 'firebase-functions/v2/firestore';
import {createHash} from 'node:crypto';

if (!getApps().length) initializeApp();
type Row = Record<string, any>;
type Plan = {title:string;body:string;category:string;studentIds?:string[];classroomIds?:string[];roles?:string[];personalUid?:string};
const active = (user:Row) => user.status === 'active' || user.accountStatus === 'Active';
const changed = (before:Row|undefined, after:Row, keys:string[]) => !before || keys.some(key => JSON.stringify(before[key]) !== JSON.stringify(after[key]));

export function notificationPlan(collection:string, id:string, before:Row|undefined, after:Row): Plan|undefined {
  if (collection === 'users') {
    if (after.accountStatus === 'Pending Verification' && changed(before,after,['accountStatus']))
      return {title:'Account approval requested',body:`A new ${after.role === 'teacher' ? 'teacher' : 'parent'} registration is waiting for review.`,category:'announcements',roles:['admin']};
    if (before?.accountStatus === 'Pending Verification' && active(after))
      return {title:'Account approved',body:'Your nursery account is approved. Open your dashboard to view your records.',category:'announcements',personalUid:id};
    return;
  }
  if (!after.nurseryId) return;
  if (collection === 'students' && changed(before,after,['classroomId','guardianUids','status','profile']))
    return {title:'Student record updated',body:'A student record linked to your nursery access has changed.',category:'activities',studentIds:[id],classroomIds:after.classroomId?[after.classroomId]:[]};
  if (collection === 'classrooms' && changed(before,after,['name','status','staffUids','capacity']))
    return {title:'Classroom updated',body:'Classroom details or staffing have been updated.',category:'announcements',classroomIds:[id]};
  if (collection === 'staff' && changed(before,after,['status','assignedClassroomIds']))
    return {title:'Staff assignment updated',body:'A staff record or classroom assignment has changed.',category:'announcements',personalUid:after.authUid,roles:['admin']};
  if (collection === 'attendance' && changed(before,after,['status','arrivalTime','teacherNote','absenceReason']))
    return {title:'Attendance updated',body:'An attendance record for a linked student has been updated.',category:'activities',studentIds:[after.studentId],classroomIds:[after.classroomId]};
  if (collection === 'fees' && changed(before,after,['amountMinor','paidMinor','status','dueAt']))
    return {title:'Fee record updated',body:'An invoice or payment record has changed. Open fees to review it.',category:'payments',studentIds:[after.studentId]};
  if (collection === 'events' && after.published === true && changed(before,after,['published','title','startsAt','status','classroomIds']))
    return {title:'Nursery event updated',body:'A published nursery event is new or has changed. Open the calendar for details.',category:'events',classroomIds:after.classroomIds||[]};
  if (collection === 'daily_activities' && (after.publicationStatus === 'published' || after.visibility === 'parent') && changed(before,after,['publicationStatus','visibility','title','description','studentIds']))
    return {title:'New classroom activity',body:'A published activity is available for your linked students.',category:'activities',studentIds:after.studentIds||[],classroomIds:[after.classId||after.classroomId].filter(Boolean)};
  if (collection === 'observations' && after.reviewStatus === 'published' && changed(before,after,['reviewStatus','parentSummary']))
    return {title:'Learning update published',body:'A teacher has shared a learning update. Open the child summary to review it.',category:'activities',studentIds:[after.studentId],classroomIds:[after.classId]};
  if (collection === 'announcements' && after.publicationStatus === 'published' && changed(before,after,['publicationStatus','title','body','content'])) {
    const audience=after.audience;
    return {title:'Nursery announcement',body:'A published nursery announcement is available.',category:'announcements',classroomIds:after.classroomIds||[after.classroomId].filter(Boolean),
      roles:['allTeachers','classroomTeachers'].includes(audience)?['teacher','admin']:['parent','allParents','classroomParents','classroom'].includes(audience)?['parent','admin']:undefined};
  }
}

export function notificationRecipients(plan:Plan, users:Row[], students:Row[], classrooms:Row[]): string[] {
  const ids = new Set(plan.studentIds||[]);
  const rooms = new Set(plan.classroomIds||[]);
  const guardians = new Set(students.filter(s => ids.has(s.id)).flatMap(s => s.guardianUids||[]));
  const teachers = new Set(classrooms.filter(c => rooms.has(c.id)).flatMap(c => c.staffUids||[]));
  return users.filter(user => {
    if (!active(user)) return false;
    if (user.id === plan.personalUid) return true;
    if (plan.personalUid) return user.role === 'admin' && Boolean(plan.roles?.includes('admin'));
    if (plan.roles && !plan.roles.includes(user.role)) return false;
    if (user.role === 'admin') return true;
    if (user.role === 'teacher') return rooms.size ? teachers.has(user.id) : ids.size === 0;
    if (user.role !== 'parent') return false;
    if (ids.size) return guardians.has(user.id);
    return rooms.size ? (user.linkedStudentClassroomIds||[]).some((id:string) => rooms.has(id)) : true;
  }).map(user => user.id);
}

async function updateGuardianClassrooms(db:Firestore, data:Row, before?:Row) {
  const uids = [...new Set<string>([...(data.guardianUids||[]),...(before?.guardianUids||[])])];
  for (const uid of uids) {
    const ref=db.collection('users').doc(uid), snapshot=await ref.get(), profile=snapshot.data();
    if (!profile || profile.role !== 'parent' || profile.nurseryId !== data.nurseryId) continue;
    const linked:string[]=profile.linkedStudentIds||[];
    const docs=linked.length?await db.getAll(...linked.map(id=>db.collection('students').doc(id))):[];
    const ids=[...new Set(docs.flatMap(doc=>{const child=doc.data();return child?.nurseryId===data.nurseryId&&child.status==='active'&&child.guardianUids?.includes(uid)&&child.classroomId?[child.classroomId]:[];}))].sort();
    if (JSON.stringify(ids)!==JSON.stringify(profile.linkedStudentClassroomIds||[])) await ref.update({linkedStudentClassroomIds:ids});
  }
}

// Eventarc authenticates this background trigger; no public HTTP invoker.
export const notifyNurseryChanges = onDocumentWritten({document:'{collection}/{recordId}',region:'asia-southeast1',maxInstances:3,
  serviceAccount:'firebase-adminsdk-fbsvc@poetic-nova-514015-q5.iam.gserviceaccount.com',retry:true}, async event => {
  const {collection,recordId}=event.params;
  if (!event.data?.after.exists || collection === 'notifications') return;
  const after=event.data.after.data()!, before=event.data.before.exists?event.data.before.data():undefined;
  const db=getFirestore();
  if(collection==='students') await updateGuardianClassrooms(db,after,before);
  const plan=notificationPlan(collection,recordId,before,after); if(!plan)return;
  const nurseryId=after.nurseryId;
  let snapshots;
  if(nurseryId) snapshots=await db.collection('users').where('nurseryId','==',nurseryId).get();
  else if(collection==='users' && after.accountStatus==='Pending Verification') snapshots=await db.collection('users').where('role','==','admin').get();
  else return;
  const users=snapshots.docs.map(doc=>({id:doc.id,...doc.data()}));
  const studentIds=[...new Set((plan.studentIds||[]).filter(Boolean))];
  const roomIds=[...new Set((plan.classroomIds||[]).filter(Boolean))];
  const students=studentIds.length?(await db.getAll(...studentIds.map(id=>db.collection('students').doc(id)))).flatMap(doc=>doc.exists?[{id:doc.id,...doc.data()}]:[]):[];
  const rooms=roomIds.length?(await db.getAll(...roomIds.map(id=>db.collection('classrooms').doc(id)))).flatMap(doc=>doc.exists?[{id:doc.id,...doc.data()}]:[]):[];
  // Filter again against each recipient's tenant, including unassigned registrations.
  const recipients=notificationRecipients(plan,users,students,rooms);
  for(let offset=0;offset<recipients.length;offset+=400){
    const slice=recipients.slice(offset,offset+400);
    const refs=slice.map(uid=>db.collection('notifications').doc('notify_'+createHash('sha256').update(event.id+':'+uid).digest('hex')));
    await db.runTransaction(async tx=>{
      const existing=await tx.getAll(...refs);
      existing.forEach((doc,index)=>{if(doc.exists)return;const uid=slice[index],user=users.find(u=>u.id===uid)!;
        tx.create(refs[index],{recipientUid:uid,nurseryId:user.nurseryId,type:plan.category,category:plan.category,
          title:plan.title,body:plan.body,priority:'standard',isRead:false,readAt:null,
          timestamp:event.time,createdAt:FieldValue.serverTimestamp(),relatedId:recordId,
          deliveryStatus:'in_app_persisted',externalDeliveryStatus:'not_sent'});
      });
    });
  }
});
