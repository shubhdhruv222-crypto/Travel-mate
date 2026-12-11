import {readFile} from 'node:fs/promises';
import {initializeApp, applicationDefault} from 'firebase-admin/app';
import {getFirestore} from 'firebase-admin/firestore';
import {validateCatalog} from './catalog.mjs';

const projectId = process.env.GCLOUD_PROJECT;
if (!projectId) throw new Error('Set GCLOUD_PROJECT to your Firebase project id.');
const emulator = Boolean(process.env.FIRESTORE_EMULATOR_HOST);
if (!emulator && process.env.SEED_SAMPLE_CATALOG !== 'true') {
  throw new Error('Check the project id, then set SEED_SAMPLE_CATALOG=true to add sample metadata.');
}
const catalog = validateCatalog(JSON.parse(await readFile(new URL('./catalog.json', import.meta.url), 'utf8')));
initializeApp(emulator ? {projectId} : {projectId, credential: applicationDefault()});
const db = getFirestore();
let created = 0, enriched = 0;
const fields = {
  destinations: ['description','region','categories','group','budgetPerDay','budgetCurrency','suggestedMinutes','popularity'],
  packages: ['categories','dayPlan'],
};
// Transactions preserve concurrent administrator edits. Fill absent metadata only.
for (const collection of ['destinations','packages']) {
  for (const {id, ...data} of catalog[collection]) {
    const result = await db.runTransaction(async tx => {
      const doc = db.collection(collection).doc(id);
      const old = await tx.get(doc);
      if (!old.exists) { tx.create(doc, data); return 'created'; }
      const existing = old.data(), patch = {};
      for (const key of fields[collection]) {
        if (!(key in existing)) patch[key] = data[key];
      }
      if (Object.keys(patch).length) { tx.update(doc, patch); return 'enriched'; }
      return 'preserved';
    });
    if (result === 'created') created++;
    if (result === 'enriched') enriched++;
  }
}
console.log(`Created ${created} and enriched ${enriched} listings in ${projectId}. Existing fields and user records were preserved.`);

