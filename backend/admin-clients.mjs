import {createRequire} from 'node:module';
import {join} from 'node:path';
export function adminClients(project){
 const require=createRequire(import.meta.url);let cli;
 try{cli=require.resolve('firebase-tools/package.json');}catch{cli=join(process.env.APPDATA??'', 'npm/node_modules/firebase-tools/package.json');}
 const lib=createRequire(cli),auth=lib('./lib/auth.js'),account=auth.getGlobalDefaultAccount();
 if(!account)throw new Error('Run firebase login with a project administrator account.');
 auth.setActiveAccount({project},account);
 const {Client}=lib('./lib/apiv2.js');
 return {auth:new Client({urlPrefix:'https://identitytoolkit.googleapis.com',apiVersion:'v1'}),
   db:new Client({urlPrefix:'https://firestore.googleapis.com',apiVersion:'v1'}),
   base:`projects/${project}/databases/(default)/documents`,
   // Firebase CLI clients mutate request options; every call needs a fresh object.
   get safe(){return {skipLog:{body:true,resBody:true,queryParams:true}};}};
}
export async function lookupAccount(clients,project,email){
 const result=await clients.auth.post(`/projects/${project}/accounts:lookup`,{email:[email]},clients.safe);
 const user=(result.body.users??[]).find(u=>u.email?.toLowerCase()===email.toLowerCase());
 return user??null;
}
export async function setAdminGrants(clients,grants){
 const writes=grants.map(({uid,email,enabled})=>({
  update:{name:`${clients.base}/adminAccess/${uid}`,fields:{enabled:{booleanValue:enabled},email:{stringValue:email}}},
  updateMask:{fieldPaths:['enabled','email']},updateTransforms:[{fieldPath:'updatedAt',setToServerValue:'REQUEST_TIME'}],
 }));
 await clients.db.post(`/${clients.base}:commit`,{writes},clients.safe);
 for(const grant of grants){const result=await clients.db.get(`/${clients.base}/adminAccess/${grant.uid}`,clients.safe);
  if(result.body.fields?.enabled?.booleanValue!==grant.enabled)throw new Error('Live admin grant verification failed.');
 }
}
