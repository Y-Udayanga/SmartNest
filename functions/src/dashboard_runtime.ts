import { getApps, initializeApp } from 'firebase-admin/app';
import { setGlobalOptions } from 'firebase-functions/v2';

if (getApps().length === 0) initializeApp();
setGlobalOptions({
  region: 'us-central1',
  maxInstances: 5,
  invoker: 'public',
  serviceAccount: 'firebase-adminsdk-fbsvc@poetic-nova-514015-q5.iam.gserviceaccount.com',
});
