// The leaderboard: what the engine says shows (scope board), drawn. The cursor (board.selected) is -3 on close, -2 on
// the list's kind, -1 on the difficulties, else on a play; the plays scroll to keep it in view. Each new board.revision
// is drawn, then answered with board.drawn.

var self = this; // the content is one clip, fitted to the stage (movie.json "fit")
var ROW = 46, VISIBLE = 9, TAB = 170;
var CLOSE = -3, KIND = -2, TABS = -1;
var CROWN = {allGreat: "crown.dondaful", fullCombo: "crown.fullCombo", clear: "crown.clear", local: "muted", none: "muted"};
var LISTS = ["leaderboard", "mine"]; // board.kindName's order
var drawn = -1;
var made = 0;

Wd.tint(self.veil, "background", 0.62);
Wd.tint(self.block.rule, "text", 0.14);
Wd.tint(self.block.kindTick, "red");
Wd.tint(self.block.closeTick, "red");
Wd.tint(self.block.tabTick, "red");

function attach(holder, id, x, y) {
    var clip = holder.attachMovie(id, "c" + made, made);
    made++;
    clip._x = x;
    clip._y = y;
    return clip;
}

function clearAll() {
    // Each clip is in one of the holders.
    for (var i = 0; i < made; i++) {
        if (self.block.tabs["c" + i] != undefined) self.block.tabs["c" + i].removeMovieClip();
        if (self.block.list["c" + i] != undefined) self.block.list["c" + i].removeMovieClip();
    }
    made = 0;
}

function thousands(n) {
    var s = "" + Math.floor(n);
    var out = "";
    while (s.length > 3) {
        out = "," + s.substr(s.length - 3) + out;
        s = s.substr(0, s.length - 3);
    }
    return s + out;
}

// The pointer: a hidden box over a whole row or tab takes it (hitArea), not only the words.
function pressable(clip, part, index) {
    clip.hit._visible = false;
    clip.hitArea = clip.hit;
    clip.onRelease = function() { Wd.request("board.press", part, index); };
}

function play(i, y, selected) {
    var clip = attach(self.block.list, "play", 0, y);
    pressable(clip, "play", i);
    var focused = i == selected && Wd.get("board.linkSelected") == true;
    var replayId = Wd.get("board.replayId", i);
    if (replayId != undefined) {
        var link = attach(self.block.list, "replayLink", 994, y);
        link.hit._visible = false;
        link.hitArea = link.hit;
        link.focus._visible = focused;
        Wd.tint(link.focus, "gold");
        Wd.tint(link.icon, focused ? "background" : "text");
        link.onRelease = function() { Wd.request("board.openReplay", replayId); };
    }
    var on = i == selected && !focused;
    clip.tick._visible = on;
    Wd.tint(clip.tick, "red");
    Wd.tint(clip.line, "text", 0.07);
    var rank = Wd.get("board.rank", i);
    clip.rank.text = rank == undefined ? "" : "#" + rank;
    clip.who.text = Wd.get("board.name", i);
    Wd.tint(clip.who, on ? "text" : "muted");
    var crown = Wd.get("board.crown", i);
    clip.crown.text = Wd.get("board.crownText", i);
    Wd.tint(clip.crown, CROWN[crown] == undefined ? "muted" : CROWN[crown]);
    clip.score.text = thousands(Wd.get("board.score", i));
    Wd.tint(clip.score, crown == "local" ? "muted" : "text");
    var judges = Wd.get("board.judges", i).split(" / ");
    clip.good.text = judges[0];
    clip.okLabel.text = "/";
    clip.ok.text = judges[1];
    clip.badLabel.text = "/";
    clip.bad.text = judges[2];
    mods(clip.mods, i);
}

// The play's options, right to left ending before the score: the speed ("1.5x"), vanish, inverse, random (gold a
// little, red a lot), shin-uchi, thin lines between them (as on the name board).
var MODS_RIGHT = 634;
function mods(holder, i) {
    var list = [];
    var speed = Wd.get("board.speed", i);
    if (speed != undefined && speed != 1) list.push({id: "speed", w: 34,
        text: (speed == Math.floor(speed) ? speed + ".0" : "" + speed) + "x"});
    if (Wd.get("board.doron", i) == true) list.push({id: "vanish", w: 18});
    if (Wd.get("board.abekobe", i) == true) list.push({id: "inverse", w: 18});
    var random = Wd.get("board.random", i);
    if (random > 0) list.push({id: "random", w: 18, red: random == 2});
    if (Wd.get("board.shinuchi", i) == true) list.push({id: "shinuchi", w: 18});
    var x = MODS_RIGHT;
    for (var m = list.length - 1; m >= 0; m--) {
        var mod = list[m];
        var icon = holder.attachMovie(mod.id, "m" + m, m * 2);
        icon._x = mod.id == "speed" ? x : x - mod.w / 2;
        if (mod.text != undefined) icon.art.text = mod.text;
        Wd.tint(icon, mod.red ? "red" : "gold");
        x -= mod.w;
        if (m > 0) {
            var line = holder.attachMovie("line", "l" + m, m * 2 + 1);
            line._x = x - 6;
            Wd.tint(line, "text", 0.3);
            x -= 12;
        }
    }
}

function draw() {
    clearAll();
    var selected = Wd.get("board.selected");
    // The top rows: the list's kind, close, the difficulties (each lit with a tick when the cursor is on it).
    // The cursor points at a list or a difficulty (board.focus); the centre picks it.
    var at = Wd.get("board.focus");
    var pointed = selected == KIND && Wd.get("board.kindName", at) != undefined;
    // Before 0.40 the engine had a 真打 list between them.
    if (Wd.get("board.kindCount") == 3) LISTS = ["leaderboard", "shinuchi", "mine"];
    var picked = !pointed || LISTS[at] == Wd.get("board.list");
    var kind = ("" + (pointed ? Wd.get("board.kindName", at) : Wd.get("board.listName"))).toUpperCase();
    self.block.kind.text = selected == KIND ? "<  " + kind + "  >" : kind;
    Wd.tint(self.block.kind, "text", picked && selected == KIND ? 1 : 0.7);
    self.block.kindTick._visible = selected == KIND;
    self.block.close.text = Wd.get("board.close");
    Wd.tint(self.block.close, selected == CLOSE ? "text" : "muted");
    self.block.closeTick._visible = selected == CLOSE;
    self.block.title.text = Wd.get("board.title");
    self.block.tabTick._visible = selected == TABS;
    self.block.tabTick._x = 120 + (selected == TABS ? at * TAB : 0);
    var tabs = Wd.get("board.tabCount");
    var tab = Wd.get("board.tab");
    for (var t = 0; t < tabs; t++) {
        var clip = attach(self.block.tabs, "tab", t * TAB, 0);
        pressable(clip, "tab", t);
        var level = Wd.get("board.tabLevel", t);
        clip.label.text = Wd.get("board.tabName", t) + (level == undefined ? "" : "  ★" + level);
        var colour = "course." + Wd.get("board.tabCourse", t);
        Wd.tint(clip.dot, colour);
        Wd.tint(clip.mark, colour);
        clip.mark._visible = t == tab;
        Wd.tint(clip.label, t == tab ? "text" : "muted");
    }
    // The plays (or what shows instead), scrolled to keep the cursor in the middle.
    var message = Wd.get("board.message");
    self.block.message.text = message == undefined ? "" : message;
    var count = message == undefined ? Wd.get("board.count") : 0;
    // The block grows with the interface size from the top, as far as its 1080 fit across the stage: fewer rows
    // fit above the footer.
    var grown = Wd.get("ui.scale");
    var stage = Wd.get("stage.width");
    var k = Math.min(grown > 1 ? grown : 1, stage > 0 ? stage / 1080 : 1);
    var visible = Math.max(3, Math.min(VISIBLE, Math.floor(((720 - 56) / Math.max(1, k) - 198) / ROW)));
    var first = Math.max(0, Math.min(selected - Math.floor(visible / 2), count - visible));
    for (var i = first; i < count && i < first + visible; i++)
        play(i, (i - first) * ROW, selected);
    self.keys.text = Wd.get("board.keys");
    var does = selected == CLOSE ? "close" : selected == TABS ? "show" : selected == KIND ? "show"
        : Wd.get("board.linkSelected") == true ? "open TaikOnline" : Wd.get("board.replays") == true && count > 0 ? "replay" : "";
    self.legend.text = "Rims: move" + (does == "" ? "" : "    Centre: " + does) + "    Esc: close";
}

// The list's kind and close are pressed by their words; the wheel moves the cursor (a play again watches it).
self.block.kind.onRelease = function() { Wd.request("board.press", "kind"); };
self.block.close.onRelease = function() { Wd.request("board.press", "close"); };
var wheel = new Object();
wheel.onMouseWheel = function(delta) {
    if (delta != 0) Wd.request("board.press", "move", delta > 0 ? -1 : 1);
};
Mouse.addListener(wheel);

this.onEnterFrame = function() {
    var revision = Wd.get("board.revision");
    if (revision != drawn) {
        draw();
        drawn = revision;
        Wd.request("board.drawn", revision);
    }
};

stop();
