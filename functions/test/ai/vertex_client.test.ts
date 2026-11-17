import assert from 'node:assert/strict';
import test from 'node:test';
import {createVertexGenerator} from '../../src/modules/ai/vertex_client';
import {REQUESTED_MODEL_ORDER} from '../../src/modules/ai/constants';
const input={feature:'assistantChat',prompt:'Suggest a nursery reading game',ageBand:'3–5 years',requestId:'ai_req_vertex',model:'gemini-3.8-flash',systemInstruction:'Answer the nursery learning question.'};

test('Vertex uses the requested priority, falls back on quota errors and reports the model that answered',async()=>{
 const calls:string[]=[];
 const generator=createVertexGenerator({models:{list:async()=>REQUESTED_MODEL_ORDER.map(name=>({name:'publishers/google/models/'+name})),generateContent:async({model})=>{
  calls.push(model);if(model==='gemini-3.8-flash')throw{status:429};return{text:'A fresh provider answer.'};
 }}},{budgets:{baseBackoffMs:0,maxBackoffMs:0},random:()=>0});
 const result=await generator.generate(input);
 assert.deepEqual(calls,['gemini-3.8-flash','gemini-3.6-flash']);
 assert.equal(result.modelUsed,'gemini-3.6-flash');assert.equal(result.output,'A fresh provider answer.');
});
test('Vertex skips unlisted models and resolves the bare third-generation alias to its published ID',async()=>{
 let listed=0;const calls:string[]=[];
 const generator=createVertexGenerator({models:{list:async()=>{listed++;return[{name:'publishers/google/models/gemini-3-flash-preview'},{name:'publishers/google/models/gemini-3.1-flash-lite'}];},generateContent:async({model})=>{calls.push(model);return{text:'Live answer'};}}});
 assert.equal((await generator.generate(input)).modelUsed,'gemini-3-flash-preview');
 assert.equal((await generator.generate(input)).modelUsed,'gemini-3-flash-preview');
 assert.deepEqual(calls,['gemini-3-flash-preview','gemini-3-flash-preview']);assert.equal(listed,1);
});
