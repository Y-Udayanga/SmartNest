import test from 'node:test';
import assert from 'node:assert/strict';
import {handleListPendingAccounts} from '../../src/modules/auth/pending_accounts';
function fixture() {
  const rows = [
    {id:'unassigned',data:()=>({role:'parent',email:'new@example.com',fullName:'New Parent',accountStatus:'Pending Verification',phoneNumber:'private'})},
    {id:'ours',data:()=>({role:'teacher',email:'teacher@example.com',fullName:'New Teacher',nurseryId:'nursery_a'})},
    {id:'other',data:()=>({role:'parent',email:'other@example.com',nurseryId:'nursery_b'})},
    {id:'admin',data:()=>({role:'admin',email:'admin@example.com'})},
  ];
  const query = {where(field:string,op:string,value:unknown){assert.equal(field,'accountStatus');assert.equal(value,'Pending Verification');return this;},orderBy(){return this;},limit(value:number){assert.equal(value,100);return this;},startAfter(){return this;},async get(){return {docs:rows};}};
  return {db:{collection:()=>query},request:{auth:{uid:'administrator',token:{role:'admin',nurseryId:'nursery_a'}},data:{}}};
}
test('pending list is authenticated and administrator-only',async()=>{
 const f=fixture();
 await assert.rejects(handleListPendingAccounts({...f.request,auth:undefined} as any,f.db as any),{code:'unauthenticated'});
 f.request.auth.token.role='parent';
 await assert.rejects(handleListPendingAccounts(f.request as any,f.db as any),{code:'permission-denied'});
});
test('pending list includes unassigned registrations and excludes other nurseries and administrators',async()=>{
 const f=fixture();const result=await handleListPendingAccounts(f.request as any,f.db as any);
 assert.deepEqual(result.accounts.map(a=>a.uid),['unassigned','ours']);
 assert.equal(JSON.stringify(result).includes('phoneNumber'),false);
 assert.equal(result.nextCursor,null);
});
test('invalid registration cursors are rejected',async()=>{
 const f=fixture();
 await assert.rejects(handleListPendingAccounts({...f.request,data:{cursor:'other/document'}} as any,f.db as any),{code:'invalid-argument'});
});
