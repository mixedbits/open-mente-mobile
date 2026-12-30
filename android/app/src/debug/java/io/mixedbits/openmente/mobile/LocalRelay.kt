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

@Composable
internal fun LocalRelay() {
    val file = File(LocalContext.current.cacheDir, "simulator.der")
    var attempt by remember { mutableIntStateOf(0) }
    var status by remember { mutableStateOf("Checking relay…") }
    LaunchedEffect(attempt) {
        status = "Checking relay…"
        status = withContext(Dispatchers.IO) {
            when {
                !file.isFile -> "Local relay not configured"
                reachable(file) -> "Local relay reachable"
                else -> "Local relay unavailable"
            }
        }
    }
    TextButton(onClick = { attempt++ }) {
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
