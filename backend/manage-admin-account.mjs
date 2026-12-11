// Passwords are accepted only over stdin and never written to source or logs.
import {readFile} from 'node:fs/promises';
import {adminClients,lookupAccount,setAdminGrants} from './admin-clients.mjs';
const args=process.argv.slice(2),value=k=>args.includes(k)?args[args.indexOf(k)+1]:undefined;
const project=value('--project'),email=value('--email'),previousEmail=value('--previous-email');
if(!project||!email||!previousEmail||email.toLowerCase()===previousEmail.toLowerCase())throw new Error('Pass --project, --email and a different --previous-email.');
const clients=adminClients(project);
let password='';
try{
 const old=await lookupAccount(clients,project,previousEmail);
 let user=await lookupAccount(clients,project,email);
 if(user?.disabled)throw new Error('The requested admin account is disabled. Review it in Firebase Authentication first.');
 console.log(`Project: ${project}; target admin: ${email}; previous admin: ${previousEmail}; action: ${user?'update existing account':'create account'}.`);
 if(!args.includes('--apply')){console.log('Read-only preview. Supply the password on stdin and add --apply to transfer access.');process.exit(0);}
 for await (const chunk of process.stdin) password+=chunk.toString();
 password=password.replace(/\r?\n$/,'');
 if(password.length<8||!/[A-Z]/.test(password)||!/[0-9]/.test(password))throw new Error('Supply a password of at least 8 characters including an uppercase letter and a number.');
 if(!user){
  const result=await clients.auth.post(`/projects/${project}/accounts`,{email,password,displayName:'TravelMate Admin',returnSecureToken:false},clients.safe);
  if(!result.body.localId)throw new Error('Account creation returned no user ID.');
  user=await lookupAccount(clients,project,email);
 }else{
  await clients.auth.post(`/projects/${project}/accounts:update`,{localId:user.localId,password,displayName:'TravelMate Admin'},clients.safe);
 }
 if(!user||user.email?.toLowerCase()!==email.toLowerCase())throw new Error('Exact admin account verification failed.');
 const claims={...JSON.parse(user.customAttributes||'{}'),admin:true};
 await clients.auth.post(`/projects/${project}/accounts:update`,{localId:user.localId,customAttributes:JSON.stringify(claims)},clients.safe);
 // Keep the previous administrator active until the new login is verified.
 const grants=[{uid:user.localId,email,enabled:true}];
 if(old)grants.push({uid:old.localId,email:previousEmail,enabled:false});
 await setAdminGrants(clients,[grants[0]]);
 // Create a display profile only if this account has none; preserve existing user data.
 const profile=await clients.db.get(`/${clients.base}/users/${user.localId}`,{...clients.safe,resolveOnHTTPError:true});
 if(profile.status===404){
  await clients.db.post(`/${clients.base}:commit`,{writes:[{update:{name:`${clients.base}/users/${user.localId}`,fields:{displayName:{stringValue:'TravelMate Admin'},phone:{stringValue:''},city:{stringValue:''}}},currentDocument:{exists:false},updateTransforms:[{fieldPath:'createdAt',setToServerValue:'REQUEST_TIME'},{fieldPath:'updatedAt',setToServerValue:'REQUEST_TIME'}]}]},clients.safe);
 }else if(profile.status!==200){throw new Error('Could not verify the admin user profile.');}
 const source=await readFile(new URL('../lib/firebase_options.dart',import.meta.url),'utf8');
 const web=source.slice(source.indexOf('static const FirebaseOptions web'));
 const apiKey=web.match(/apiKey:\s*'([^']+)'/)?.[1];
 if(!apiKey)throw new Error('Web Firebase API key could not be read for login verification.');
 const response=await fetch(`https://identitytoolkit.googleapis.com/v1/accounts:signInWithPassword?key=${apiKey}`,{method:'POST',headers:{'Content-Type':'application/json'},body:JSON.stringify({email,password,returnSecureToken:true})});
 const signed=await response.json();
 if(!response.ok||!signed.idToken)throw new Error('Admin email/password login verification failed.');
 const payload=JSON.parse(Buffer.from(signed.idToken.split('.')[1],'base64url').toString());
 if(payload.user_id!==user.localId||payload.admin!==true)throw new Error('Admin login has incorrect claims.');
 const access=await fetch(`https://firestore.googleapis.com/v1/${clients.base}/adminAccess/${user.localId}`,{headers:{Authorization:`Bearer ${signed.idToken}`}});
 const live=await access.json();if(!access.ok||live.fields?.enabled?.booleanValue!==true)throw new Error('The new account cannot read its live admin grant.');
 const query=await fetch(`https://firestore.googleapis.com/v1/${clients.base}:runQuery`,{method:'POST',headers:{Authorization:`Bearer ${signed.idToken}`,'Content-Type':'application/json'},body:JSON.stringify({structuredQuery:{from:[{collectionId:'users'}],limit:1}})});
 if(!query.ok)throw new Error('The new admin cannot access the protected user directory. Deploy the updated rules and repeat verification.');
 // Complete the handover only after proving the replacement login works.
 await setAdminGrants(clients,grants);
 if(old){
  const oldClaims={...JSON.parse(old.customAttributes||'{}'),admin:false};
  await clients.auth.post(`/projects/${project}/accounts:update`,{localId:old.localId,customAttributes:JSON.stringify(oldClaims)},clients.safe);
  const checked=await lookupAccount(clients,project,previousEmail);
  if(JSON.parse(checked.customAttributes||'{}').admin!==false)throw new Error('Previous admin claim removal could not be verified.');
 }
 console.log('Verified: admin email/password sign-in, signed admin claim, live grant, and protected admin data access.');
 console.log('Verified: previous admin claim removed and live grant disabled; personal accounts/data preserved.');
}catch(error){const message=String(error.message??'Admin transfer failed');console.error(password?message.split(password).join('[redacted]'):message);process.exitCode=1;}
finally{password='';}
