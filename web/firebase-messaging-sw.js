// Firebase web configuration matches lib/firebase_options.dart.
// SDK version matches the installed firebase_core_web package.
importScripts('https://www.gstatic.com/firebasejs/11.9.1/firebase-app-compat.js');
importScripts('https://www.gstatic.com/firebasejs/11.9.1/firebase-messaging-compat.js');

firebase.initializeApp({
  "apiKey": "AIzaSyBzaDAOm_m2_eLqMpLG_TGC5N7MtQSAwg8",
  "appId": "1:557894333988:web:e5b8bae1d4e5503fabcab1",
  "messagingSenderId": "557894333988",
  "projectId": "travelmate-app-shubh",
  "authDomain": "travelmate-app-shubh.firebaseapp.com",
  "storageBucket": "travelmate-app-shubh.firebasestorage.app",
  "measurementId": "G-Y2WTCZXFH4"
});

// The Firebase SDK displays background notification messages automatically.
// Avoid manually calling showNotification here, which would duplicate them.
const messaging = firebase.messaging();

// Records genuine background receipt without displaying a duplicate notification.
messaging.onBackgroundMessage((message) => {
  console.info('FCM background message received:', message.messageId,
    message.notification ? message.notification.title : '(data message)');
});
