import admin from "firebase-admin";
import { getOptionalEnv, requireEnv } from "./env";

let app: admin.app.App | null = null;

function init() {
  if (app) return app;

  const projectId = requireEnv("FIREBASE_PROJECT_ID");
  const clientEmail = requireEnv("FIREBASE_CLIENT_EMAIL");
  const rawPrivateKey = requireEnv("FIREBASE_PRIVATE_KEY");
  const privateKey = rawPrivateKey.replace(/\\n/g, "\n");

  app = admin.initializeApp({
    credential: admin.credential.cert({
      projectId,
      clientEmail,
      privateKey,
    }),
    projectId,
  });

  const db = admin.firestore();
  const emulatorHost = getOptionalEnv("FIRESTORE_EMULATOR_HOST");
  if (emulatorHost) {
    db.settings({ host: emulatorHost, ssl: false });
  }

  return app;
}

export function firestore() {
  init();
  return admin.firestore();
}

export { admin };
