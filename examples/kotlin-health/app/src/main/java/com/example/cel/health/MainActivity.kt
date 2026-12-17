// SPDX-License-Identifier: Apache-2.0 OR MIT
// Copyright (C) 2026 Hsin-Hsien Lee
package com.example.cel.health

import android.app.Activity
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.ServiceConnection
import android.os.Bundle
import android.os.IBinder
import android.util.Log
import android.widget.Button
import android.widget.LinearLayout
import android.widget.ScrollView
import android.widget.TextView
import com.coreedgelab.cel.health.ICelHealth
import com.coreedgelab.cel.health.ManagedRequest
import com.coreedgelab.cel.health.RequestResult
import java.util.concurrent.Executors

/**
 * Minimal ICelHealth client: read this app's own state, and ask to become a managed app.
 * Any app can use ICelHealth; it only ever answers about the calling app (the platform knows who is calling).
 * No method throws for a refusal: look at status and reason. Output goes to the screen and to logcat (tag CelExample).
 *
 * Optional for scripts: start with `--es action request_bg` or `--es action request_fg` to send a request on start.
 */
class MainActivity : Activity() {
    companion object {
        const val TAG = "CelExample"
        const val PLATFORM = "com.coreedgelab.celshell"
        const val ACTION = "com.coreedgelab.cel.health.ICelHealth"
    }

    private lateinit var out: TextView
    private val worker = Executors.newSingleThreadExecutor()
    @Volatile private var health: ICelHealth? = null
    private var bound = false
    private var startAction: String? = null

    private fun say(line: String) {
        Log.i(TAG, line)
        runOnUiThread { out.append(line + "\n") }
    }

    private val connection = object : ServiceConnection {
        override fun onServiceConnected(name: ComponentName, binder: IBinder) {
            health = ICelHealth.Stub.asInterface(binder)
            call { api ->
                readOnce(api)
                when (startAction) {
                    "request_bg" -> request(api, ICelHealth.ROLE_BACKGROUND)
                    "request_fg" -> request(api, ICelHealth.ROLE_FOREGROUND)
                }
                startAction = null
            }
        }
        override fun onServiceDisconnected(name: ComponentName) {
            health = null
            say("platform service disconnected; waiting for it to come back")
        }
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        startAction = intent.getStringExtra("action")
        out = TextView(this).apply { textSize = 14f }
        val column = LinearLayout(this).apply { orientation = LinearLayout.VERTICAL; setPadding(32, 32, 32, 32) }
        fun button(label: String, action: (ICelHealth) -> Unit) =
            column.addView(Button(this).apply { text = label; setOnClickListener { call(action) } })
        button("Read again") { readOnce(it) }
        button("Ask to be managed (background)") { request(it, ICelHealth.ROLE_BACKGROUND) }
        button("Ask to be managed (on screen)") { request(it, ICelHealth.ROLE_FOREGROUND) }
        column.addView(out)
        setContentView(ScrollView(this).apply { addView(column) })
        bound = bindService(Intent(ACTION).setPackage(PLATFORM), connection, Context.BIND_AUTO_CREATE)
        if (!bound) say("bindService returned false: no Kahlali platform with ICelHealth on this device (needs 1.1 or later)")
    }

    /** Binder calls go to a background thread. */
    private fun call(action: (ICelHealth) -> Unit) {
        worker.execute {
            val api = health ?: return@execute say("not connected to the platform")
            try { action(api) } catch (e: android.os.RemoteException) { say("platform call failed: $e") }
        }
    }

    private fun readOnce(api: ICelHealth) {
        say("ICelHealth: device implements v${api.interfaceVersion}, this app was built against v${ICelHealth.VERSION}")
        val c = api.capabilities
        say("capabilities: ${statusName(c.status)}${c.reason?.let { " $it" } ?: ""} readSelf=${c.canReadSelf} " +
            "requestManaged=${c.canRequestManaged} limitedBy=${c.requestLimitedBy ?: "-"} wouldAutoApprove=${c.wouldAutoApprove}")
        val s = api.selfStatus
        if (s.status != ICelHealth.STATUS_APPLIED) return say("self: ${statusName(s.status)} ${s.reason}")
        say("self: package=${s.packageName} managed=${s.managed} role=${s.role.ifEmpty { "-" }} locked=${s.locked} " +
            "lockTaskActive=${s.lockTaskActive} supervised=${s.supervised} stopped=${s.stopped} coolingDown=${s.coolingDown} " +
            "gaveUp=${s.gaveUp} relaunchCount=${s.relaunchCount}")
        say("request: ${s.request}" + (s.requestId?.let { " id=$it role=${s.requestRole}" } ?: "") +
            (s.requestReason?.let { " reason=$it" } ?: "") + retry(s.retryAfterMs))
    }

    private fun request(api: ICelHealth, role: String) {
        val r: RequestResult = api.requestManaged(ManagedRequest().apply {
            this.role = role
            note = "Kahlali example: please keep me running"   // shown to the admin; at most 100 characters
        })
        say("requestManaged($role) -> ${statusName(r.status)} ${r.reason ?: ""} state=${r.state}" +
            (r.requestId?.let { " id=$it" } ?: "") + retry(r.retryAfterMs))
        // APPLIED: managed now (already, or approved automatically). PENDING: an admin decides in the console.
        // DENIED: look at reason (recently_denied, rate_limited, ...) and retryAfterMs.
    }

    private fun retry(ms: Long) = if (ms > 0) ", try again in ${ms / 1000 + 1} s" else ""

    private fun statusName(s: Int) = when (s) {
        ICelHealth.STATUS_APPLIED -> "APPLIED"
        ICelHealth.STATUS_PENDING -> "PENDING"
        ICelHealth.STATUS_DENIED -> "DENIED"
        ICelHealth.STATUS_UNSUPPORTED -> "UNSUPPORTED"
        ICelHealth.STATUS_INVALID -> "INVALID"
        else -> "ERROR"
    }

    override fun onDestroy() {
        worker.shutdown()
        if (bound) unbindService(connection)
        super.onDestroy()
    }
}
