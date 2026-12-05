// The notices: what the engine says shows (scope notices), drawn. Toasts and task pills stack down from the top
// right; the panel lists every task, then every notice, newest first, as far as the screen goes. Each new
// inbox.revision is drawn, then answered with inbox.drawn (the engine's sign that this movie works).

var self = this;
var CARD = 84, PILL = 42, TASK = 36, ENTRY = 84, CLEAR = 44, GAP = 10, BOTTOM = 704;
var RIPPLE = 60;       // frames a new toast's dot rings out for
var SEVERITY = {info: "blue", warning: "gold", critical: "red"};
var drawn = -1;
Wd.tint(self.panel, "surface", 0.94);
Wd.tint(self.edge, "text", 0.1);
var cards = 0;         // clips attached to the holder in use
var busy = [];         // fills of the tasks that can't say how far they are (a block sweeps), and their widths
var toastClips = [];   // toast i's clip, faded each frame
var frame = 0;
var arrived = {};      // a toast's text -> the frame it first showed (its ring plays once)

function clearAll() {
    // Each clip is in one of the holders.
    for (var i = 0; i < cards; i++) {
        if (self.toasts["c" + i] != undefined) self.toasts["c" + i].removeMovieClip();
        if (self.list["c" + i] != undefined) self.list["c" + i].removeMovieClip();
    }
    cards = 0;
    busy = [];
    toastClips = [];
}

function attach(holder, id, y) {
    var clip = holder.attachMovie(id, "c" + cards, cards);
    cards++;
    clip._y = y;
    return clip;
}

// A task: a pill among the toasts, a title over a thin bar in the panel.
function task(holder, open, i, y) {
    var clip = attach(holder, open ? "task" : "pill", y);
    if (!open) clip.onRelease = function() { Wd.request("inbox.press", "open"); }; // as a toast
    var width = open ? 372 : 332;
    clip.title.text = Wd.get("task.title", i);
    var state = Wd.get("task.state", i);
    var progress = Wd.get("task.progress", i);
    Wd.tint(clip.fill, state == "failed" ? "red" : "blue");
    if (progress == undefined && state == "running") {
        busy.push({fill: clip.fill, width: width, x: clip.fill._x});
    } else {
        clip.fill._xscale = (progress == undefined ? 1 : progress) * width / 4 * 100;
    }
    return y + (open ? TASK : PILL) + GAP;
}

function severity(list, i) {
    var colour = SEVERITY[Wd.get(list + ".severity", i)];
    return colour == undefined ? "blue" : colour;
}

function toast(i, y) {
    var clip = attach(self.toasts, "toast", y);
    clip.onRelease = function() { Wd.request("inbox.press", "open"); };
    clip.from.text = Wd.get("toast.from", i);
    clip.message.text = Wd.get("toast.text", i);
    var colour = severity("toast", i);
    Wd.tint(clip.dot, colour);
    Wd.tint(clip.ring, colour);
    var key = clip.from.text + "|" + clip.message.text;
    if (arrived[key] == undefined) arrived[key] = frame;
    clip.since = arrived[key];
    return clip;
}

// The pointer: a hidden box over a whole row takes it (hitArea).
function pressable(clip, what) {
    clip.hit._visible = false;
    clip.hitArea = clip.hit;
    clip.onRelease = function() { Wd.request("inbox.press", what); };
}

function entry(i, y, selected) {
    var clip = attach(self.list, "entry", y);
    pressable(clip, i);
    clip.from.text = Wd.get("inbox.from", i);
    clip.message.text = Wd.get("inbox.text", i);
    Wd.tint(clip.dot, severity("inbox", i));
    Wd.tint(clip.line, "text", 0.07);
    clip.tick._visible = i == selected;
    Wd.tint(clip.tick, "red");
    Wd.tint(clip.message, i == selected ? "text" : "muted");
}

function draw() {
    clearAll();
    var open = Wd.get("inbox.open") == true;
    self.dim._visible = self.panel._visible = self.edge._visible = open;
    var count = Wd.get("inbox.count");
    self.heading.text = open ? Wd.get("inbox.title") + (count > 0 ? "  " + count : "") : "";
    self.hint.text = open ? Wd.get("inbox.hint") : "";
    var holder = open ? self.list : self.toasts;
    var y = 0;
    var tasks = Wd.get("task.count");
    for (var t = 0; t < tasks; t++) y = task(holder, open, t, y);
    if (open) {
        var selected = Wd.get("inbox.selected");
        self.empty.text = count > 0 ? "" : Wd.get("inbox.empty");
        if (count > 0) {
            y += GAP;
            var clear = attach(holder, "clearRow", y);
            pressable(clear, "clear");
            clear.label.text = Wd.get("inbox.clearAll");
            clear.tick._visible = selected == -1;
            Wd.tint(clear.tick, "red");
            Wd.tint(clear.top, "text", 0.14);
            Wd.tint(clear.line, "text", 0.07);
            Wd.tint(clear.label, selected == -1 ? "text" : "muted");
            y += CLEAR;
        }
        self.empty._y = 92 + y + 30;
        // The panel grows with the interface size from the top: fewer notices fit above the bottom.
        var grown = Wd.get("ui.scale");
        var room = BOTTOM / (grown > 1 ? grown : 1);
        for (var n = 0; n < count && 92 + y + ENTRY <= room; n++) {
            entry(n, y, selected);
            y += ENTRY;
        }
    } else {
        self.empty.text = "";
        var toasts = Wd.get("toast.count");
        if (toasts == 0) arrived = {};
        for (var i = 0; i < toasts; i++) {
            toastClips.push(toast(i, y));
            y += CARD + GAP;
        }
    }
}

// Open, the inbox closes on a press beside the panel (the dim takes the whole stage, the panel holds its own).
self.away._visible = false;
self.dim.hitArea = self.away;
self.dim.onRelease = function() { Wd.request("inbox.press", "close"); };
self.panel.onRelease = function() {};

var sweep = 0;
this.onEnterFrame = function() {
    frame++;
    var revision = Wd.get("inbox.revision");
    if (revision != drawn) {
        draw();
        drawn = revision;
        Wd.request("inbox.drawn", revision);
    }
    // Toasts slide in from the right as they fade in, and fade out before they go; a new one's dot rings out once.
    for (var i = 0; i < toastClips.length; i++) {
        var clip = toastClips[i];
        var shown = Wd.get("toast.shown", i);
        if (shown == undefined) shown = 1;
        clip._alpha = shown * 100;
        clip._x = (1 - shown) * 40;
        var age = (frame - clip.since) / RIPPLE;
        clip.ring._visible = age < 1;
        if (age < 1) {
            clip.ring._xscale = clip.ring._yscale = 37.5 * (1 + age * 2);
            clip.ring._alpha = (1 - age) * 70;
        }
    }
    sweep = (sweep + 1) % 90;
    for (var b = 0; b < busy.length; b++) {
        var bar = busy[b];
        bar.fill._xscale = bar.width * 0.3 / 4 * 100;
        bar.fill._x = bar.x + sweep / 90 * bar.width * 0.7;
    }
};

stop();
