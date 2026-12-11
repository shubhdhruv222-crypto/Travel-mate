import {test} from 'node:test';
import assert from 'node:assert/strict';
import {execFile} from 'node:child_process';
import {promisify} from 'node:util';
import {readFile} from 'node:fs/promises';
import {fileURLToPath} from 'node:url';
import {initializeApp, deleteApp} from 'firebase-admin/app';
import {getFirestore, FieldValue} from 'firebase-admin/firestore';

test('seed creates sample listings and preserves existing edits on a second run', async () => {
  assert.ok(process.env.FIRESTORE_EMULATOR_HOST, 'Run using npm run test:rules with the emulator.');
  const projectId = 'demo-travelmate';
  const app = initializeApp({projectId}, 'seed-integration-test');
  const db = getFirestore(app);
  try {
    const catalog = JSON.parse(await readFile(new URL('../catalog.json', import.meta.url), 'utf8'));
    const batch = db.batch();
    for (const collection of ['destinations', 'packages']) {
      for (const {id} of catalog[collection]) batch.delete(db.collection(collection).doc(id));
    }
    await batch.commit();
    const runSeed = () => promisify(execFile)(process.execPath,
      [fileURLToPath(new URL('../seed.mjs', import.meta.url))],
      {env: {...process.env, GCLOUD_PROJECT: projectId}});
    assert.match((await runSeed()).stdout, new RegExp(`Created ${catalog.destinations.length + catalog.packages.length} sample listings`));
    for (const collection of ['destinations', 'packages']) {
      for (const {id, ...expected} of catalog[collection]) {
        assert.deepEqual((await db.collection(collection).doc(id).get()).data(), expected);
      }
    }
    const listing = db.collection('packages').doc('p1');
    await listing.update({title: 'Administrator edit', pricePerPerson: 1500});
    assert.match((await runSeed()).stdout, /Created 0 sample listings/);
    const preserved = (await listing.get()).data();
    assert.equal(preserved.title, 'Administrator edit');
    assert.equal(preserved.pricePerPerson, 1500);
    await listing.update({categories:FieldValue.delete(),dayPlan:FieldValue.delete()});
    const destination=db.collection('destinations').doc('d1');
    await destination.update({description:'Administrator description',categories:FieldValue.delete()});
    const runUpgrade=() => promisify(execFile)(process.execPath,
      [fileURLToPath(new URL('../upgrade-catalog.mjs',import.meta.url))],
      {env:{...process.env,GCLOUD_PROJECT:projectId}});
    assert.match((await runUpgrade()).stdout,/Created 0 and enriched 2 listings/);
    const upgraded=(await listing.get()).data();
    assert.equal(upgraded.title,'Administrator edit'); assert.equal(upgraded.pricePerPerson,1500);
    assert.deepEqual(upgraded.dayPlan,catalog.packages[0].dayPlan);
    assert.equal((await destination.get()).data().description,'Administrator description');
    assert.match((await runUpgrade()).stdout,/Created 0 and enriched 0 listings/);
  } finally {
    await db.terminate();
    await deleteApp(app);
  }
});
