import SwiftUI

struct Lesson: Identifiable, Hashable, Decodable, Sendable {
    let course, title, goal, explanation, question, answer: String
    var id: String { title }

    static let samples = [
        Lesson(course: "Designing Data-Intensive Applications",
               title: "Trade-offs in data systems",
               goal: "Explain how replication affects read latency and data freshness.",
               explanation: "A reader in Tokyo requests a profile stored in London. A nearby copy can serve the page faster, but a change made in London takes time to reach Tokyo. During that gap, the reader might see an older profile.",
               question: "Where would you send a reader immediately after they change their profile?",
               answer: "Send the next read to the server that accepted the change, or wait until the nearby copy has caught up."),
        Lesson(course: "Calculus",
               title: "The slope at a point",
               goal: "Use a pair of points on a curve to estimate its slope at a single point.",
               explanation: "On the curve y = x², the points (2, 4) and (3, 9) give a slope of 5. Move the second point to (2.1, 4.41) and the slope drops to 4.1.",
               question: "What happens as the second point gets closer to the first?",
               answer: "The slope approaches 4. That is the slope of the tangent at x = 2."),
        Lesson(course: "Probability",
               title: "Independent events",
               goal: "Calculate the probability of two independent events happening together.",
               explanation: "A fair coin has a one-half chance of landing heads. A fair die has a one-sixth chance of showing a six. The coin does not affect the die.",
               question: "What is the chance of getting both heads and a six?",
               answer: "One out of twelve. Multiply one-half by one-sixth.")
    ]
}

@main
struct OpenMente: App {
    var body: some Scene {
        WindowGroup { UpNext().tint(Theme.link) }
    }
}

struct UpNext: View {
    @Environment(\.scenePhase) private var phase
    @State private var preview: Lesson?
    @State private var library: Data?
    @State private var opened: Set<Lesson.ID> = []
    @State private var path: [Lesson] = []

    var body: some View {
        #if DEBUG && USB_CHANNEL && !targetEnvironment(simulator)
        if CommandLine.arguments.contains("-wiredPreview") { WiredReader() } else { home }
        #else
        #if DEBUG && targetEnvironment(simulator) && LOCAL_CHANNEL
        let active = library != nil || preview != nil
        Group {
            if let library { Library(data: library).background(Theme.background) }
            else { home }
        }
        .opacity(active && phase != .active ? 0 : 1)
        .task(id: active) {
            while active && !Task.isCancelled {
                let status = await LocalRelay.check()
                if Task.isCancelled { return }
                if status != "Local relay reachable" {
                    path = []
                    opened = []
                    library = nil
                    preview = nil
                    return
                }
                try? await Task.sleep(for: .seconds(3))
            }
        }
        #else
        home
        #endif
        #endif
    }

    private var home: some View {
        NavigationStack(path: $path) {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    HStack(spacing: 10) {
                        Image("Logo").resizable().frame(width: 32, height: 32)
                            .clipShape(.rect(cornerRadius: 8)).accessibilityHidden(true)
                        Text("OpenMente").font(.subheadline.weight(.semibold))
                        Spacer()
                        Text(preview == nil ? "Sample classes" : "Desktop preview").font(.caption).foregroundStyle(Theme.muted)
                    }
                    #if DEBUG && targetEnvironment(simulator)
                    LocalRelay(preview: $preview, library: $library)
                    #endif
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Up next").font(.title.bold()).tracking(-0.42).accessibilityAddTraits(.isHeader)
                        Text("The next lesson in each of your courses.").font(.callout).foregroundStyle(Theme.muted)
                    }.padding(.vertical, 6)
                    ForEach(preview.map { [$0] } ?? Lesson.samples) { lesson in
                        Button {
                            opened.insert(lesson.id)
                            path.append(lesson)
                        } label: {
                            VStack(alignment: .leading, spacing: 8) {
                                Text(lesson.course).font(.footnote.weight(.semibold)).tracking(0.25)
                                    .foregroundStyle(Theme.muted)
                                Text(lesson.title).font(.headline).lineSpacing(3)
                                Text(lesson.goal).font(.subheadline).lineSpacing(4).foregroundStyle(Theme.muted)
                                Text(opened.contains(lesson.id) ? "Continue lesson" : "Start lesson")
                                    .primaryAction().padding(.top, 10)
                            }.panel()
                        }.buttonStyle(.plain)
                    }
                }.padding(18)
            }
            .foregroundStyle(Theme.ink)
            .background(Theme.background)
            .navigationDestination(for: Lesson.self) { LessonReader(lesson: $0) }
        }
        #if DEBUG
        .onAppear {
            if ProcessInfo.processInfo.arguments.contains("-previewLesson"), let first = Lesson.samples.first {
                path = [first]
            }
        }
        #endif
    }
}

struct LessonReader: View {
    let lesson: Lesson
    @State private var showingAnswer = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Text(lesson.course).font(.footnote.weight(.semibold)).foregroundStyle(Theme.muted)
                Text(lesson.title).font(.title2.bold()).accessibilityAddTraits(.isHeader)
                Text(lesson.explanation).lineSpacing(7)
                Divider()
                Text("Check your understanding").font(.headline)
                Text(lesson.question).lineSpacing(5)
                Button(showingAnswer ? "Hide explanation" : "Show explanation") {
                    showingAnswer.toggle()
                }.primaryAction()
                if showingAnswer {
                    Text(lesson.answer).lineSpacing(5).padding(14)
                        .background(Theme.soft, in: .rect(cornerRadius: 10))
                }
            }.panel().padding(18)
        }
        .background(Theme.background)
        .foregroundStyle(Theme.ink)
        .navigationTitle("Lesson")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(Theme.background, for: .navigationBar)
    }
}

private extension View {
    func panel() -> some View {
        let shape = RoundedRectangle(cornerRadius: 12)
        return frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 20).padding(.vertical, 18)
            .background(Theme.surface, in: shape)
            .overlay(shape.strokeBorder(Theme.line))
            .shadow(color: Color.black.opacity(0.05), radius: 1, y: 1)
            .contentShape(shape)
    }

    func primaryAction() -> some View {
        font(.subheadline.weight(.semibold)).foregroundStyle(Theme.buttonInk)
            .padding(.horizontal, 18).frame(minHeight: 44)
            .background(Theme.accent, in: .rect(cornerRadius: 9))
    }
}
