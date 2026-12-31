import React, { useLayoutEffect, useRef, useState } from "react";
import { createRoot } from "react-dom/client";
import { LessonView, StretchTask } from "@desktop/session/LessonView.tsx";
import { InlineText, MathText } from "@desktop/MathText.tsx";
import "./reader.css";

const app = document.getElementById("app")!;
const data = JSON.parse(
  new TextDecoder().decode(Uint8Array.from(atob(app.dataset.source!), (c) => c.charCodeAt(0))),
);
app.removeAttribute("data-source");
type Entry = {
  course: string;
  group: number;
  status: string;
  step?: string;
  lesson: React.ComponentProps<typeof LessonView>["lesson"] & {
    questions: string[];
    cards: { front: string; back: string }[];
  };
};
const rows: Entry[] = data.lessons;
const groups = [...new Map(rows.map((row) => [row.group, row.course]))];
const labels: Record<string, string> = { active: "In progress", ready: "Ready", done: "Completed" };
const stages: Record<string, string> = {
  warmup: "Warm-up",
  learn: "Explanation",
  check: "Check",
  practice: "Practice",
  wrapup: "Wrap-up",
};
function focusAt(target: Element | null | undefined, scroll = true) {
  if (!(target instanceof HTMLElement)) return;
  if (!target.matches("button")) target.tabIndex = -1;
  target.focus({ preventScroll: true });
  if (scroll) target.scrollIntoView();
}

function Library() {
  const [selected, select] = useState<Entry | null>(null);
  const [group, filter] = useState(-1);
  const [search, setSearch] = useState("");
  const [position, save] = useState(0);
  const progress = useRef(new Map<Entry, number>());
  const [contents, showContents] = useState(false);
  const lastCard = useRef<number | null>(null);
  const menuButton = useRef<HTMLButtonElement>(null);
  useLayoutEffect(() => {
    if (!contents) return;
    focusAt(document.querySelector(".toc button"), false);
    const escape = (event: KeyboardEvent) => {
      if (event.key === "Escape") {
        showContents(false);
        menuButton.current?.focus();
      }
    };
    const outside = (event: PointerEvent) => {
      if (event.target instanceof Element && !event.target.closest("nav")) showContents(false);
    };
    document.addEventListener("keydown", escape);
    document.addEventListener("pointerdown", outside);
    return () => {
      document.removeEventListener("keydown", escape);
      document.removeEventListener("pointerdown", outside);
    };
  }, [contents]);
  const meter = useRef<HTMLProgressElement>(null);
  useLayoutEffect(() => {
    document.title = selected ? "Lesson" : "My classes";
    window.scrollTo(0, selected ? (progress.current.get(selected) ?? 0) : position);
    if (!selected) {
      if (lastCard.current !== null) focusAt(document.getElementById("lesson-" + lastCard.current), false);
      return;
    }
    focusAt(document.querySelector("article h1"), false);
    if (selected.step === "check" && !progress.current.has(selected)) {
      focusAt(document.querySelector("#questions h2"));
    }
    const update = () => {
      if (meter.current)
        meter.current.value = (window.scrollY + window.innerHeight) / document.documentElement.scrollHeight;
    };
    update();
    window.addEventListener("scroll", update, { passive: true });
    const observer = new ResizeObserver(update);
    observer.observe(app);
    return () => {
      window.removeEventListener("scroll", update);
      observer.disconnect();
    };
  }, [selected, position]);
  function leave() {
    if (!selected) return;
    if (contents) {
      showContents(false);
      return;
    }
    lastCard.current = rows.indexOf(selected);
    progress.current.set(selected, window.scrollY);
    select(null);
  }
  const visible = rows.filter(
    (r) =>
      (group === -1 || group === r.group) &&
      (r.course + " " + r.lesson.title).toLocaleLowerCase().includes(search.trim().toLocaleLowerCase()),
  );
  if (!selected)
    return (
      <>
        <small>OpenMente · Local desktop</small>
        <h1>My classes</h1>
        <p className="summary">
          {groups.length} {groups.length === 1 ? "class" : "classes"} · {rows.length}{" "}
          {rows.length === 1 ? "lesson" : "lessons"} · Read only
        </p>
        <input
          type="search"
          aria-label="Search classes and lessons"
          placeholder="Search classes and lessons"
          value={search}
          onChange={(e) => setSearch(e.target.value)}
        />
        <select aria-label="Class" value={group} onChange={(e) => filter(Number(e.target.value))}>
          <option value={-1}>All classes</option>
          {groups.map(([id, course]) => (
            <option key={id} value={id}>
              {course}
            </option>
          ))}
        </select>
        {data.remaining > 0 && <p>{data.remaining} other lessons are available on desktop.</p>}
        {!visible.length && <p>No lessons match your search.</p>}
        {visible.map((r) => (
          <button
            className="card"
            id={"lesson-" + rows.indexOf(r)}
            key={rows.indexOf(r)}
            onClick={() => {
              save(window.scrollY);
              select(r);
            }}
          >
            <small>{r.course}</small>
            <strong>
              <InlineText text={r.lesson.title} />
            </strong>
            <span>
              {(r.step && stages[r.step]) || labels[r.status]} · {r.lesson.sections.length}{" "}
              {r.lesson.sections.length === 1 ? "section" : "sections"}
            </span>
            <b>
              {progress.current.get(r)
                ? "Continue reading"
                : r.step === "check" && r.lesson.questions.length
                  ? "Review questions"
                  : "Read lesson"}{" "}
              ›
            </b>
          </button>
        ))}
      </>
    );
  const l = selected.lesson;
  return (
    <article>
      <nav>
        <button onClick={leave}>‹ {contents ? "Lesson" : "My classes"}</button>
        <button
          ref={menuButton}
          aria-expanded={contents}
          aria-controls={contents ? "contents" : undefined}
          onClick={() => showContents(!contents)}
        >
          Contents
        </button>
        <progress aria-label="Reading position" ref={meter} max={1} />
        {contents && (
          <div className="toc" id="contents">
            {[
              ["Overview", "h1"],
              ...l.sections.map((s) => [s.heading, ".lesson-section"]),
              ...(l.workedExamples.length ? [["Worked examples", ".examples"]] : []),
              ["Review", ".roundup"],
              ...(l.questions.length ? [["Check your understanding", "#questions"]] : []),
              ...(l.cards.length ? [["Review cards", "#cards"]] : []),
            ].map(([heading, selector], i) => (
              <button
                key={i}
                onClick={() => {
                  showContents(false);
                  const target =
                    i > 0 && i <= l.sections.length
                      ? document.querySelectorAll(".lesson-section")[i - 1]
                      : document.querySelector(selector!);
                  focusAt(target?.querySelector("h2") ?? target);
                }}
              >
                <InlineText text={heading!} />
              </button>
            ))}
          </div>
        )}
      </nav>
      <small>{selected.course}</small>
      <h1>
        <InlineText text={l.title} />
      </h1>
      {selected.step && ["warmup", "practice", "wrapup"].includes(selected.step) && (
        <aside className="hint">
          Continue {stages[selected.step]?.toLowerCase()} on desktop. You can read the lesson here.
        </aside>
      )}
      <LessonView lesson={l} />
      <StretchTask lesson={l} />
      {l.questions.length > 0 && (
        <section id="questions">
          <h2>Check your understanding</h2>
          {l.questions.map((q, i) => (
            <MathText key={i} text={q} />
          ))}
        </section>
      )}
      {l.cards.length > 0 && (
        <section id="cards">
          <h2>Review cards</h2>
          {l.cards.map((c, i) => (
            <details key={i}>
              <summary>
                <InlineText text={c.front} />
              </summary>
              <MathText text={c.back} />
            </details>
          ))}
        </section>
      )}
    </article>
  );
}
createRoot(app).render(<Library />);
