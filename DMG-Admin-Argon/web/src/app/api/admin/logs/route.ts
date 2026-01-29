import { NextResponse } from "next/server";
import { assertAdminPassword } from "@/lib/auth";
import { firestore } from "@/lib/firebaseAdmin";

export async function POST(req: Request) {
  try {
    assertAdminPassword(req);
    const body = await req.json();
    const placeId = typeof body.placeId === "number" ? body.placeId : null;
    const limit = typeof body.limit === "number" ? Math.min(Math.max(body.limit, 1), 250) : 120;

    const db = firestore();

    let q = db.collection("logs").orderBy("createdAt", "desc").limit(limit);
    if (placeId) q = q.where("placeId", "==", placeId);

    const snap = await q.get();

    const logs = snap.docs
      .map((d: any) => d.data())
      .map((d: any) => (d && typeof d === "object" ? d.entry : null))
      .filter(Boolean);

    return NextResponse.json({ ok: true, logs });
  } catch (e: any) {
    const msg = e?.message ?? "error";
    const code = msg === "unauthorized" ? 401 : 500;
    return NextResponse.json({ ok: false, message: msg, logs: [] }, { status: code });
  }
}
