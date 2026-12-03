// The dan course under the lane (Drumhead): open borderless layout matching the soul gauge. Left rail has rank
// badge/name, prominent song progress dots, and total notes left; right has large pill progress bars with crisp
// target ticks and big values. Color communicates state: white in progress, red pass met, gold pass met, dimmed
// when failed.

var self = this;
var LEFT = 304, BAR_X = 196, BAR = 490;

function rgb(name) {
    var c = Wd.color(name);
    return [c >> 16 & 255, c >> 8 & 255, c & 255];
}
var WHITE = rgb("text"), MUTED = rgb("muted"), RED = rgb("red"), BLUE = rgb("blue"), GOLD = rgb("gold");
var TRACK = rgb("surfaceHigh"), BG = rgb("background"), PURPLE = rgb("course.ura"), SOFT_RED = [238, 106, 112];

var EXAMS = {
    soul_gauge: { name: "Soul Gauge", unit: "%", under: false },
    goods:      { name: "GOOD",       unit: "",  under: false },
    oks:        { name: "OK",         unit: "",  under: true  },
    bads:       { name: "BAD",        unit: "",  under: true  },
    combo:      { name: "Max Combo",  unit: "",  under: false },
    hits:       { name: "Hits",       unit: "",  under: false },
    score:      { name: "Score",      unit: "",  under: false },
    rolls:      { name: "Drumrolls",  unit: "",  under: false }
};

function tint(clip, c, alpha) {
    clip.transform.colorTransform = new flash.geom.ColorTransform(c[0] / 255, c[1] / 255, c[2] / 255,
        alpha == undefined ? 1 : alpha, 0, 0, 0, 0);
}

function setText(field, text) {
    if (field.text != text) field.text = text;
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

// ---- the exams ------------------------------------------------------------------------------------------------------

var rows = 0;

function place() {
    var compact = rows > 3;
    var step = compact ? 82 : 106;
    var top = compact ? 411 : rows == 1 ? 528 : rows == 2 ? 475 : 422;
    var sepY = step / 2;
    for (var i = 0; i < rows; i++) {
        var r = self.rowHolder["row" + i];
        r._x = LEFT;
        r._y = top + step * i;
        r.sep._y = sepY;
        r.sep._visible = i < rows - 1;
    }
}

function write(index) {
    var row = self.rowHolder["row" + index];
    if (row == undefined) return;
    var type = Wd.get("dan.exam.type", index);
    var d = EXAMS[type];
    if (d == undefined) d = { name: type == undefined ? "" : type, unit: "", under: false };
    var target = Wd.get("dan.exam.target", index);
    var gold = Wd.get("dan.exam.gold", index);
    var value = Wd.get("dan.exam.value", index);
    target = target == undefined ? 0 : target;
    gold = gold == undefined ? 0 : gold;
    value = value == undefined ? 0 : value;
    var failed = Wd.get("dan.exam.possible", index) == false;
    var hasGold = gold > 0;
    var atRed = d.under ? value < target : value >= target;
    var atGold = hasGold && (d.under ? value < gold : value >= gold);

    setText(row.line.nameCol.name, d.name);

    // Bar fill: an "under" exam drains its allowance; a "reach" exam fills past the gold target (or 100% for gauge).
    var max = d.under ? target : type == "soul_gauge" ? 100 : Math.max(target, gold) * 1.08;
    var part = max <= 0 ? 0 : d.under ? Math.max(0, target - value) / max : Math.min(1, value / max);
    tint(row.line.bar.track, TRACK, 0.95);
    row.line.bar.fill._xscale = part * 100;
    row.line.bar.fill._visible = part > 0.001;

    row.line.bar.red._visible = !d.under && max > 0;
    row.line.bar.red._x = BAR_X + (max <= 0 ? 0 : target / max * BAR);
    row.line.bar.gold._visible = hasGold && max > 0;
    row.line.bar.gold._x = BAR_X + Math.min(BAR - 2, max <= 0 ? 0 : (d.under ? (target - gold) / max : gold / max) * BAR);
    tint(row.line.bar.red, SOFT_RED);
    tint(row.line.bar.gold, GOLD);

    var state = failed ? SOFT_RED : atGold ? GOLD : atRed ? RED : WHITE;
    tint(row.line.bar.fill, state, failed ? 0.25 : 1);
    tint(row.line.valueCol.value, failed ? SOFT_RED : atGold ? GOLD : WHITE);

    setText(row.line.valueCol.value, thousands(value) + d.unit);
    setText(row.line.targetCol.target, (d.under ? "< " : "/ ") + thousands(target) + d.unit);
    row._alpha = failed ? 42 : 100;
}

Wd.on("dan.exam.count", function(count) {
    if (count == undefined) count = 0;
    for (; rows < count; rows++) {
        self.rowHolder.attachMovie("exam", "row" + rows, rows);
        write(rows);
    }
    for (; rows > count; rows--) self.rowHolder["row" + (rows - 1)].removeMovieClip();
    place();
});
Wd.on("dan.exam.type", write);
Wd.on("dan.exam.target", write);
Wd.on("dan.exam.gold", write);
Wd.on("dan.exam.value", write);
Wd.on("dan.exam.possible", write);

// ---- the course -----------------------------------------------------------------------------------------------------

function tierRgb(rank) {
    if (rank == undefined) return MUTED;
    return rank <= 10 ? BLUE : rank <= 20 ? RED : rank <= 24 ? GOLD : PURPLE;
}

Wd.on("dan.rank", function(rank) {
    tint(self.rankDisc, tierRgb(rank));
    setText(self.rankGlyph, rank == undefined ? "" : rank <= 10 ? "級" : rank <= 20 ? "段" : rank <= 24 ? "達" : "挑");
});
Wd.on("dan.name", function(name) {
    setText(self.name, name == undefined ? "" : name);
});
Wd.on("dan.notesLeft", function(left) {
    setText(self.caption, left == undefined ? "" : "NOTES LEFT");
    setText(self.left, left == undefined ? "" : thousands(left));
});

var dots = 0;

function drawDots() {
    var song = Wd.get("dan.song");
    var n = 0;
    while (n < 6 && Wd.get("dan.songTitle", n) != undefined) n++;
    var spacing = n <= 3 ? 66 : n == 4 ? 54 : 42;
    for (; dots < n; dots++) {
        var d = self.dotHolder.attachMovie("dot", "d" + dots, dots);
        d._x = 60 + spacing * dots;
        d._y = 496;
        tint(d.back, BG);
    }
    for (; dots > n; dots--) self.dotHolder["d" + (dots - 1)].removeMovieClip();
    self.dotLine._visible = n > 1;
    self.dotLine._xscale = n > 1 ? spacing * (n - 1) : 0;
    for (var i = 0; i < n; i++) {
        var clip = self.dotHolder["d" + i];
        var now = song == i + 1, done = song != undefined && i + 1 < song;
        clip._xscale = clip._yscale = now ? 100 : 82;
        clip.disc._visible = now || done;
        tint(clip.disc, now ? RED : WHITE, now ? 1 : 0.72);
        tint(clip.ring, now ? RED : WHITE, now || done ? 1 : 0.35);
        setText(clip.num, "" + (i + 1));
        tint(clip.num, now ? WHITE : done ? BG : MUTED);
    }
    setText(self.songLabel, song != undefined && n > 0 ? "SONG " + song + " / " + n : "");
}
Wd.on("dan.song", drawDots);
Wd.on("dan.songTitle", drawDots);

self.dotLine._visible = false;
stop();
