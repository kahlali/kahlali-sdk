// SPDX-License-Identifier: Apache-2.0 OR MIT
// Copyright (C) 2026 Hsin-Hsien Lee
package com.example.cel.network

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
import com.coreedgelab.cel.net.ICelNetwork
import com.coreedgelab.cel.net.ICelNetworkCallback
import com.coreedgelab.cel.net.LinkStatus
import com.coreedgelab.cel.net.LinkType
import com.coreedgelab.cel.net.NetStatus
import com.coreedgelab.cel.net.RecoveryRung
import com.coreedgelab.cel.net.RecoveryStatus
import com.coreedgelab.cel.net.WifiScanEntry
import com.coreedgelab.cel.net.WifiState
import java.util.concurrent.Executors

/**
 * Minimal ICelNetwork client: bind, check the interface version, read the network status and the
 * connection self-heal state, then listen for changes. Everything is printed on screen and to logcat
 * (tag CelExample).
 */
class MainActivity : Activity() {
    companion object {
        const val TAG = "CelExample"
        const val PLATFORM = "com.coreedgelab.celshell"
        const val ACTION = "com.coreedgelab.cel.net.ICelNetwork"
    }

    private lateinit var out: TextView
    private val worker = Executors.newSingleThreadExecutor()   // binder calls stay off the main thread
    @Volatile private var net: ICelNetwork? = null
    private var bound = false

    private fun say(line: String) {
        Log.i(TAG, line)
        runOnUiThread { out.append(line + "\n") }
    }

    // Events. The callback Stub must override getInterfaceVersion() and getInterfaceHash().
    private val callback = object : ICelNetworkCallback.Stub() {
        override fun getInterfaceVersion() = ICelNetworkCallback.VERSION
        override fun getInterfaceHash(): String = ICelNetworkCallback.HASH
        override fun onDefaultLinkChanged(previous: Int, current: Int) =
            say("event: default link ${linkName(previous)} -> ${linkName(current)}")
        override fun onLinkChanged(link: LinkStatus) = say("event: link changed: ${describe(link)}")
        override fun onConfigSettled(kind: String, success: Boolean, detail: String?) =
            say("event: $kind settled success=$success ${detail ?: ""}")
        override fun onStatus(status: NetStatus) =
            say("event: status, default=${linkName(status.defaultLink)}, ${status.links.size} link(s)")
        override fun onWifiScanResults(results: Array<WifiScanEntry>, timestampMs: Long) {}
        override fun onWifiStateChanged(state: WifiState) {}
        // Connection self-heal: pause your own retries while healthy=false; stuck=true needs a person.
        override fun onRecoveryStateChanged(status: RecoveryStatus) = say("event: self-heal ${describe(status)}")
    }

    private val connection = object : ServiceConnection {
        override fun onServiceConnected(name: ComponentName, binder: IBinder) {
            net = ICelNetwork.Stub.asInterface(binder)
            worker.execute { readOnce() }
        }
        override fun onServiceDisconnected(name: ComponentName) {
            // The platform restarted. Android binds again by itself and calls onServiceConnected.
            net = null
            say("platform service disconnected; waiting for it to come back")
        }
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        out = TextView(this).apply { textSize = 14f; setPadding(32, 32, 32, 32) }
        setContentView(ScrollView(this).apply { addView(out) })

        val intent = Intent(ACTION).setPackage(PLATFORM)
        bound = bindService(intent, connection, Context.BIND_AUTO_CREATE)
        if (!bound) {
            // Not a Kahlali device, or the <queries> entry is missing from the manifest.
            say("bindService returned false: Kahlali platform not found on this device")
        }
    }

    private fun readOnce() {
        val api = net ?: return
        try {
            // 1. Version first. It needs no authorisation, so it also works before the allowlist is set.
            val version = api.interfaceVersion
            say("ICelNetwork: device implements v$version, this app was built against v${ICelNetwork.VERSION}")
            // Methods added in a later version: call them only when the device has them, e.g.
            // if (version >= 2) { api.someV2Method() } else { /* fall back */ }

            // 2. Read calls. They throw SecurityException when this app is not on the API allowlist.
            val caps = api.capabilities
            say("capabilities: ethernet=${caps.hasEthernet} wifi=${caps.hasWifiStation} cellular=${caps.hasCellular}")
            val status = api.status
            say("default link: ${linkName(status.defaultLink)}")
            for (link in status.links) say("  ${describe(link)}")
            say("self-heal: ${describe(api.recoveryStatus)}")

            // 3. Events from now on.
            api.registerCallback(callback)
            say("listening for network events")
        } catch (e: SecurityException) {
            say("NOT AUTHORIZED: add $packageName to the API allowlist (console: Apps > App permissions > API allowlist), " +
                "or make it the managed app. (${e.message})")
        } catch (e: android.os.RemoteException) {
            say("platform call failed: $e")
        }
    }

    override fun onDestroy() {
        val api = net
        worker.execute { try { api?.unregisterCallback(callback) } catch (_: Exception) {} }
        worker.shutdown()
        if (bound) unbindService(connection)
        super.onDestroy()
    }

    private fun linkName(t: Int) = when (t) {
        LinkType.ETHERNET -> "ETHERNET"; LinkType.WIFI -> "WIFI"; LinkType.CELLULAR -> "CELLULAR"
        LinkType.SOFTAP -> "SOFTAP"; LinkType.TUNNEL -> "TUNNEL"; else -> "UNKNOWN"
    }

    private fun describe(l: LinkStatus) = "${linkName(l.type)} up=${l.up} connected=${l.connected} " +
        "validated=${l.validated} default=${l.isDefault} ipv4=${l.ipv4 ?: "-"}"

    private fun rungName(r: Int) = when (r) {
        RecoveryRung.NONE -> "NONE"; RecoveryRung.TUNNEL_REASSERT -> "TUNNEL_REASSERT"
        RecoveryRung.TUNNEL_RESTART -> "TUNNEL_RESTART"; RecoveryRung.NET_REASSERT -> "NET_REASSERT"
        RecoveryRung.RADIO_CYCLE -> "RADIO_CYCLE"; RecoveryRung.SIM_CYCLE -> "SIM_CYCLE"
        RecoveryRung.MODEM_REBOOT -> "MODEM_REBOOT"; RecoveryRung.DEVICE_REBOOT -> "DEVICE_REBOOT"
        RecoveryRung.STUCK -> "STUCK"; else -> "rung $r"
    }

    private fun describe(r: RecoveryStatus) = when {
        r.stuck -> "STUCK: self-healing gave up, someone has to go to the device"
        !r.healthy -> "recovering, step ${rungName(r.rung)}, offline ${r.outageMs / 1000} s: pause your own retries"
        else -> "healthy (last action ${rungName(r.lastAction)})"
    }
}
