package io.mixedbits.openmente.mobile

import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.runtime.*
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.res.colorResource
import java.io.File
import java.net.Proxy
import java.net.URL
import java.security.KeyStore
import java.security.cert.CertificateFactory
import java.security.cert.X509Certificate
import javax.net.ssl.HttpsURLConnection
import javax.net.ssl.SSLContext
import javax.net.ssl.TrustManagerFactory
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext

private object NativeRelay {
    init { System.loadLibrary("menterelay_simulator") }
    external fun library(directory: String, seed: ByteArray): ByteArray?
}

private fun preview(directory: File, privateDir: File, mode: String): Pair<ByteArray?,Lesson?>? = try {
    if (mode == "remember") File(directory, "simulator.mode").writeText("return")
    val seed = SimulatorIdentity.seed(mode, privateDir)
    val bytes = try { NativeRelay.library(directory.path, seed) } finally { seed.fill(0) }
    bytes?.let {
        val json = org.json.JSONObject(String(it, Charsets.UTF_8))
        if (json.optInt("version") == 1 && json.getJSONArray("lessons").length() > 0)
            return@let Pair(it, null)
        Pair(null, Lesson(json.getString("course"), json.getString("title"), json.getString("goal"),
            json.getString("explanation"), json.getString("question"), json.getString("answer")))
    }
} catch (_: LinkageError) { null } catch (_: Exception) { null }

@Composable
internal fun LocalRelay(onLibrary: (ByteArray) -> Unit, onPreview: (Lesson) -> Unit) {
    val file = File(LocalContext.current.cacheDir, "simulator.der")
    var pairing by remember { mutableStateOf(false) }
    val privateDir = LocalContext.current.noBackupFilesDir
    var attempt by remember { mutableIntStateOf(0) }
    var status by remember { mutableStateOf("Checking relay…") }
    LaunchedEffect(attempt) {
        status = "Checking relay…"
        val directory = file.parentFile
        val mode = runCatching { File(directory, "simulator.mode").readText() }.getOrDefault("once")
        if (directory != null && (File(directory, "simulator.pipe").exists() || mode == "return")) {
            pairing = true
            status = if (mode == "return") "Reconnecting to desktop…" else "Pairing with local desktop…"
            val result = withContext(Dispatchers.IO) { preview(directory, privateDir, mode) }
            pairing = false
            result?.first?.let(onLibrary)
            val lesson = result?.second
            if (lesson != null) onPreview(lesson)
            val source = runCatching { File(directory, "simulator.source").readText() }.getOrNull()
            status = when {
                result == null -> "Desktop unavailable · Retry or pair again"
                source == "desktop" -> "Desktop review card"
                else -> "Sample lesson · Local relay"
            }
            return@LaunchedEffect
        }
        status = withContext(Dispatchers.IO) {
            when {
                !file.isFile -> "Local relay not configured"
                reachable(file) -> "Local relay reachable"
                else -> "Local relay unavailable"
            }
        }
    }
    TextButton(enabled = !pairing, onClick = { attempt++ }) {
        Text("↻  $status", color = colorResource(R.color.link))
    }
}

private fun reachable(file: File): Boolean = try {
    val cert = file.inputStream().use {
        CertificateFactory.getInstance("X.509").generateCertificate(it) as X509Certificate
    }
    cert.checkValidity()
    val store = KeyStore.getInstance(KeyStore.getDefaultType()).apply {
        load(null, null)
        setCertificateEntry("simulator", cert)
    }
    val managers = TrustManagerFactory.getInstance(TrustManagerFactory.getDefaultAlgorithm())
    managers.init(store)
    val tls = SSLContext.getInstance("TLS").apply { init(null, managers.trustManagers, null) }
    val request = URL("https://127.0.0.1:8787/ready").openConnection(Proxy.NO_PROXY) as HttpsURLConnection
    try {
        request.sslSocketFactory = tls.socketFactory
        request.instanceFollowRedirects = false
        request.connectTimeout = 3000
        request.readTimeout = 3000
        request.useCaches = false
        request.responseCode == 204 && request.serverCertificates.first() == cert &&
            request.getHeaderField("X-MenteRelay") == "v1"
    } finally {
        request.disconnect()
    }
} catch (_: Exception) {
    false
}

@Composable
internal fun WatchDesktop(onEnd: () -> Unit) {
    val file = File(LocalContext.current.cacheDir, "simulator.der")
    LaunchedEffect(file) {
        while (withContext(Dispatchers.IO) { reachable(file) }) {
            kotlinx.coroutines.delay(3000)
        }
        onEnd()
    }
}
