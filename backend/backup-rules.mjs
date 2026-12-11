import {createRequire} from 'node:module';
import {mkdir,writeFile} from 'node:fs/promises';
const args=process.argv.slice(2),project=args[args.indexOf('--project')+1];
if(!args.includes('--project')||!project)throw new Error('Pass --project PROJECT_ID');
const require=createRequire(import.meta.url);
const cli=createRequire(require.resolve('firebase-tools/package.json'));
const auth=cli('./lib/auth.js');const account=auth.getGlobalDefaultAccount();
if(!account)throw new Error('Run firebase login first.');
auth.setActiveAccount({project},account);
const {Client}=cli('./lib/apiv2.js');
const api=new Client({urlPrefix:'https://firebaserules.googleapis.com',apiVersion:'v1'});
try{
 const release=(await api.get(`/projects/${project}/releases/cloud.firestore`)).body;
 const rules=(await api.get(`/${release.rulesetName}`)).body;
 const folder=new URL('./backups/',import.meta.url);await mkdir(folder,{recursive:true});
 const file=new URL(`firestore-before-admin-${project}-${Date.now()}.json`,folder);
 await writeFile(file,JSON.stringify({release,rules},null,2));
 console.log(`Saved current deployed rules: ${file.pathname}`);
}catch(error){console.error(error.message);process.exitCode=1;}
