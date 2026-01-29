"use client";

import { useEffect, useMemo, useState } from "react";

type LogEntry = {
  ts?: number;
  level?: string;
  by?: string;
  message?: string;
  data?: any;
};

type CommandDraft = {
  feature: string;
  targetUserId?: number;
  text?: string;
  fullscreen?: boolean;
};

function time(ts?: number) {
  if (!ts) return "";
  try {
    return new Date(ts * 1000).toLocaleString();
  } catch {
    return "";
  }
}

export default function Home() {
  const [password, setPassword] = useState("");
  const [placeId, setPlaceId] = useState("");
  const [logs, setLogs] = useState<LogEntry[]>([]);
  const [loading, setLoading] = useState(false);
  const [err, setErr] = useState<string | null>(null);

  const [draft, setDraft] = useState<CommandDraft>({ feature: "Kick" });

  useEffect(() => {
    const p = localStorage.getItem("skyfall_admin_pw");
    if (p) setPassword(p);
    const pid = localStorage.getItem("skyfall_place_id");
    if (pid) setPlaceId(pid);
  }, []);

  const headers = useMemo(() => {
    const h: Record<string, string> = { "Content-Type": "application/json" };
    if (password) h["x-admin-password"] = password;
    return h;
  }, [password]);

  async function saveCreds() {
    localStorage.setItem("skyfall_admin_pw", password);
    localStorage.setItem("skyfall_place_id", placeId);
  }

  async function fetchLogs() {
    setLoading(true);
    setErr(null);
    try {
      await saveCreds();
      const res = await fetch("/api/admin/logs", {
        method: "POST",
        headers,
        body: JSON.stringify({ placeId: placeId ? Number(placeId) : undefined, limit: 120 }),
      });
      if (!res.ok) throw new Error(`HTTP ${res.status}`);
      const json = await res.json();
      setLogs(Array.isArray(json.logs) ? json.logs : []);
    } catch (e: any) {
      setErr(e?.message ?? String(e));
    } finally {
      setLoading(false);
    }
  }

  async function sendCommand() {
    setLoading(true);
    setErr(null);
    try {
      await saveCreds();
      const args: any = {};
      if (draft.targetUserId) args.targetUserId = draft.targetUserId;
      if (draft.text) args.text = draft.text;
      if (draft.feature === "Announce") {
        args.fullscreen = !!draft.fullscreen;
      }

      const res = await fetch("/api/admin/command", {
        method: "POST",
        headers,
        body: JSON.stringify({
          placeId: placeId ? Number(placeId) : undefined,
          feature: draft.feature,
          args,
        }),
      });

      if (!res.ok) {
        const txt = await res.text();
        throw new Error(txt || `HTTP ${res.status}`);
      }

      const json = await res.json();
      if (!json?.ok) throw new Error(json?.message || "Failed");
    } catch (e: any) {
      setErr(e?.message ?? String(e));
    } finally {
      setLoading(false);
    }
  }

  return (
    <div
      style={{
        minHeight: "100vh",
        background: "radial-gradient(1200px 800px at 15% 10%, rgba(76, 110, 245, 0.18), transparent 55%), radial-gradient(900px 700px at 80% 15%, rgba(99, 230, 190, 0.14), transparent 55%), #06070a",
        color: "#eef2ff",
      }}
    >
      <div style={{ maxWidth: 1100, margin: "0 auto", padding: "28px 18px 60px" }}>
        <div style={{ display: "flex", alignItems: "baseline", justifyContent: "space-between", gap: 16 }}>
          <div>
            <div style={{ fontSize: 28, fontWeight: 720, letterSpacing: -0.6 }}>Skyfall Admin</div>
            <div style={{ color: "rgba(238,242,255,0.68)", marginTop: 6 }}>Skyfall Roblox Administration</div>
          </div>
          <div style={{ color: "rgba(238,242,255,0.55)", fontSize: 12 }}>MVP Password Auth</div>
        </div>

        <div style={{ display: "grid", gridTemplateColumns: "1fr", gap: 14, marginTop: 18 }}>
          <div
            style={{
              border: "1px solid rgba(255,255,255,0.08)",
              borderRadius: 16,
              background: "rgba(255,255,255,0.04)",
              backdropFilter: "blur(14px)",
              padding: 16,
              display: "grid",
              gridTemplateColumns: "1fr 1fr auto",
              gap: 10,
              alignItems: "center",
            }}
          >
            <input
              value={placeId}
              onChange={(e) => setPlaceId(e.target.value)}
              placeholder="PlaceId (optional but recommended)"
              style={{
                height: 40,
                borderRadius: 12,
                border: "1px solid rgba(255,255,255,0.10)",
                background: "rgba(10,12,18,0.65)",
                color: "#eef2ff",
                padding: "0 12px",
                outline: "none",
              }}
            />
            <input
              type="password"
              value={password}
              onChange={(e) => setPassword(e.target.value)}
              placeholder="Admin password"
              style={{
                height: 40,
                borderRadius: 12,
                border: "1px solid rgba(255,255,255,0.10)",
                background: "rgba(10,12,18,0.65)",
                color: "#eef2ff",
                padding: "0 12px",
                outline: "none",
              }}
            />
            <button
              onClick={fetchLogs}
              disabled={loading || !password}
              style={{
                height: 40,
                borderRadius: 12,
                border: "1px solid rgba(255,255,255,0.10)",
                background: loading ? "rgba(255,255,255,0.06)" : "rgba(99,102,241,0.24)",
                color: "#eef2ff",
                padding: "0 14px",
                cursor: loading ? "not-allowed" : "pointer",
                fontWeight: 650,
              }}
            >
              {loading ? "Working…" : "Refresh Logs"}
            </button>
          </div>

          <div style={{ display: "grid", gridTemplateColumns: "1fr 1fr", gap: 14 }}>
            <div
              style={{
                border: "1px solid rgba(255,255,255,0.08)",
                borderRadius: 16,
                background: "rgba(255,255,255,0.04)",
                backdropFilter: "blur(14px)",
                padding: 16,
              }}
            >
              <div style={{ fontWeight: 720, marginBottom: 10 }}>Command</div>
              <div style={{ display: "grid", gap: 10 }}>
                <select
                  value={draft.feature}
                  onChange={(e) => setDraft((d: CommandDraft) => ({ ...d, feature: e.target.value }))}
                  style={{
                    height: 40,
                    borderRadius: 12,
                    border: "1px solid rgba(255,255,255,0.10)",
                    background: "rgba(10,12,18,0.65)",
                    color: "#eef2ff",
                    padding: "0 10px",
                    outline: "none",
                  }}
                >
                  {[
                    "Kick",
                    "Warn",
                    "Ban",
                    "Unban",
                    "Announce",
                    "Freeze",
                    "Unfreeze",
                    "Bring",
                    "Goto",
                    "Respawn",
                    "Jail",
                    "Unjail",
                    "SetWalkSpeed",
                    "SetJumpPower",
                    "Heal",
                    "Kill",
                  ].map((k) => (
                    <option key={k} value={k}>
                      {k}
                    </option>
                  ))}
                </select>

                <input
                  value={draft.targetUserId ?? ""}
                  onChange={(e) =>
                    setDraft((d: CommandDraft) => ({
                      ...d,
                      targetUserId: e.target.value ? Number(e.target.value) : undefined,
                    }))
                  }
                  placeholder="Target UserId (optional for Announce)"
                  style={{
                    height: 40,
                    borderRadius: 12,
                    border: "1px solid rgba(255,255,255,0.10)",
                    background: "rgba(10,12,18,0.65)",
                    color: "#eef2ff",
                    padding: "0 12px",
                    outline: "none",
                  }}
                />

                <input
                  value={draft.text ?? ""}
                  onChange={(e) => setDraft((d: CommandDraft) => ({ ...d, text: e.target.value }))}
                  placeholder={draft.feature === "Announce" ? "Announcement text" : "Text / Reason (optional)"}
                  style={{
                    height: 40,
                    borderRadius: 12,
                    border: "1px solid rgba(255,255,255,0.10)",
                    background: "rgba(10,12,18,0.65)",
                    color: "#eef2ff",
                    padding: "0 12px",
                    outline: "none",
                  }}
                />

                {draft.feature === "Announce" ? (
                  <label style={{ display: "flex", alignItems: "center", gap: 10, color: "rgba(238,242,255,0.70)" }}>
                    <input
                      type="checkbox"
                      checked={!!draft.fullscreen}
                      onChange={(e) => setDraft((d: CommandDraft) => ({ ...d, fullscreen: e.target.checked }))}
                    />
                    Fullscreen
                  </label>
                ) : null}

                <button
                  onClick={sendCommand}
                  disabled={loading || !password || !draft.feature}
                  style={{
                    height: 40,
                    borderRadius: 12,
                    border: "1px solid rgba(255,255,255,0.10)",
                    background: loading ? "rgba(255,255,255,0.06)" : "rgba(34,197,94,0.18)",
                    color: "#eef2ff",
                    padding: "0 14px",
                    cursor: loading ? "not-allowed" : "pointer",
                    fontWeight: 650,
                  }}
                >
                  {loading ? "Working…" : "Send Command"}
                </button>
              </div>

              {err ? (
                <div style={{ marginTop: 12, color: "rgba(248,113,113,0.95)", fontSize: 13 }}>{err}</div>
              ) : null}
            </div>

            <div
              style={{
                border: "1px solid rgba(255,255,255,0.08)",
                borderRadius: 16,
                background: "rgba(255,255,255,0.04)",
                backdropFilter: "blur(14px)",
                padding: 16,
              }}
            >
              <div style={{ fontWeight: 720, marginBottom: 10 }}>Activity</div>
              <div style={{ display: "grid", gap: 10 }}>
                <div style={{ color: "rgba(238,242,255,0.68)", fontSize: 13 }}>
                  This view reads the last logs your Roblox server sent to Vercel.
                </div>
                <div style={{ color: "rgba(238,242,255,0.50)", fontSize: 12 }}>
                  Tip: Set `Config.WebBridge.Enabled = true` + `BaseUrl` + `Secret` on Roblox.
                </div>
              </div>
            </div>
          </div>

          <div
            style={{
              border: "1px solid rgba(255,255,255,0.08)",
              borderRadius: 16,
              background: "rgba(255,255,255,0.04)",
              backdropFilter: "blur(14px)",
              padding: 16,
            }}
          >
            <div style={{ display: "flex", justifyContent: "space-between", alignItems: "baseline", gap: 10 }}>
              <div style={{ fontWeight: 720 }}>Logs</div>
              <div style={{ color: "rgba(238,242,255,0.45)", fontSize: 12 }}>{logs.length} items</div>
            </div>

            <div style={{ marginTop: 12, display: "grid", gap: 8 }}>
              {logs.length === 0 ? (
                <div style={{ color: "rgba(238,242,255,0.58)", fontSize: 13 }}>No logs yet.</div>
              ) : null}

              {logs.map((l: LogEntry, idx: number) => (
                <div
                  key={idx}
                  style={{
                    border: "1px solid rgba(255,255,255,0.06)",
                    borderRadius: 12,
                    background: "rgba(10,12,18,0.55)",
                    padding: "10px 12px",
                  }}
                >
                  <div style={{ display: "flex", justifyContent: "space-between", gap: 10 }}>
                    <div style={{ fontWeight: 650, letterSpacing: -0.2 }}>
                      {(l.level || "log").toUpperCase()} — {l.message || ""}
                    </div>
                    <div style={{ color: "rgba(238,242,255,0.45)", fontSize: 12 }}>{time(l.ts)}</div>
                  </div>
                  <div style={{ color: "rgba(238,242,255,0.60)", fontSize: 13, marginTop: 6 }}>
                    {l.by ? `by ${l.by}` : ""}
                  </div>
                  {l.data ? (
                    <pre
                      style={{
                        margin: "10px 0 0",
                        color: "rgba(238,242,255,0.60)",
                        fontSize: 12,
                        lineHeight: 1.4,
                        whiteSpace: "pre-wrap",
                        wordBreak: "break-word",
                      }}
                    >
                      {JSON.stringify(l.data, null, 2)}
                    </pre>
                  ) : null}
                </div>
              ))}
            </div>
          </div>
        </div>
      </div>
    </div>
  );
}
