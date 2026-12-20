const { test } = require("node:test");
const assert = require("node:assert/strict");
const { readFileSync, writeFileSync, mkdtempSync, rmSync } = require("node:fs");
const { execFileSync } = require("node:child_process");
const { tmpdir } = require("node:os");
const { join } = require("node:path");
const vm = require("node:vm");

function qmlLibrary(file) {
    const context = vm.createContext({});
    vm.runInContext(readFileSync(join(__dirname, "..", file), "utf8"), context, { filename: file });
    return context;
}

const api = qmlLibrary("Casts.js");
const frame = qmlLibrary("Frame.js");
const tr = key => key;
const cast = {
    kind: "PipeWire", is_active: true, is_dynamic_target: true, session_id: 8, stream_id: 99,
    target: { Window: { id: 13 } }, pid: 759, pw_node_id: 25
};
const screen = { ...cast, stream_id: 100, target: { Output: { name: "DP-2" } } };
const blank = { ...cast, stream_id: 101, target: "Nothing" };
const paused = { ...screen, is_active: false };
const fixed = { ...cast, is_dynamic_target: false };
const windows = [{ id: 13, title: "Report\n2026", app_id: "org.example.Writer", workspace_id: 3 }];
const outputs = { "DP-2": { logical: { width: 1280, height: 800 } }, "DP-1": { logical: null } };
const request = (kind, id, streams = [cast]) => structuredClone(api.request(kind, id, streams, windows, outputs));

test("active full screens take precedence and idle has no source", () => {
    assert.equal(api.leading([]), null);
    assert.equal(api.leading([cast, blank, paused, screen]), screen);
    assert.equal(api.leading([paused, blank, cast]), cast);
    assert.equal(api.describe(paused, [], tr).icon, "pause_circle");
    assert.equal(api.describe(blank, [], tr).icon, "stop_screen_share");
    assert.equal(api.describe(screen, [], tr).hint, "Screen · DP-2");
});

test("bar omits the title, tooltip retains it and stale windows have an ID", () => {
    const info = api.describe(cast, windows, tr);
    assert.equal(info.label, "Writer");
    assert.equal(info.hint, "Window · Report 2026");
    assert.equal(api.describe(cast, [], tr).title, "Window #13");
    assert.equal(api.receiver(cast, [{ source: { id: 25 }, target: { name: "Viewer" } }]), "Viewer");
    assert.equal(api.receiver(cast, []), "PID 759");
});

test("window and display details use workspace and native mode", () => {
    const info = api.windowInfo(windows[0], { 3: { idx: 2, output: "DP-2" } }, tr);
    assert.match(info.detail, /Workspace 2.*DP-2/);
    assert.deepEqual(Array.from(api.displayKeys(outputs)), ["DP-2"]);
    const display = { ...outputs["DP-2"], current_mode: 0, modes: [{ width: 2560, height: 1600 }] };
    assert.equal(api.displayInfo("DP-2", display).detail, "2560 × 1600");
});

test("exact niri actions, including reselecting after clear", () => {
    assert.deepEqual(request("window", 13, [blank]), { Action: { SetDynamicCastWindow: { id: 13 } } });
    assert.deepEqual(request("screen", "DP-2"), { Action: { SetDynamicCastMonitor: { output: "DP-2" } } });
    assert.deepEqual(request("blank", null), { Action: { ClearDynamicCastTarget: {} } });
    assert.deepEqual(request("stop", 8, [fixed]), { Action: { StopCast: { session_id: 8 } } });
});

test("stale sources, fixed targets and unsupported sessions are rejected", () => {
    for (const [kind, id] of [["screen", "DP-1"], ["screen", "DP-9"], ["window", 3], ["window", "13"], ["stop", 99]])
        assert.equal(request(kind, id), null);
    for (const kind of ["blank", "screen", "window"]) {
        assert.equal(request(kind, kind === "screen" ? "DP-2" : 13, [fixed]), null);
        assert.equal(request(kind, 13, []), null);
    }
    assert.equal(request("stop", 8, [{ ...cast, kind: "ImageCopyCapture" }]), null);
});

test("account for all original dynamic streams and allow new viewers to start blank", () => {
    const change = { type: "screen", key: "DP-2", streams: [99, 100] };
    assert.equal(api.completed(change, [cast, screen]), false);
    assert.equal(api.completed(change, [{ ...screen, stream_id: 99 }, screen, blank]), true);
    assert.equal(api.completed({ type: "stop", key: 8 }, [screen]), false);
    assert.equal(api.completed({ type: "stop", key: 8 }, []), true);
});

test("color conversion, bounded width, no unvalidated KDL", () => {
    assert.equal(frame.cssColor("#80FF0011"), "#ff001180");
    assert.equal(frame.cssColor('" }\nspawn "anything"'), "#ff3030");
    assert.equal(frame.thickness(12), 8);
    assert.equal(frame.thickness(-1), 1);
    assert.equal(frame.thickness("invalid"), 3);
    const rule = frame.rule(true, 2, "#aabbcc");
    assert.match(rule, /match is-window-cast-target=true/);
    assert.match(rule, /spread 2\n/);
    assert.match(rule, /inactive-color "#aabbcc"/);
    assert.doesNotMatch(rule, /^\s*border\s*\{/m);
    assert.doesNotMatch(frame.rule(false, 3, "#ffffff"), /window-rule/);
});

test("niri accepts both enabled and disabled frame rules", () => {
    const dir = mkdtempSync(join(tmpdir(), "ncm-test-"));
    try {
        const config = join(dir, "config.kdl");
        for (const active of [true, false]) {
            writeFileSync(config, frame.rule(active, 8, "#8012ff34"));
            execFileSync("niri", ["validate", "-c", config], { stdio: "pipe" });
        }
    } finally {
        rmSync(dir, { recursive: true });
    }
});
