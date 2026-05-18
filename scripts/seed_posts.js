// One-shot seed: create 2 demo posts under a given customer uid.
//
// Usage:
//   1. Download a Firebase service-account JSON from
//      https://console.firebase.google.com/project/integrated-project-ii-group-iv/settings/serviceaccounts/adminsdk
//      Save it as `scripts/service-account.json` (gitignored).
//   2. cd scripts && npm install firebase-admin
//   3. node seed_posts.js
//
// Edits 2 docs under `posts/` with owner sTX6GFC5ajSA4KSyPoyV88vo6W52.

const admin = require('firebase-admin');
const serviceAccount = require('./service-account.json');

admin.initializeApp({
  credential: admin.credential.cert(serviceAccount),
});

const db = admin.firestore();
const OWNER = 'sTX6GFC5ajSA4KSyPoyV88vo6W52';

const posts = [
  {
    ownerUid: OWNER,
    title: 'iPhone 12 — cracked screen, touch works',
    description:
      'Dropped on tile. Top-left starburst crack + dead pixel cluster. ' +
      'Touch + FaceID still work. Need screen replacement.',
    category: 'repair',
    tagId: 'phone',
    photos: [],
    priceMin: 40,
    priceMax: 80,
    city: 'Bangkok',
    status: 'open',
    createdAt: admin.firestore.FieldValue.serverTimestamp(),
    updatedAt: admin.firestore.FieldValue.serverTimestamp(),
  },
  {
    ownerUid: OWNER,
    title: 'Vintage city bike (frame needs love)',
    description:
      'Old steel frame, rust on chainstay. Wheels true, brakes fine. ' +
      'Selling cheap if you can refurbish.',
    category: 'sell',
    tagId: 'bicycle',
    photos: [],
    priceMin: 65,
    priceMax: 65,
    city: 'Bangkok',
    status: 'open',
    createdAt: admin.firestore.FieldValue.serverTimestamp(),
    updatedAt: admin.firestore.FieldValue.serverTimestamp(),
  },
];

(async () => {
  for (const p of posts) {
    const ref = await db.collection('posts').add(p);
    console.log(`created posts/${ref.id} — ${p.title}`);
  }
  console.log('done.');
  process.exit(0);
})().catch((e) => {
  console.error(e);
  process.exit(1);
});
