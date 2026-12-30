package io.mixedbits.openmente.mobile

import android.os.Bundle
import androidx.activity.ComponentActivity
import androidx.activity.compose.BackHandler
import androidx.activity.compose.setContent
import androidx.activity.enableEdgeToEdge
import androidx.compose.foundation.*
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.res.colorResource
import androidx.compose.ui.res.painterResource
import androidx.compose.ui.res.stringArrayResource
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.heading
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp

class MainActivity : ComponentActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        enableEdgeToEdge()
        setContent { OpenMente() }
    }
}

internal data class Lesson(
    val course: String, val title: String, val goal: String,
    val explanation: String, val question: String, val answer: String
)

@Composable
private fun sample(id: Int): Lesson {
    val fields = stringArrayResource(id)
    return Lesson(fields[0], fields[1], fields[2], fields[3], fields[4], fields[5])
}

@Composable
private fun OpenMente() {
    // Keep desktop content out of Android saved-state bundles.
    var library by remember { mutableStateOf<ByteArray?>(null) }
    var preview by remember { mutableStateOf<Lesson?>(null) }
    val lessons = preview?.let { listOf(it) } ?: listOf(sample(R.array.systems), sample(R.array.calculus), sample(R.array.probability))
    var selected by remember { mutableIntStateOf(-1) }
    var opened by rememberSaveable { mutableStateOf(booleanArrayOf(false, false, false)) }
    if (library != null || preview != null) {
        WatchDesktop {
            selected = -1
            library = null
            preview = null
            opened = BooleanArray(3)
        }
    }
    val homeScroll = rememberScrollState()
    val back = { selected = -1 }
    BackHandler(enabled = selected >= 0, onBack = back)
    Surface(Modifier.fillMaxSize(), color = colorResource(R.color.background),
        contentColor = colorResource(R.color.ink)) {
        Box(Modifier.safeDrawingPadding(), contentAlignment = Alignment.TopCenter) {
            if (library != null) {
                Library(library!!)
            } else if (selected < 0) {
                Column(Modifier.widthIn(max = 600.dp).verticalScroll(homeScroll).padding(18.dp),
                    verticalArrangement = Arrangement.spacedBy(16.dp)) {
                    Row(verticalAlignment = Alignment.CenterVertically) {
                        Image(painterResource(R.drawable.logo), null,
                            Modifier.size(32.dp).clip(RoundedCornerShape(8.dp)))
                        Spacer(Modifier.width(10.dp))
                        Text("OpenMente", Modifier.weight(1f), fontSize = 15.sp, fontWeight = FontWeight.SemiBold)
                        Text(if (preview == null) stringResource(R.string.samples) else "Desktop preview", fontSize = 12.sp, color = colorResource(R.color.muted))
                    }
                    LocalRelay(onLibrary = { library = it }) { preview = it; opened = BooleanArray(3) }
                    Column(Modifier.padding(vertical = 6.dp), verticalArrangement = Arrangement.spacedBy(4.dp)) {
                        Text(stringResource(R.string.up_next), Modifier.semantics { heading() },
                            fontWeight = FontWeight.Bold, fontSize = 28.sp, letterSpacing = (-0.42).sp)
                        Text(stringResource(R.string.intro), fontSize = 16.sp, color = colorResource(R.color.muted))
                    }
                    lessons.forEachIndexed { index, lesson ->
                        LessonCard(lesson, opened[index]) {
                            opened = opened.copyOf().also { it[index] = true }
                            selected = index
                        }
                    }
                }
            } else {
                Reader(lessons[selected], back)
            }
        }
    }
}

@Composable
private fun Panel(modifier: Modifier = Modifier, gap: Int, content: @Composable ColumnScope.() -> Unit) {
    Surface(Modifier.fillMaxWidth(), shape = RoundedCornerShape(12.dp),
        border = BorderStroke(1.dp, colorResource(R.color.line)), shadowElevation = 1.dp,
        color = colorResource(R.color.surface), contentColor = colorResource(R.color.ink)) {
        Column(modifier.padding(horizontal = 20.dp, vertical = 18.dp),
            verticalArrangement = Arrangement.spacedBy(gap.dp), content = content)
    }
}

@Composable
private fun Course(name: String) {
    Text(name, fontSize = 13.sp, fontWeight = FontWeight.SemiBold,
        letterSpacing = 0.25.sp, color = colorResource(R.color.muted))
}

@Composable
private fun Action(label: Int, modifier: Modifier = Modifier) {
    Box(modifier.clip(RoundedCornerShape(9.dp)).background(colorResource(R.color.accent))
        .heightIn(min = 48.dp).padding(horizontal = 18.dp, vertical = 8.dp),
        contentAlignment = Alignment.Center) {
        Text(stringResource(label), color = colorResource(R.color.button_ink),
            fontSize = 15.sp, fontWeight = FontWeight.SemiBold)
    }
}

@Composable
private fun LessonCard(lesson: Lesson, opened: Boolean, open: () -> Unit) {
    Panel(Modifier.clickable(onClick = open), gap = 8) {
        Course(lesson.course)
        Text(lesson.title, fontSize = 18.sp, lineHeight = 23.sp, fontWeight = FontWeight.Bold)
        Text(lesson.goal, fontSize = 15.sp, lineHeight = 21.sp, color = colorResource(R.color.muted))
        Action(if (opened) R.string.resume else R.string.start, Modifier.padding(top = 10.dp))
    }
}

@Composable
private fun Reader(lesson: Lesson, back: () -> Unit) {
    var revealed by rememberSaveable { mutableStateOf(false) }
    Column(Modifier.widthIn(max = 760.dp).verticalScroll(rememberScrollState()).padding(18.dp),
        verticalArrangement = Arrangement.spacedBy(14.dp)) {
        Row(Modifier.fillMaxWidth(), verticalAlignment = Alignment.CenterVertically) {
            TextButton(onClick = back) {
                Text("‹ " + stringResource(R.string.up_next), color = colorResource(R.color.link))
            }
            Text(stringResource(R.string.lesson), Modifier.weight(1f), fontWeight = FontWeight.SemiBold,
                textAlign = androidx.compose.ui.text.style.TextAlign.End)
        }
        Panel(gap = 14) {
            Course(lesson.course)
            Text(lesson.title, Modifier.semantics { heading() }, fontSize = 23.sp, lineHeight = 29.sp,
                fontWeight = FontWeight.Bold)
            Text(lesson.explanation, fontSize = 17.sp, lineHeight = 27.sp)
            HorizontalDivider(color = colorResource(R.color.line))
            Text(stringResource(R.string.check), fontSize = 17.sp, fontWeight = FontWeight.SemiBold)
            Text(lesson.question, fontSize = 17.sp, lineHeight = 25.sp)
            Action(if (revealed) R.string.hide else R.string.reveal,
                Modifier.clickable { revealed = !revealed })
            if (revealed) {
                Text(lesson.answer, Modifier.background(colorResource(R.color.soft), RoundedCornerShape(10.dp))
                    .padding(14.dp), fontSize = 17.sp, lineHeight = 25.sp)
            }
        }
    }
}
