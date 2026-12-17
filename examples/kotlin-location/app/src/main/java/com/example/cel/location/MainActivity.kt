// SPDX-License-Identifier: Apache-2.0 OR MIT
// Copyright (C) 2026 Hsin-Hsien Lee
package com.example.cel.location

import android.app.Activity
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.ServiceConnection
import android.os.Bundle
import android.os.IBinder
import android.util.Log
import android.widget.ScrollView
import android.widget.TextView
import com.coreedgelab.cel.location.ICelLocation
import com.coreedgelab.cel.location.ICelLocationCallback
import com.coreedgelab.cel.location.LocationState
import java.util.concurrent.Executors

/**
 * Minimal ICelLocation client: what location capability this device has, the current state, and state
 * changes. ICelLocation gives no coordinates on purpose: read positions with the standard LocationManager,
 * so Android checks your app's own permission. Output goes to the screen and to logcat (tag CelExample).
 */
class MainActivity : Activity() {
    companion object {
        const val TAG = "CelExample"
        const val PLATFORM = "com.coreedgelab.celshell"
        const val ACTION = "com.coreedgelab.cel.location.ICelLocation"
    }

    private lateinit var out: TextView
    private val worker = Executors.newSingleThreadExecutor()
    @Volatile private var loc: ICelLocation? = null
    private var bound = false

    private fun say(line: String) {
        Log.i(TAG, line)
        runOnUiThread { out.append(line + "\n") }
    }

    private val callback = object : ICelLocationCallback.Stub() {
        override fun getInterfaceVersion() = ICelLocationCallback.VERSION
        override fun getInterfaceHash(): String = ICelLocationCallback.HASH
        override fun onLocationStateChanged(state: LocationState) = say("event: ${describe(state)}")
    }

    private val connection = object : ServiceConnection {
        override fun onServiceConnected(name: ComponentName, binder: IBinder) {
            loc = ICelLocation.Stub.asInterface(binder)
            worker.execute { readOnce() }
        }
        override fun onServiceDisconnected(name: ComponentName) {
            loc = null
            say("platform service disconnected; waiting for it to come back")
        }
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        out = TextView(this).apply { textSize = 14f; setPadding(32, 32, 32, 32) }
        setContentView(ScrollView(this).apply { addView(out) })
        bound = bindService(Intent(ACTION).setPackage(PLATFORM), connection, Context.BIND_AUTO_CREATE)
        if (!bound) say("bindService returned false: Kahlali platform not found on this device")
    }

    private fun readOnce() {
        val api = loc ?: return
        try {
            say("ICelLocation: device implements v${api.interfaceVersion}, this app was built against v${ICelLocation.VERSION}")

            // Decide what your UI offers from the capabilities, never from the device model.
            val caps = api.capabilities
            say("capabilities: gnss=${caps.hasGnss} fused=${caps.hasFused} network=${caps.hasNetworkProvider}" +
                " (source ${caps.networkProviderSource}) canControlMasterSwitch=${caps.canControlMasterSwitch}")
            // (The fused provider only combines the others: it gives nothing without GNSS or network location.)
            say(when {
                !caps.hasGnss && !caps.hasNetworkProvider ->
                    "no GNSS and no network location: this device cannot find its position, hide location features"
                !caps.hasNetworkProvider -> "GNSS only: outdoor positions, hide indoor-location features"
                !caps.hasGnss -> "network location only: no satellite positions"
                else -> "GNSS and network location available"
            })
            say("state: ${describe(api.state)}")
            api.registerCallback(callback)
            say("listening for location state changes")

            // A write call reports denial in its result instead of throwing.
            // requestFix() is rate-limited and rarely needed (the platform takes one fix at boot);
            // it is shown here only to demonstrate the status codes.
            val r = api.requestFix()
            say("requestFix -> ${statusName(r)}")
        } catch (e: SecurityException) {
            say("NOT AUTHORIZED: add $packageName to the API allowlist (console: Apps > App permissions > API allowlist), " +
                "or make it the managed app. (${e.message})")
        } catch (e: android.os.RemoteException) {
            say("platform call failed: $e")
        }
    }

    override fun onDestroy() {
        val api = loc
        worker.execute { try { api?.unregisterCallback(callback) } catch (_: Exception) {} }
        worker.shutdown()
        if (bound) unbindService(connection)
        super.onDestroy()
    }

    private fun describe(s: LocationState) = "master switch=${s.masterSwitchOn} gnss=${s.gnssEnabled} " +
        "network=${s.networkEnabled} satellites used/visible=${s.satellitesUsed}/${s.satellitesVisible} " +
        "last fix=" + (if (s.lastFixAgeMs < 0) "never" else "${s.lastFixAgeMs / 1000} s ago (${s.lastFixSource})")

    private fun statusName(r: Int) = when (r) {
        ICelLocation.STATUS_APPLIED -> "APPLIED"
        ICelLocation.STATUS_PENDING -> "PENDING (result arrives through onLocationStateChanged)"
        ICelLocation.STATUS_DENIED -> "DENIED (not on the API allowlist)"
        ICelLocation.STATUS_UNSUPPORTED -> "UNSUPPORTED (not available on this device)"
        ICelLocation.STATUS_INVALID -> "INVALID"
        else -> "ERROR"
    }
}
