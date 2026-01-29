import { NextResponse } from "next/server";
import { assertAdminPassword } from "@/lib/auth";
import { admin, firestore } from "@/lib/firebaseAdmin";

export async function POST(req: Request) {
  try {
    assertAdminPassword(req);
    const body = await req.json();

    const placeId = typeof body.placeId === "number" ? body.placeId : null;
    const feature = typeof body.feature === "string" ? body.feature : null;
    const args = body.args && typeof body.args === "object" ? body.args : {};

    if (!feature) {
      return NextResponse.json({ ok: false, message: "Missing feature" }, { status: 400 });
    }

    const db = firestore();
    const ref = await db.collection("commands").add({
      placeId,
      feature,
      args,
      byUserId: null,
      status: "pending",
      createdAt: admin.firestore.FieldValue.serverTimestamp(),
    });

    return NextResponse.json({ ok: true, id: ref.id });
  } catch (e: any) {
    const msg = e?.message ?? "error";
    const code = msg === "unauthorized" ? 401 : 500;
    return NextResponse.json({ ok: false, message: msg }, { status: code });
  }
}
