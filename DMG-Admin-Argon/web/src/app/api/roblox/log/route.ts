import { NextResponse } from "next/server";
import { assertRobloxSecret } from "@/lib/auth";
import { firestore } from "@/lib/firebaseAdmin";

export async function POST(req: Request) {
  try {
    assertRobloxSecret(req);
    const body = await req.json();

    const placeId = typeof body.placeId === "number" ? body.placeId : undefined;
    const jobId = typeof body.jobId === "string" ? body.jobId : undefined;
    const entry = body.entry;

    if (!entry || typeof entry !== "object") {
      return NextResponse.json({ ok: false, message: "Invalid entry" }, { status: 400 });
    }

    const db = firestore();
    await db.collection("logs").add({
      placeId: placeId ?? null,
      jobId: jobId ?? null,
      entry,
      createdAt: new Date(),
    });

    return NextResponse.json({ ok: true });
  } catch (e: any) {
    const msg = e?.message ?? "error";
    const code = msg === "unauthorized" ? 401 : 500;
    return NextResponse.json({ ok: false, message: msg }, { status: code });
  }
}
