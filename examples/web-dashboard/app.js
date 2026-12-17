// SPDX-License-Identifier: Apache-2.0 OR MIT
// Copyright (C) 2026 Hsin-Hsien Lee
//
// Minimal Kahlali dashboard: sign in, keep the token fresh, show device and managed-app status, follow the live
// status stream (server-sent events) and run one safe action (network test). Plain browser JavaScript, no framework.
// All requests go to the same origin (/api/v1/…); serve.py forwards them to the device.
"use strict";

const API = "/api/v1/";
let token = null;            // kept in memory only: a reload signs you out
let refreshTimer = null;
let streamAbort = null;

const $ = (id) => document.getElementById(id);
function show(id, on) { $(id).hidden = !on; }
function say(msg, isError) { const m = $("message"); m.textContent = msg; m.className = isError ? "error" : ""; }

class ApiError extends Error {
  constructor(status, body) { super(`HTTP ${status} ${body && body.error ? body.error : ""}`); this.status = status; this.body = body || {}; }
}

// One place for every call: adds the token, turns errors into ApiError, sends you back to sign-in on 401.
async function api(method, path, body) {
  const headers = { "Content-Type": "application/json" };
  if (token) headers.Authorization = "Bearer " + token;
  const r = await fetch(API + path, { method, headers, body: body === undefined ? undefined : JSON.stringify(body) });
  const text = await r.text();
  let data = null;
  try { data = text ? JSON.parse(text) : null; } catch (e) { data = { error: text }; }
  if (!r.ok) {
    if (r.status === 401 && path !== "auth/login") signedOut("Session ended (HTTP 401). Sign in again.");
    throw new ApiError(r.status, data);
  }
  return data;
}

// What an error means for the person in front of the screen.
function explain(e) {
  if (!(e instanceof ApiError)) return "Device unreachable: " + e.message;
  const err = e.body.error || "";
  if (e.status === 403 && err.startsWith("forbidden")) return `Your account's role may not do this (${err}). Use an account with a role that may, for example engineer.`;
  if (e.status === 403) return `Not allowed right now: ${err}`;   // e.g. password_change_required, read_only_locked
  if (e.status === 409 && err === "managed_by_host") return "In the container edition the host manages this; change it on the host.";
  if (e.status === 501) return "Not available in this edition.";
  if (e.status === 429) return `Too many failed sign-ins. Try again in ${e.body.retry_after} s.`;
  return `${e.status}: ${err}`;
}

function keepToken(o) {
  token = o.token;
  clearTimeout(refreshTimer);
  // Renew well before it expires (the token lives o.expires_in seconds, 12 hours by default).
  const inMs = Math.max(60, o.expires_in - 600) * 1000;
  refreshTimer = setTimeout(async () => {
    try { keepToken(await api("POST", "auth/refresh")); } catch (e) { say("Token renewal failed: " + explain(e), true); }
  }, inMs);
}

async function signIn(ev) {
  ev.preventDefault();
  try {
    const o = await api("POST", "auth/login", { user: $("user").value, pass: $("pass").value });
    $("pass").value = "";
    keepToken(o);
    $("who").textContent = `${o.user} (${o.role})`;
    show("login", false); show("dash", true); say("");
    await loadOnce();
    follow();
  } catch (e) { say("Sign-in failed: " + (e.status === 401 ? "wrong user name or password." : explain(e)), true); }
}

function signedOut(msg) {
  token = null;
  clearTimeout(refreshTimer);
  if (streamAbort) streamAbort.abort();
  show("dash", false); show("login", true);
  if (msg) say(msg, true);
}

async function signOut() {
  try { await api("POST", "auth/logout"); } catch (e) { /* the token is dropped either way */ }
  signedOut("");
}

function rows(tbody, pairs) {
  const t = $(tbody); t.replaceChildren();
  for (const [k, v] of pairs) {
    const tr = document.createElement("tr");
    const th = document.createElement("th"); th.textContent = k;
    const td = document.createElement("td"); td.textContent = v === undefined || v === null ? "-" : String(v);
    tr.append(th, td); t.append(tr);
  }
}

async function loadOnce() {
  try {
    const d = await api("GET", "device");
    rows("device", [["Model", d.model], ["Manufacturer", d.manufacturer], ["Version", d.version], ["Serial", d.serial]]);
  } catch (e) { rows("device", [["Error", explain(e)]]); }
  try {
    const m = await api("GET", "managed");
    // Read fields defensively: GET managed is not in the add-only customer contract yet.
    const pairs = m.packages.length ? m.packages.map((p) => [p.pkg,
        (p.running ? "running" : "not running") + (p.installed === false ? ", not installed" : "") +
        (p.supervisor && p.supervisor.relaunch_count !== undefined ? `, restarted ${p.supervisor.relaunch_count}×` : "") +
        (p.supervisor && p.supervisor.stopped ? ", stopped on purpose" : "")])
      : [["Managed app", "none set"]];
    pairs.push(["Foreground", m.foreground]);
    rows("managed", pairs);
  } catch (e) { rows("managed", [["Error", explain(e)]]); }
}

function renderStatus(s) {
  rows("status", [["Uptime", Math.round(s.uptime_ms / 1000) + " s"], ["CPU", s.cpu_pct + " %"], ["Temperature", s.temp_c >= 0 ? s.temp_c + " °C" : "not available"],
                  ["Memory available", s.mem_avail_mb !== undefined ? s.mem_avail_mb + " MB" : undefined],
                  ["Internet", s.inet_online === undefined ? undefined : (s.inet_online ? "online via " + s.inet_via : "offline")]]);
  $("updated").textContent = new Date().toLocaleTimeString();
}

// Live status: GET /api/v1/events is a server-sent event stream; each "data:" line is the same JSON as GET status.
// fetch() is used instead of EventSource because it can send the Authorization header (and so always uses the
// current token); see the manual for the EventSource + cookie alternative.
async function follow() {
  while (token) {
    streamAbort = new AbortController();
    try {
      const r = await fetch(API + "events", { headers: { Authorization: "Bearer " + token }, signal: streamAbort.signal });
      if (r.status === 401) { signedOut("Session ended (HTTP 401). Sign in again."); return; }
      if (!r.ok) throw new Error("HTTP " + r.status);
      $("live").textContent = "live";
      const reader = r.body.pipeThrough(new TextDecoderStream()).getReader();
      let buf = "";
      for (;;) {
        const { value, done } = await reader.read();
        if (done) break;
        buf += value;
        let i;
        while ((i = buf.indexOf("\n\n")) >= 0) {            // one event ends with a blank line
          const event = buf.slice(0, i); buf = buf.slice(i + 2);
          const data = event.split("\n").filter((l) => l.startsWith("data: ")).map((l) => l.slice(6)).join("\n");
          if (data) renderStatus(JSON.parse(data));
        }
      }
    } catch (e) {
      if (e.name === "AbortError") return;
    }
    $("live").textContent = "reconnecting";
    await new Promise((res) => setTimeout(res, 3000));     // the device restarted or the network dropped: try again
  }
}

// A safe action: the network test changes nothing on the device. Default target: see the manual.
async function netTest() {
  const out = $("nettest"); out.textContent = "running…";
  try {
    const r = await api("POST", "net-test", {});
    const c = r.connect || {};
    out.textContent = `${r.host}:${r.port} via ${r.network && r.network.via}: ${c.ok}/${c.tries} connected` +
                      (c.avg_ms !== undefined ? `, average ${c.avg_ms} ms` : "") + ` (${c.level})`;
  } catch (e) { out.textContent = explain(e); }
}

$("login").addEventListener("submit", signIn);
$("logout").addEventListener("click", signOut);
$("run-nettest").addEventListener("click", netTest);
