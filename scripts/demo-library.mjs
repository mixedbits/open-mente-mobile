// Run the native reader with disposable data. Press Enter to simulate a desktop learner switch.
import { DatabaseSync } from "node:sqlite";
import { mkdtempSync, mkdirSync, rmSync } from "node:fs";
import { join } from "node:path";
import { tmpdir } from "node:os";
import { spawn } from "node:child_process";
import { once } from "node:events";
import { fileURLToPath } from "node:url";

const home = mkdtempSync(join(tmpdir(), "mobile-library-"));
mkdirSync(join(home, "state"));
const db = new DatabaseSync(join(home, "state", "openmente.sqlite"));
try {
  db.exec(`
    CREATE TABLE learners(id TEXT, current INTEGER);
    CREATE TABLE goals(id TEXT, learner_id TEXT, statement TEXT, status TEXT, space INTEGER);
    CREATE TABLE sessions(id INTEGER PRIMARY KEY, goal_id TEXT, status TEXT, assets TEXT, progress TEXT,
      started_at INTEGER, prepared_at INTEGER, created_at INTEGER);
    INSERT INTO learners VALUES ('first',1),('next',0);
    INSERT INTO goals VALUES ('math','first','Linear algebra','active',0),('physics','first','Mechanics','active',0);
  `);
  const lesson = {
    title: "Matrices as linear maps",
    intro:
      "A diagonal matrix stretches each coordinate independently. Try a horizontal scale of $2$ and a vertical scale of $3$.",
    sections: [
      {
        heading: "Transform a vector",
        body: String.raw`Start at $(3,4)$. Multiplying by the diagonal matrix gives

$$\begin{pmatrix}2&0\\0&3\end{pmatrix}\begin{pmatrix}3\\4\end{pmatrix}=\begin{pmatrix}6\\12\end{pmatrix}$$

The first coordinate doubles. The second triples.`,
      },
      {
        heading: "Compare the coordinates",
        body: "| Coordinate | Before | After |\n| --- | --- | --- |\n| Horizontal | 3 | 6 |\n| Vertical | 4 | 12 |",
      },
    ],
    keyIdeas: ["The diagonal entries determine the two scale factors."],
    cards: [{ front: "Where does $(1,1)$ land?", back: "At $(2,3)$." }],
  };
  const add = db.prepare("INSERT INTO sessions(goal_id,status,assets) VALUES (?,?,?)");
  add.run("math", "active", JSON.stringify({ lesson }));
  add.run(
    "physics",
    "ready",
    JSON.stringify({
      lesson: {
        title: "Rotation about a pivot",
        intro: "A turn changes direction while preserving length.",
        sections: [
          {
            heading: "A rotating arm",
            body: '```figure\nillustration\nellipse steel [50,50,25] id=wheel\ncapsule red [50,50,70,50] width=5 fuse=wheel\nmotion {"period":4,"parts":{"wheel":{"turn":"360*t"}}}\n```',
          },
        ],
        keyIdeas: ["Each point follows a circle."],
      },
    }),
  );
  const cwd = fileURLToPath(new URL("../../mente-relay/", import.meta.url));
  const child = spawn(process.execPath, ["tools/local/dev.ts", ...process.argv.slice(2)], {
    cwd,
    stdio: ["ignore", "inherit", "inherit"],
    env: { ...process.env, OPENMENTE_HOME: home, OM_LOCAL_CARD: "lessons" },
  });
  process.on("SIGINT", () => child.kill());
  process.on("SIGTERM", () => child.kill());
  process.stdin.once("data", () => {
    db.exec("UPDATE learners SET current=1-current");
    console.log("Switched demo learner");
  });
  const [status] = await once(child, "exit");
  process.stdin.pause();
  process.exitCode = status ?? 1;
} finally {
  db.close();
  rmSync(home, { recursive: true, force: true });
}
