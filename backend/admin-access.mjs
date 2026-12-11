import {adminClients,setAdminGrants} from './admin-clients.mjs';
import {createRequire} from 'node:module';
import {join} from 'node:path';
const args=process.argv.slice(2);
const value=key=>args.includes(key)?args[args.indexOf(key)+1]:undefined;
const project=value('--project'),email=value('--email');
if(!project||!email||!email.includes('@'))throw new Error('Usage: node backend/admin-access.mjs --project PROJECT_ID --email EMAIL [--apply] [--revoke]');
const require=createRequire(import.meta.url);
let cli;
try{cli=require.resolve('firebase-tools/package.json');}catch{cli=join(process.env.APPDATA??'', 'npm/node_modules/firebase-tools/package.json');}
const cliRequire=createRequire(cli);
const {getGlobalDefaultAccount,setActiveAccount}=cliRequire('./lib/auth.js');
const {findUser,setCustomClaim}=cliRequire('./lib/gcp/auth.js');
const account=getGlobalDefaultAccount();
if(!account)throw new Error('Run firebase login first with a project administrator account.');
setActiveAccount({project},account);
try{
  const user=await findUser(project,email);
  if(user.email?.toLowerCase()!==email.toLowerCase())throw new Error('Exact email match not found. Create this account in TravelMate first.');
  if(user.disabled)throw new Error('This account is disabled. Review it in Firebase Authentication first.');
  const desired=!args.includes('--revoke');
  const old=JSON.parse(user.customAttributes||'{}');
  console.log(`Project: ${project}; account: ${email}; requested admin access: ${desired}`);
  if(!args.includes('--apply')){console.log('Read-only preview. Add --apply to update the admin claim.');}
  else if(old.admin===desired){console.log('Admin access is already set. No changes needed.');}
  else{
    const updated=await setCustomClaim(project,user.uid,{admin:desired},{merge:true});
    if(JSON.parse(updated.customAttributes||'{}').admin!==desired)throw new Error('Admin claim verification failed.');
    console.log('Admin claim updated and verified. Other claims preserved. Sign out and sign in again.');
  }
  if(args.includes('--apply'))await setAdminGrants(adminClients(project),[{uid:user.uid,email,enabled:desired}]);
}catch(error){console.error(error.message);process.exitCode=1;}
