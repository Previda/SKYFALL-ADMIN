# Skyfall Admin — Setup (Roblox + Vercel + Firebase/Firestore)

This repo contains:
- `src/` = Roblox code (Rojo)
- `web/` = Skyfall Admin website (Next.js on Vercel) + Firestore storage

## 0) What this system does
- Roblox server **POSTs logs** to the website (`/api/roblox/log`).
- Website **queues commands** (Kick/Ban/etc) into Firestore.
- Roblox server **polls** the website (`/api/roblox/poll`) and executes allowed commands.
- Roblox server **POSTs command results** (`/api/roblox/result`).

Roblox cannot embed the website UI inside the game; the game can only open it externally in a browser.

---

## 1) Create a Firebase project + Firestore
1. Go to Firebase Console and create a project.
2. In the project, enable **Firestore Database**.
   - Start in **Production** mode (recommended).

### Create a Service Account (required)
1. Firebase Console -> Project Settings -> **Service accounts**.
2. Click **Generate new private key**.
3. Download the JSON.

You will use values from that JSON in Vercel env vars:
- `project_id` -> `FIREBASE_PROJECT_ID`
- `client_email` -> `FIREBASE_CLIENT_EMAIL`
- `private_key` -> `FIREBASE_PRIVATE_KEY`

---

## 2) Deploy the website to Vercel
### Create a Vercel project
1. Create a new Vercel project.
2. Set the **Root Directory** to `web/`.
3. Framework preset: **Next.js**.

### Add Vercel Environment Variables
Add these in Vercel -> Project -> Settings -> Environment Variables:

#### Admin login (website)
- `ADMIN_PASSWORD` = your chosen password (keep private)

#### Roblox bridge auth
- `DMG_ROBLOX_SECRET` = a long random secret string
  - Example pattern: 32+ random characters.

#### Firebase Admin
- `FIREBASE_PROJECT_ID` = from service account JSON (`project_id`)
- `FIREBASE_CLIENT_EMAIL` = from JSON (`client_email`)
- `FIREBASE_PRIVATE_KEY` = from JSON (`private_key`)
  - IMPORTANT: keep the `\n` newlines as escaped newlines.
  - If Vercel strips formatting, paste as a single line where newlines are `\n`.

Deploy. After deploy you will get a URL like:
- `https://skyfall-admin.vercel.app`

---

## 3) Configure Roblox to connect to Vercel
### Enable HttpService
Roblox Studio -> Game Settings -> Security:
- Enable **Allow HTTP Requests**

### Set `Config.WebBridge`
Edit: `src/shared/Config.lua`

Set:
- `Config.WebBridge.Enabled = true`
- `Config.WebBridge.BaseUrl = "https://YOUR-VERCEL-URL"`
- `Config.WebBridge.Secret = "SAME_AS_DMG_ROBLOX_SECRET"`

Optional:
- `Config.WebBridge.PollSeconds = 3`
- `Config.WebBridge.SendLogs = true`

You can also restrict what the website is allowed to run using:
- `Config.WebBridgeAllowed`

---

## 4) Local dev (optional, but useful)
From your repo root:

1. Install web dependencies:
   - `npm install`
   (run inside `web/`)

2. Create `web/.env.local` (not committed) with:
```
ADMIN_PASSWORD=your_password
DMG_ROBLOX_SECRET=your_secret
FIREBASE_PROJECT_ID=...
FIREBASE_CLIENT_EMAIL=...
FIREBASE_PRIVATE_KEY="-----BEGIN PRIVATE KEY-----\n...\n-----END PRIVATE KEY-----\n"
```

3. Run:
- `npm run dev`

Open:
- `http://localhost:3000`

---

## 5) Verify it works (checklist)
### Website
- Visit the site
- Enter password
- Click `Refresh Logs`

### Roblox
- Start the game server
- Run a command in DMG (Kick/Heal/etc)
- You should see logs appear on the website after `Refresh Logs`

### Send a command from the website
- In the website UI, set `feature` (ex: `Announce`) and `text`
- Click `Send Command`
- Roblox should execute it within a few seconds (poll interval)

---

## Troubleshooting
- If Roblox can’t reach Vercel: check **HttpService enabled** and that your BaseUrl is correct.
- If Vercel returns 401: secret mismatch. Make sure `Config.WebBridge.Secret` == `DMG_ROBLOX_SECRET`.
- If Firestore fails: verify service account env vars, especially `FIREBASE_PRIVATE_KEY` newline formatting.
