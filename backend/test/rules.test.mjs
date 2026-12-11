import assert from 'node:assert/strict';
import {before, after, beforeEach, test} from 'node:test';
import {readFile} from 'node:fs/promises';
import {initializeTestEnvironment, assertSucceeds, assertFails} from '@firebase/rules-unit-testing';
import {doc, collection, collectionGroup, getDoc, getDocs, query, where, setDoc, updateDoc, deleteDoc, writeBatch, serverTimestamp, Timestamp} from 'firebase/firestore';
let env;
before(async () => {
  env = await initializeTestEnvironment({projectId: 'demo-travelmate', firestore: {
    host: '127.0.0.1', port: 8080, rules: await readFile(new URL('../../firestore.rules', import.meta.url), 'utf8')
  }});
});
after(async () => { await env?.cleanup(); });
beforeEach(async () => {
  await env.clearFirestore();
  await env.withSecurityRulesDisabled(async context => {
    const db = context.firestore();
    await setDoc(doc(db,'adminAccess/administrator'), {enabled:true});
    await setDoc(doc(db,'packages/p1'), {active:true, title:'Greek Island Escape', destination:'Santorini, Greece', pricePerPerson:1299, currency:'USD'});
    await setDoc(doc(db,'packages/hidden'), {active:false});
    await setDoc(doc(db,'destinations/d1'), {active:true,name:'Santorini',country:'Greece'});
    await setDoc(doc(db,'packages/inr'), {active:true,title:'Student Escape',destination:'India',pricePerPerson:7500,currency:'INR'});
  });
});
const dbFor = uid => env.authenticatedContext(uid).firestore();
const booking = (changes={}) => ({packageId:'p1', packageTitle:'Greek Island Escape', destination:'Santorini, Greece',
  travelers:2, departureDate:Timestamp.fromMillis(Date.now()+86400000*7), pricePerPerson:1299,totalPrice:2598,
  currency:'USD',status:'requested',createdAt:serverTimestamp(),updatedAt:serverTimestamp(),...changes});
const profile = (changes={}) => ({displayName:'Tirth',phone:'',city:'',createdAt:serverTimestamp(),updatedAt:serverTimestamp(),...changes});
test('signed-out users cannot read travel data', async () => {
  await assertFails(getDoc(doc(env.unauthenticatedContext().firestore(),'packages/p1')));
});
test('signed-in users can query active catalogue but cannot read inactive listings', async () => {
  const db = dbFor('alice');
  await assertSucceeds(getDocs(query(collection(db,'packages'),where('active','==',true))));
  await assertFails(getDoc(doc(db,'packages/hidden')));
  await assertFails(updateDoc(doc(db,'packages/p1'), {pricePerPerson:1}));
});
test('profile owner can create/edit a profile; another user cannot read or change it', async () => {
  const alice = dbFor('alice'), bob = dbFor('bob');
  await assertSucceeds(setDoc(doc(alice,'users/alice'),profile()));
  await assertSucceeds(updateDoc(doc(alice,'users/alice'),{city:'Ahmedabad',updatedAt:serverTimestamp()}));
  await assertFails(getDoc(doc(bob,'users/alice')));
  await assertFails(updateDoc(doc(bob,'users/alice'),{city:'Other',updatedAt:serverTimestamp()}));
});
test('profile schema blocks privilege and timestamp changes', async () => {
  const db = dbFor('alice');
  await assertFails(setDoc(doc(db,'users/alice'),profile({admin:true})));
  await assertSucceeds(setDoc(doc(db,'users/alice'),profile()));
  await assertFails(updateDoc(doc(db,'users/alice'),{createdAt:Timestamp.fromMillis(0),updatedAt:serverTimestamp()}));
});
test('valid booking request is accepted and private', async () => {
  const db = dbFor('alice');
  await assertSucceeds(setDoc(doc(db,'users/alice/bookings/b1'),booking()));
  await assertSucceeds(getDocs(collection(db,'users/alice/bookings')));
  await assertFails(getDocs(collection(dbFor('bob'),'users/alice/bookings')));
  await assertFails(setDoc(doc(dbFor('bob'),'users/alice/bookings/b2'),booking()));
});
test('forged prices, currencies and confirmed status are rejected', async () => {
  const db = dbFor('alice');
  for (const patch of [{totalPrice:1},{pricePerPerson:1,totalPrice:2},{currency:'INR'},{status:'confirmed'},{packageTitle:'Fake'},{extra:true}]) {
    await assertFails(setDoc(doc(db,'users/alice/bookings/b1'),booking(patch)));
  }
});
test('past dates, dates beyond a year and invalid traveler counts are rejected', async () => {
  const db = dbFor('alice');
  for (const patch of [{departureDate:Timestamp.fromMillis(0)}, {departureDate:Timestamp.fromMillis(Date.now()+86400000*400)}, {travelers:0,totalPrice:0},{travelers:11,totalPrice:14289},{travelers:1.5,totalPrice:1948.5}]) {
    await assertFails(setDoc(doc(db,'users/alice/bookings/b1'),booking(patch)));
  }
});
test('inactive package cannot be requested', async () => {
  await assertFails(setDoc(doc(dbFor('alice'),'users/alice/bookings/b1'),booking({packageId:'hidden'})));
});
test('owner can cancel a request but cannot change price or restore it', async () => {
  const db = dbFor('alice'), d = doc(db,'users/alice/bookings/b1');
  await assertSucceeds(setDoc(d,booking()));
  await assertFails(updateDoc(d,{status:'cancelled',totalPrice:0,updatedAt:serverTimestamp()}));
  await assertSucceeds(updateDoc(d,{status:'cancelled',updatedAt:serverTimestamp()}));
  await assertFails(updateDoc(d,{status:'requested',updatedAt:serverTimestamp()}));
  await assertFails(deleteDoc(d));
});
test('owner can save/remove a valid destination; another user cannot read it', async () => {
  const db = dbFor('alice'), d = doc(db,'users/alice/wishlist/d1');
  await assertSucceeds(setDoc(d,{destinationId:'d1',createdAt:serverTimestamp()}));
  await assertFails(getDoc(doc(dbFor('bob'),'users/alice/wishlist/d1')));
  await assertSucceeds(deleteDoc(d));
  await assertFails(setDoc(doc(db,'users/alice/wishlist/missing'),{destinationId:'missing',createdAt:serverTimestamp()}));
});

const trip = (changes={}) => ({
  title:'My mountain trip',destination:'Manali',startDate:Timestamp.fromMillis(Date.now()+86400000),
  dayCount:3,travelers:2,budget:10000,currency:'INR',travelStyle:'friends',status:'planned',
  packageId:'',baseCost:2000,transportCost:1000,foodCost:500,estimatedTotal:7000,stopCount:0,
  revision:1,createdAt:serverTimestamp(),updatedAt:serverTimestamp(),...changes
});
const stop = (changes={}) => ({day:1,name:'Viewpoint',location:'Manali',destinationId:'',
  startMinutes:540,durationMinutes:90,costPerPerson:200,note:'',...changes});
const visit = (changes={}) => ({destinationId:'d1',name:'Santorini',country:'Greece',
  visitedDate:Timestamp.fromMillis(Date.now()-86400000),rating:4,note:'Good views',spent:100,currency:'USD',
  createdAt:serverTimestamp(),updatedAt:serverTimestamp(),...changes});
test('INR booking uses the canonical package currency and price', async () => {
  const db=dbFor('alice');
  await assertSucceeds(setDoc(doc(db,'users/alice/bookings/inr'),booking({
    packageId:'inr',packageTitle:'Student Escape',destination:'India',pricePerPerson:7500,totalPrice:15000,currency:'INR'})));
});
test('visited records are private, editable and removable', async () => {
  const db=dbFor('alice'), d=doc(db,'users/alice/visited/d1');
  await assertSucceeds(setDoc(d,visit()));
  await assertSucceeds(updateDoc(d,{note:'Updated memory',rating:5,updatedAt:serverTimestamp()}));
  await assertFails(getDocs(collection(dbFor('bob'),'users/alice/visited')));
  await assertFails(deleteDoc(doc(dbFor('bob'),'users/alice/visited/d1')));
  await assertSucceeds(deleteDoc(d));
});
test('visited schema rejects future dates, fake identities, excessive notes and costs', async () => {
  const db=dbFor('alice');
  for (const patch of [{visitedDate:Timestamp.fromMillis(Date.now()+86400000)},{name:'Fake'},{destinationId:'other'},
    {rating:6},{rating:2.5},{spent:-1},{spent:Infinity},{currency:'EUR'},{note:'x'.repeat(501)},{admin:true}]) {
    await assertFails(setDoc(doc(db,'users/alice/visited/d1'),visit(patch)));
  }
  await assertSucceeds(setDoc(doc(db,'users/alice/visited/d1'),visit()));
  await assertFails(updateDoc(doc(db,'users/alice/visited/d1'),{name:'Fake',updatedAt:serverTimestamp()}));
});
test('itinerary owner can save and query plans; other users cannot access them', async () => {
  const db=dbFor('alice'), path='users/alice/itineraries/t1';
  await assertSucceeds(setDoc(doc(db,path),trip()));
  await assertSucceeds(getDocs(collection(db,'users/alice/itineraries')));
  await assertFails(getDoc(doc(dbFor('bob'),path)));
  await assertFails(setDoc(doc(dbFor('bob'),path),trip()));
  await assertFails(deleteDoc(doc(dbFor('bob'),path)));
  await assertFails(getDoc(doc(env.unauthenticatedContext().firestore(),path)));
  await assertSucceeds(updateDoc(doc(db,path),{title:'Edited plan',revision:2,updatedAt:serverTimestamp()}));
  await assertFails(updateDoc(doc(db,path),{title:'Stale edit',revision:2,updatedAt:serverTimestamp()}));
});
test('itinerary schema rejects invalid dates, travelers, days, costs and arbitrary fields', async () => {
  const db=dbFor('alice');
  for (const patch of [{dayCount:0},{dayCount:31},{travelers:0},{travelers:21},{budget:-1},
    {baseCost:Infinity},{currency:'EUR'},{title:'x'},{status:'confirmed'},{stopCount:61},
    {startDate:Timestamp.fromMillis(0)},{revision:2},{admin:true}]) {
    await assertFails(setDoc(doc(db,'users/alice/itineraries/t1'),trip(patch)));
  }
});
test('timed stops require an atomic parent revision update and remain private', async () => {
  const db=dbFor('alice'), path='users/alice/itineraries/t1';
  const batch=writeBatch(db); batch.set(doc(db,path),trip({stopCount:1,estimatedTotal:7400}));
  batch.set(doc(db,path+'/stops/s1'),stop());
  await assertSucceeds(batch.commit());
  await assertSucceeds(getDocs(collection(db,path+'/stops')));
  await assertFails(getDocs(collection(dbFor('bob'),path+'/stops')));
  await assertFails(setDoc(doc(db,path+'/stops/s2'),stop()));
  const edit=writeBatch(db);
  edit.update(doc(db,path),{revision:2,estimatedTotal:7600,updatedAt:serverTimestamp()});
  edit.update(doc(db,path+'/stops/s1'),{costPerPerson:300});
  await assertSucceeds(edit.commit());
  const remove=writeBatch(db); remove.delete(doc(db,path+'/stops/s1')); remove.delete(doc(db,path));
  await assertSucceeds(remove.commit());
});
test('stop schema rejects days outside the trip, midnight overflow and invalid costs', async () => {
  const db=dbFor('alice'), path='users/alice/itineraries/t1';
  await assertSucceeds(setDoc(doc(db,path),trip()));
  for (const patch of [{day:4},{day:0},{startMinutes:1400,durationMinutes:90},{durationMinutes:10},
    {costPerPerson:-1},{note:'x'.repeat(501)},{extra:true}]) {
    const batch=writeBatch(db);
    batch.update(doc(db,path),{revision:2,stopCount:1,updatedAt:serverTimestamp()});
    batch.set(doc(db,path+'/stops/s1'),stop(patch));
    await assertFails(batch.commit());
  }
});
test('a full 60-stop plan can be saved in one atomic write', async () => {
  const db=dbFor('alice'), path='users/alice/itineraries/full';
  const batch=writeBatch(db); batch.set(doc(db,path),trip({dayCount:30,stopCount:60}));
  for(let i=0;i<60;i++) batch.set(doc(db,path+'/stops/s'+i),stop({day:Math.floor(i/2)+1,startMinutes:540+(i%2)*150}));
  await assertSucceeds(batch.commit());
  const edit=writeBatch(db);
  edit.update(doc(db,path),{revision:2,updatedAt:serverTimestamp()});
  for(let i=0;i<60;i++) edit.update(doc(db,path+'/stops/s'+i),{note:'Edited activity'});
  await assertSucceeds(edit.commit());
});

const adminDb = () => env.authenticatedContext('administrator',{admin:true}).firestore();
const destinationRow = () => ({name:'New place',country:'India',imageUrl:'https://example.com/place.jpg',rating:4.5,active:true,categories:['river'],group:'hiddenGem',budgetPerDay:1500,budgetCurrency:'INR',reviewCount:0,description:'River walks',suggestedMinutes:120});
const packageRow = () => ({title:'River weekend',destination:'New place, India',imageUrl:'https://example.com/place.jpg',rating:4.5,active:true,categories:['river'],pricePerPerson:5000,currency:'INR',durationDays:1,includes:['Guide'],isHot:true,dayPlan:[{day:1,title:'Explore',activities:['River walk']}]});
test('admin claim permits catalogue management and inactive reads; users cannot self-promote',async()=>{
 const db=adminDb(),alice=dbFor('alice');
 await assertSucceeds(setDoc(doc(db,'destinations/new'),destinationRow()));
 await assertFails(setDoc(doc(alice,'destinations/forged'),destinationRow()));
 await assertFails(setDoc(doc(env.authenticatedContext('fake',{admin:'true'}).firestore(),'destinations/fake'),destinationRow()));
 await assertSucceeds(getDoc(doc(db,'packages/hidden')));
 await assertSucceeds(getDocs(collection(db,'destinations')));
 await assertSucceeds(updateDoc(doc(db,'destinations/new'),{active:false}));
 await assertSucceeds(deleteDoc(doc(db,'destinations/new')));
 await assertFails(setDoc(doc(alice,'users/alice'),profile({admin:true})));
});
test('admin catalogue validation rejects invalid price, unsafe image and unknown tags',async()=>{
 const db=adminDb();
 await assertSucceeds(setDoc(doc(db,'packages/new'),packageRow()));
 for(const patch of [{pricePerPerson:0},{currency:'USD'},{categories:['unknown']},{imageUrl:'javascript:alert(1)'},{durationDays:2}]){
   await assertFails(setDoc(doc(db,'packages/invalid'),{...packageRow(),...patch}));
 }
 await assertFails(deleteDoc(doc(db,'packages/new')));
 await assertSucceeds(updateDoc(doc(db,'packages/new'),{active:false}));
 await assertSucceeds(deleteDoc(doc(db,'packages/new')));
});
test('admins review booking statuses but cannot alter amounts, forge confirmation or reopen cancellation',async()=>{
 const alice=dbFor('alice'),db=adminDb();
 await assertSucceeds(setDoc(doc(alice,'users/alice/bookings/review'),booking()));
 const target=doc(db,'users/alice/bookings/review');
 await assertFails(updateDoc(target,{status:'confirmed',updatedAt:serverTimestamp()}));
 await assertFails(updateDoc(target,{status:'approved',totalPrice:1,updatedAt:serverTimestamp()}));
 await assertSucceeds(updateDoc(target,{status:'approved',updatedAt:serverTimestamp()}));
 await assertFails(updateDoc(target,{status:'requested',updatedAt:serverTimestamp()}));
 await assertSucceeds(updateDoc(target,{status:'cancelled',updatedAt:serverTimestamp()}));
 await assertFails(updateDoc(target,{status:'approved',updatedAt:serverTimestamp()}));
 await assertFails(deleteDoc(target));
});
test('admin booking collection-group query and profile/activity reads stay private to normal users',async()=>{
 const alice=dbFor('alice'),db=adminDb();
 await assertSucceeds(setDoc(doc(alice,'users/alice'),profile()));
 await assertSucceeds(setDoc(doc(alice,'users/alice/bookings/adminlist'),booking()));
 await assertSucceeds(setDoc(doc(alice,'users/alice/itineraries/t1'),trip()));
 await assertSucceeds(getDocs(collectionGroup(db,'bookings')));
 await assertFails(getDocs(collectionGroup(dbFor('bob'),'bookings')));
 await assertSucceeds(getDocs(collection(db,'users')));
 await assertSucceeds(getDocs(collection(db,'users/alice/itineraries')));
 await assertSucceeds(updateDoc(doc(db,'users/alice'),{city:'Ahmedabad',updatedAt:serverTimestamp()}));
 await assertFails(updateDoc(doc(db,'users/alice'),{admin:true,updatedAt:serverTimestamp()}));
 await assertFails(deleteDoc(doc(db,'users/alice')));
});

test('revoked admins lose access even with an old signed admin claim',async()=>{
 const db=adminDb();
 await assertSucceeds(getDocs(collection(db,'users')));
 await env.withSecurityRulesDisabled(async c=>{await updateDoc(doc(c.firestore(),'adminAccess/administrator'),{enabled:false});});
 await assertFails(getDocs(collection(db,'users')));
 await assertFails(getDocs(collectionGroup(db,'bookings')));
 await assertFails(setDoc(doc(db,'packages/revoked'),packageRow()));
 await assertSucceeds(getDoc(doc(db,'adminAccess/administrator')));
 await assertFails(updateDoc(doc(db,'adminAccess/administrator'),{enabled:true}));
 await assertFails(setDoc(doc(dbFor('alice'),'adminAccess/alice'),{enabled:true}));
 await assertFails(getDocs(collection(db,'adminAccess')));
});
test('activity is admin-only, append-only, attributed to the caller and server-timestamped',async()=>{
 const db=adminDb();
 const event={action:'created',targetPath:'packages/new',label:'River weekend',actorUid:'administrator',createdAt:serverTimestamp()};
 await assertSucceeds(setDoc(doc(db,'adminActivity/a1'),event));
 await assertSucceeds(getDocs(query(collection(db,'adminActivity'),where('actorUid','==','administrator'))));
 await assertFails(getDocs(collection(dbFor('alice'),'adminActivity')));
 await assertFails(setDoc(doc(dbFor('alice'),'adminActivity/forged'),{...event,actorUid:'alice'}));
 await assertFails(setDoc(doc(db,'adminActivity/actor'),{...event,actorUid:'alice'}));
 await assertFails(setDoc(doc(db,'adminActivity/time'),{...event,createdAt:Timestamp.fromMillis(0)}));
 await assertFails(updateDoc(doc(db,'adminActivity/a1'),{label:'Hidden edit'}));
 await assertFails(deleteDoc(doc(db,'adminActivity/a1')));
});

test('100 catalogue changes and their activity entries can commit atomically',async()=>{
 const db=adminDb();const batch=writeBatch(db);
 for(let i=0;i<100;i++){
   batch.set(doc(db,`packages/bulk_${i}`),packageRow());
   batch.set(doc(db,`adminActivity/bulk_${i}`),{action:'created',targetPath:`packages/bulk_${i}`,label:'River weekend',actorUid:'administrator',createdAt:serverTimestamp()});
 }
 await assertSucceeds(batch.commit());
 const invalid=writeBatch(db);
 invalid.update(doc(db,'packages/bulk_0'),{active:false});
 invalid.set(doc(db,'adminActivity/bad_actor'),{action:'archived',targetPath:'packages/bulk_0',label:'River weekend',actorUid:'someone-else',createdAt:serverTimestamp()});
 await assertFails(invalid.commit());
 assert.equal((await getDoc(doc(db,'packages/bulk_0'))).data().active,true);
});
