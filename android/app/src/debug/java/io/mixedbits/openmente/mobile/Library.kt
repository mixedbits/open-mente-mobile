package io.mixedbits.openmente.mobile

import android.view.ContextThemeWrapper
import androidx.compose.foundation.isSystemInDarkTheme
import android.util.Base64
import android.webkit.*
import androidx.compose.foundation.layout.fillMaxSize
import androidx.activity.compose.BackHandler
import androidx.compose.runtime.*
import androidx.compose.ui.Modifier
import androidx.compose.ui.viewinterop.AndroidView

private const val PAGE = "https://reader.invalid/"

@Suppress("SetJavaScriptEnabled")
@Composable
internal fun Library(data: ByteArray) {
    var reader by remember { mutableStateOf<WebView?>(null) }
    var inLesson by remember { mutableStateOf(false) }
    BackHandler(enabled = inLesson) {
        reader?.evaluateJavascript("document.querySelector('dialog[open]') ? document.querySelector('dialog[open]').close() : document.querySelector('nav button')?.click()", null)
    }
    val theme = if (isSystemInDarkTheme()) android.R.style.Theme_Material_NoActionBar
        else android.R.style.Theme_Material_Light_NoActionBar
    AndroidView(modifier = Modifier.fillMaxSize(), factory = { context ->
        WebView(ContextThemeWrapper(context,theme)).apply {
            reader = this
            webChromeClient = object : WebChromeClient() {
                override fun onReceivedTitle(view: WebView, title: String?) { inLesson = title == "Lesson" }
            }
            isSaveEnabled = false
            settings.apply {
                allowFileAccess = false
                allowContentAccess = false
                cacheMode = WebSettings.LOAD_NO_CACHE
                blockNetworkLoads = true
                javaScriptEnabled = true
            }
            webViewClient = object : WebViewClient() {
                override fun shouldOverrideUrlLoading(view: WebView, request: WebResourceRequest) = true
                override fun shouldInterceptRequest(view: WebView, request: WebResourceRequest): WebResourceResponse {
                    if (!request.isForMainFrame || request.url.toString() != PAGE)
                        return WebResourceResponse("text/plain", "UTF-8", null)
                    val html = context.assets.open("Reader.html").bufferedReader().use { it.readText() }
                    val source = Base64.encodeToString(data, Base64.NO_WRAP)
                    return WebResourceResponse("text/html", "UTF-8",
                        html.replace("__LOCAL_SOURCE__", source).byteInputStream())
                }
            }
            loadUrl(PAGE)
        }
    }, onRelease = { reader = null; it.destroy() })
}
