// UI-independent adapters for niri's Cast, Window, Workspace and Output types.
function oneLine(str) {
    return String(str ?? "").replace(/[\r\n\t\u2028\u2029]+/g, " ").trim();
}

function target(cast) {
    const src = cast?.target;
    if (src?.Output?.name)
        return { type: "screen", key: src.Output.name };
    if (Number.isSafeInteger(src?.Window?.id))
        return { type: "window", key: src.Window.id };
    return { type: "blank", key: null };
}

function priority(cast) {
    const type = target(cast).type;
    return (cast.is_active ? 3 : 0) + (type === "screen" ? 2 : type === "window" ? 1 : 0);
}

function leading(casts) {
    return casts.reduce((best, cast) => !best || priority(cast) > priority(best) ? cast : best, null);
}

function sourceIcon(type) {
    return type === "screen" ? "desktop_windows" : type === "window" ? "web_asset" : "stop_screen_share";
}

function describe(cast, windows, tr) {
    const src = target(cast);
    const win = src.type === "window" && windows.find(w => w.id === src.key);
    const app = oneLine(win?.app_id).split(".").pop();
    let label = tr("No target");
    let title = label;
    if (src.type === "window") {
        label = app || tr("Window") + " #" + src.key;
        title = oneLine(win?.title) || label;
    } else if (src.type === "screen") {
        title = label = oneLine(src.key);
    }
    if (!cast.is_active)
        label = tr("Paused");
    const state = !cast.is_active ? tr("Paused") : src.type === "screen" ? tr("Screen") : tr("Window");
    const hint = src.type === "blank" && cast.is_active ? title : state + " · " + title;
    return {
        type: src.type, title, hint,
        label: label.length > 22 ? label.slice(0, 21) + "…" : label,
        icon: cast.is_active ? sourceIcon(src.type) : "pause_circle"
    };
}

function displayKeys(outputs) {
    return Object.keys(outputs).filter(name => outputs[name]?.logical && name.length > 0).sort();
}

function windowInfo(win, workspaces, tr) {
    if (!win)
        return { title: "", detail: "", app: "" };
    const ws = workspaces[win.workspace_id];
    const app = oneLine(win.app_id);
    const title = oneLine(win.title) || app || tr("Window") + " #" + win.id;
    const place = oneLine(ws?.name) || (ws?.idx != null ? tr("Workspace") + " " + ws.idx : "");
    return { title, app, detail: [app, place, ws?.output].filter(Boolean).join("  ·  ") };
}

function displayInfo(name, output) {
    const mode = output?.modes?.[output.current_mode] ?? output?.logical;
    const pixels = mode ? mode.width + " × " + mode.height : "";
    const model = [output?.make, output?.model].filter(s => s && s !== "Unknown").join(" ");
    return { title: name, app: "", detail: [model, pixels].filter(Boolean).join("  ·  ") };
}

function receiver(cast, links) {
    const peer = cast.pw_node_id != null && links.find(l => l.source?.id === cast.pw_node_id)?.target;
    if (peer?.name)
        return oneLine(peer.name);
    if (cast.pid != null)
        return "PID " + cast.pid;
    return cast.pw_node_id != null ? "PipeWire #" + cast.pw_node_id : oneLine(cast.kind);
}

function selected(cast, type, key) {
    const src = target(cast);
    return cast.is_dynamic_target && src.type === type && src.key === key;
}

function stoppable(cast) {
    return cast.kind === "PipeWire" && Number.isSafeInteger(cast.session_id) && cast.session_id >= 0;
}

// Resolve against the newest snapshot. A row may go stale between press and release.
function request(type, key, casts, windows, outputs) {
    if (type === "stop") {
        if (!casts.some(c => stoppable(c) && c.session_id === key))
            return null;
        return { Action: { StopCast: { session_id: key } } };
    }
    if (!casts.some(c => c.is_dynamic_target))
        return null;
    if (type === "window" && Number.isSafeInteger(key) && key >= 0 && windows.some(w => w.id === key))
        return { Action: { SetDynamicCastWindow: { id: key } } };
    if (type === "screen" && displayKeys(outputs).includes(key))
        return { Action: { SetDynamicCastMonitor: { output: key } } };
    if (type === "blank")
        return { Action: { ClearDynamicCastTarget: {} } };
    return null;
}

function completed(change, casts) {
    if (change.type === "stop")
        return !casts.some(c => c.session_id === change.key && stoppable(c));
    // A new dynamic stream starts blank and must wait for the next user action.
    return casts.every(c => !c.is_dynamic_target || !change.streams.includes(c.stream_id) || selected(c, change.type, change.key));
}
