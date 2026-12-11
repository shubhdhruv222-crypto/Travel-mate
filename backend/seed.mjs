import {readFile} from 'node:fs/promises';
import {initializeApp, applicationDefault} from 'firebase-admin/app';
import {getFirestore} from 'firebase-admin/firestore';
import {validateCatalog} from './catalog.mjs';

const projectId = process.env.GCLOUD_PROJECT;
if (!projectId) throw new Error('Set GCLOUD_PROJECT to your Firebase project id.');
const emulator = Boolean(process.env.FIRESTORE_EMULATOR_HOST);
if (!emulator && process.env.SEED_SAMPLE_CATALOG !== 'true') {
  throw new Error('This writes sample catalogue records to Firebase. Set SEED_SAMPLE_CATALOG=true after checking the project id.');
}
const catalog = validateCatalog(JSON.parse(await readFile(new URL('./catalog.json', import.meta.url), 'utf8')));
initializeApp(emulator ? {projectId} : {projectId, credential: applicationDefault()});
const db = getFirestore();
const batch = db.batch();
let created = 0;
// Create only missing sample records. Never overwrite existing prices or listings.
for (const collection of ['destinations', 'packages']) {
  for (const {id, ...data} of catalog[collection]) {
    const doc = db.collection(collection).doc(id);
    if (!(await doc.get()).exists) { batch.create(doc, data); created++; }
  }
}
if (created) await batch.commit();
console.log(`Created ${created} sample listings in ${projectId}. Existing records were preserved.`);
