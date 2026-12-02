// The leaderboard: what the engine says shows (scope board), drawn. The cursor (board.selected) is -3 on close, -2 on
// the list's kind, -1 on the difficulties, else on a play; the plays scroll to keep it in view. Each new board.revision
// is drawn, then answered with board.drawn.

var self = this;
var ROW = 46, VISIBLE = 9, TAB = 170;
var CLOSE = -3, KIND = -2, TABS = -1;
var CROWN = {allGreat: "crown.dondaful", fullCombo: "crown.fullCombo", clear: "crown.clear", local: "muted", none: "muted"};
var drawn = -1;
var made = 0;

Wd.tint(self.veil, "background", 0.62);
Wd.tint(self.rule, "text", 0.14);
Wd.tint(self.kindTick, "red");
Wd.tint(self.closeTick, "red");
Wd.tint(self.tabTick, "red");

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
        if (self.tabs["c" + i] != undefined) self.tabs["c" + i].removeMovieClip();
        if (self.list["c" + i] != undefined) self.list["c" + i].removeMovieClip();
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

function play(i, y, selected) {
    var clip = attach(self.list, "play", 0, y);
    var on = i == selected;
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
    clip.judges.text = Wd.get("board.judges", i);
}

function draw() {
    clearAll();
    var selected = Wd.get("board.selected");
    // The top rows: the list's kind, close, the difficulties (each lit with a tick when the cursor is on it).
    var kind = ("" + Wd.get("board.listName")).toUpperCase();
    self.kind.text = selected == KIND ? "<  " + kind + "  >" : kind;
    Wd.tint(self.kind, "text", selected == KIND ? 1 : 0.7);
    self.kindTick._visible = selected == KIND;
    self.close.text = Wd.get("board.close");
    Wd.tint(self.close, selected == CLOSE ? "text" : "muted");
    self.closeTick._visible = selected == CLOSE;
    self.title.text = Wd.get("board.title");
    self.tabTick._visible = selected == TABS;
    var tabs = Wd.get("board.tabCount");
    var tab = Wd.get("board.tab");
    for (var t = 0; t < tabs; t++) {
        var clip = attach(self.tabs, "tab", t * TAB, 0);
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
    self.message.text = message == undefined ? "" : message;
    var count = message == undefined ? Wd.get("board.count") : 0;
    var first = Math.max(0, Math.min(selected - Math.floor(VISIBLE / 2), count - VISIBLE));
    for (var i = first; i < count && i < first + VISIBLE; i++)
        play(i, (i - first) * ROW, selected);
    self.keys.text = Wd.get("board.keys");
    var does = selected == CLOSE ? "close" : selected == TABS ? "next difficulty" : selected == KIND ? "next list"
        : Wd.get("board.replays") == true && count > 0 ? "watch the replay" : "";
    self.legend.text = "Rims: move" + (does == "" ? "" : "    Centre: " + does) + "    Esc: close";
}

this.onEnterFrame = function() {
    var revision = Wd.get("board.revision");
    if (revision != drawn) {
        draw();
        drawn = revision;
        Wd.request("board.drawn", revision);
    }
};

stop();
