import { NextResponse } from "next/server";
import { assertRobloxSecret } from "@/lib/auth";
import { admin, firestore } from "@/lib/firebaseAdmin";

type CommandDoc = {
  id?: string;
  placeId?: number | null;
  feature?: string;
  args?: any;
  byUserId?: number | null;
  status?: "pending" | "claimed" | "done";
  createdAt?: any;
  claimedAt?: any;
};

export async function POST(req: Request) {
  try {
    assertRobloxSecret(req);
    const body = await req.json();

    const placeId = typeof body.placeId === "number" ? body.placeId : undefined;

    const db = firestore();

    let q = db.collection("commands").where("status", "==", "pending").orderBy("createdAt", "asc").limit(10);
    if (placeId) q = q.where("placeId", "==", placeId);

    const snap = await q.get();

    const commands: any[] = [];

    for (const doc of snap.docs) {
      const d = doc.data() as CommandDoc;
      commands.push({
        id: doc.id,
        feature: d.feature,
        args: d.args ?? {},
        byUserId: d.byUserId ?? undefined,
      });

      await doc.ref.update({
        status: "claimed",
        claimedAt: admin.firestore.FieldValue.serverTimestamp(),
      });
    }

    return NextResponse.json({ ok: true, commands });
  } catch (e: any) {
    const msg = e?.message ?? "error";
    const code = msg === "unauthorized" ? 401 : 500;
    return NextResponse.json({ ok: false, message: msg, commands: [] }, { status: code });
  }
}
