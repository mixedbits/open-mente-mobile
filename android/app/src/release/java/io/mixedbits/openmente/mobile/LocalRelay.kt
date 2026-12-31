package io.mixedbits.openmente.mobile

import androidx.compose.runtime.Composable

@Composable
internal fun LocalRelay(onLibrary: (ByteArray) -> Unit, onPreview: (Lesson) -> Unit) = Unit

@Composable
internal fun Library(data: ByteArray) = Unit

@Composable
internal fun WatchDesktop(onEnd: () -> Unit) = Unit
