import { requireEnv } from "./env";

export function assertAdminPassword(req: Request) {
  const expected = requireEnv("ADMIN_PASSWORD");
  const provided = req.headers.get("x-admin-password");
  if (!provided || provided !== expected) {
    throw new Error("unauthorized");
  }
}

export function assertRobloxSecret(req: Request) {
  const expected = requireEnv("DMG_ROBLOX_SECRET");
  const provided = req.headers.get("x-dmg-secret");
  if (!provided || provided !== expected) {
    throw new Error("unauthorized");
  }
}
