import { NextResponse } from "next/server";
import { assertRobloxSecret } from "@/lib/auth";
import { admin, firestore } from "@/lib/firebaseAdmin";

export async function POST(req: Request) {
  try {
    assertRobloxSecret(req);
    const body = await req.json();

    const id = typeof body.id === "string" ? body.id : null;
    if (!id) return NextResponse.json({ ok: false, message: "Missing id" }, { status: 400 });

    const db = firestore();

    await db.collection("commands").doc(id).set(
      {
        status: "done",
        result: {
          ok: !!body.ok,
          message: typeof body.message === "string" ? body.message : null,
          data: body.data ?? null,
        },
        finishedAt: admin.firestore.FieldValue.serverTimestamp(),
      },
      { merge: true }
    );

    return NextResponse.json({ ok: true });
  } catch (e: any) {
    const msg = e?.message ?? "error";
    const code = msg === "unauthorized" ? 401 : 500;
    return NextResponse.json({ ok: false, message: msg }, { status: code });
  }
}
