// SPDX-License-Identifier: Apache-2.0 OR MIT
// Copyright (C) 2026 Hsin-Hsien Lee
package com.example.cel.device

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
import com.coreedgelab.cel.device.ApplyResult
import com.coreedgelab.cel.device.ICelDevice
import com.coreedgelab.cel.device.IdResult
import java.util.concurrent.Executors

/**
 * Minimal ICelDevice client: your own managed / locked state, device identifiers, restart, clock and time zone.
 * These are functions standard Android gives to a Device Owner; Kahlali has them wired up for managed apps.
 * No method throws for a refusal: look at status and reason. Output goes to the screen and to logcat (tag CelExample).
 */
class MainActivity : Activity() {
    companion object {
        const val TAG = "CelExample"
        const val PLATFORM = "com.coreedgelab.celshell"
        const val ACTION = "com.coreedgelab.cel.device.ICelDevice"
    }

    private lateinit var out: TextView
    private val worker = Executors.newSingleThreadExecutor()
    @Volatile private var device: ICelDevice? = null
    private var bound = false

    private fun say(line: String) {
        Log.i(TAG, line)
        runOnUiThread { out.append(line + "\n") }
    }

    private val connection = object : ServiceConnection {
        override fun onServiceConnected(name: ComponentName, binder: IBinder) {
            device = ICelDevice.Stub.asInterface(binder)
            call { readOnce(it) }
        }
        override fun onServiceDisconnected(name: ComponentName) {
            device = null
            say("platform service disconnected; waiting for it to come back")
        }
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        out = TextView(this).apply { textSize = 14f }
        val column = LinearLayout(this).apply { orientation = LinearLayout.VERTICAL; setPadding(32, 32, 32, 32) }
        fun button(label: String, action: (ICelDevice) -> Unit) =
            column.addView(Button(this).apply { text = label; setOnClickListener { call(action) } })
        button("Read again") { readOnce(it) }
        button("Automatic time off") { show("setAutoTime(false)", it.setAutoTime(false)) }
        button("Automatic time on") { show("setAutoTime(true)", it.setAutoTime(true)) }
        button("Clock + 1 minute") { show("setTime(now + 1 min)", it.setTime(System.currentTimeMillis() + 60_000)) }
        button("Time zone Asia/Taipei") { show("setTimeZone(Asia/Taipei)", it.setTimeZone("Asia/Taipei")) }
        button("Restart the device") { show("reboot", it.reboot()) }
        column.addView(out)
        setContentView(ScrollView(this).apply { addView(column) })
        bound = bindService(Intent(ACTION).setPackage(PLATFORM), connection, Context.BIND_AUTO_CREATE)
        if (!bound) say("bindService returned false: no Kahlali platform with ICelDevice on this device")
    }

    /** Binder calls go to a background thread. */
    private fun call(action: (ICelDevice) -> Unit) {
        worker.execute {
            val api = device ?: return@execute say("not connected to the platform")
            try { action(api) } catch (e: android.os.RemoteException) { say("platform call failed: $e") }
        }
    }

    private fun readOnce(api: ICelDevice) {
        say("ICelDevice: device implements v${api.interfaceVersion}, this app was built against v${ICelDevice.VERSION}")
        val self = api.selfState
        if (self.status != ICelDevice.STATUS_APPLIED) {
            say("NOT AUTHORIZED (${self.reason}): make $packageName a managed app in the console. " +
                "An API allowlist entry alone is not enough for ICelDevice.")
            return
        }
        say("self: managed=${self.managed} role=${self.role} locked=${self.locked} lockTaskActive=${self.lockTaskActive}")

        // Decide which controls to show from the capabilities, never from the device model.
        val c = api.capabilities
        say("capabilities: reboot=${c.canReboot} serial=${c.canReadSerial} imei=${c.canReadImei} wifiMac=${c.canReadWifiMac} " +
            "time=${c.canSetTime} timeZone=${c.canSetTimeZone} autoTime=${c.canSetAutoTime} " +
            "timeAuthorized=${c.isTimeAuthorized} limitedBy=${c.limitedBy ?: "-"}")

        // Identifiers are personal data in many places: use the value, do not log it.
        show("getSerial", api.serial)
        show("getImei(0)", api.getImei(0))
        show("getWifiMac", api.wifiMac)
    }

    private fun show(what: String, r: IdResult) = say(
        if (r.status == ICelDevice.STATUS_APPLIED) "$what -> read, ${r.value?.length} characters, source ${r.source} (value not printed)"
        else "$what -> ${statusName(r.status)} ${r.reason}")

    private fun show(what: String, r: ApplyResult) = say(
        "$what -> ${statusName(r.status)}" + (r.reason?.let { " $it" } ?: "") +
            (if (r.retryAfterMs > 0) ", try again in ${r.retryAfterMs / 60_000 + 1} min" else ""))

    private fun statusName(s: Int) = when (s) {
        ICelDevice.STATUS_APPLIED -> "APPLIED"
        ICelDevice.STATUS_PENDING -> "PENDING"
        ICelDevice.STATUS_DENIED -> "DENIED"
        ICelDevice.STATUS_UNSUPPORTED -> "UNSUPPORTED"
        ICelDevice.STATUS_INVALID -> "INVALID"
        else -> "ERROR"
    }

    override fun onDestroy() {
        worker.shutdown()
        if (bound) unbindService(connection)
        super.onDestroy()
    }
}
