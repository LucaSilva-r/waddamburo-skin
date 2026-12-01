// The dan course under the lane. Left: the rank (its crest in the tier's colour), the course's songs with the one
// playing lit, the notes left. Right: a row per exam (dan.exam.*), made when the list grows and removed when it
// shrinks, written again whenever one of its values changes. An "under" exam (OKs, BADs) shows what is left of its
// allowance: the bar drains, the gold tick is where the gold allowance runs out.

var self = this;
var LEFT = 340, TOP = 466, GAP = 82, GAP4 = 66;
var BAR = 440;

function rgb(name) {
    var c = Wd.color(name);
    return [c >> 16 & 255, c >> 8 & 255, c & 255];
}
var WHITE = rgb("text"), MUTED = rgb("muted"), RED = rgb("red"), BLUE = rgb("blue"), GOLD = rgb("gold");
var PURPLE = rgb("course.ura"), INK = [42, 29, 5], SOFT_RED = [238, 106, 112];
var EXAMS = {
    soul_gauge: { glyph: "魂", name: "魂ゲージ", unit: "%", under: false },
    goods: { glyph: "良", name: "良", unit: "", under: false },
    oks: { glyph: "可", name: "可", unit: "", under: true },
    bads: { glyph: "不", name: "不可", unit: "", under: true },
    combo: { glyph: "続", name: "最大コンボ", unit: "", under: false },
    hits: { glyph: "叩", name: "叩けた数", unit: "", under: false },
    score: { glyph: "点", name: "スコア", unit: "", under: false },
    rolls: { glyph: "連", name: "連打数", unit: "", under: false }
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
    var gap = rows > 3 ? GAP4 : GAP;
    var top = rows > 3 ? 456 : TOP;
    for (var i = 0; i < rows; i++) {
        self.rowHolder["row" + i]._x = LEFT;
        self.rowHolder["row" + i]._y = top + gap * i;
    }
}

function write(index) {
    var row = self.rowHolder["row" + index];
    if (row == undefined) return;
    var type = Wd.get("dan.exam.type", index);
    var d = EXAMS[type];
    if (d == undefined) d = { glyph: "?", name: type == undefined ? "" : type, unit: "", under: false };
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

    setText(row.glyph, d.glyph);
    setText(row.name, d.name);
    setText(row.rule, thousands(target) + d.unit + (d.under ? " 未満" : " 以上")
        + (hasGold ? " · 金 " + thousands(gold) + d.unit + (d.under ? " 未満" : "") : ""));

    // The bar: an "under" exam's allowance left, else the way to the gold target (a little past it).
    var max = d.under ? target : type == "soul_gauge" ? 100 : Math.max(target, gold) * 1.08;
    var part = max <= 0 ? 0 : d.under ? Math.max(0, target - value) / max : Math.min(1, value / max);
    row.fill._xscale = part * 100;
    row.fill._visible = part > 0.001;
    row.red._visible = !d.under;
    row.red._x = 266 + (max <= 0 ? 0 : target / max * BAR);
    row.gold._visible = hasGold;
    row.gold._x = 266 + Math.min(BAR - 1, max <= 0 ? 0 : (d.under ? (target - gold) / max : gold / max) * BAR);
    tint(row.red, SOFT_RED);
    tint(row.gold, GOLD);

    var state = failed ? MUTED : atGold ? GOLD : atRed ? RED : WHITE;
    tint(row.fill, state, failed ? 0.35 : 1);
    tint(row.ring, failed ? MUTED : atGold || atRed ? state : WHITE, failed ? 0.4 : atGold || atRed ? 1 : 0.3);
    row.disc._visible = !failed && (atGold || atRed);
    tint(row.disc, state, 0.16);
    tint(row.glyph, failed ? MUTED : WHITE);

    setText(row.value, thousands(value));
    setText(row.unit, d.under ? "/ " + thousands(target) : d.unit);
    var chip = failed ? "不合格" : atGold ? "金" : atRed ? "合格" : "";
    setText(row.chipText, chip);
    row.chip._visible = chip != "" && !failed;
    row.chipRing._visible = failed;
    tint(row.chip, state);
    tint(row.chipRing, SOFT_RED);
    tint(row.chipText, failed ? SOFT_RED : atGold ? INK : WHITE);
    row._alpha = failed ? 55 : 100;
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
    setText(self.caption, left == undefined ? "" : "残りノーツ · notes left");
    setText(self.left, left == undefined ? "" : thousands(left));
});

var steps = 0;

function drawSteps() {
    var song = Wd.get("dan.song");
    var n = 0;
    while (n < 6 && Wd.get("dan.songTitle", n) != undefined) n++;
    for (; steps < n; steps++) {
        var s = self.stepHolder.attachMovie("step", "s" + steps, steps);
        s._x = 40;
        s._y = 496 + 32 * steps;
    }
    for (; steps > n; steps--) self.stepHolder["s" + (steps - 1)].removeMovieClip();
    self.stem._visible = n > 1;
    self.stem._yscale = n > 1 ? 32 * (n - 1) / 64 * 100 : 0;
    for (var i = 0; i < n; i++) {
        var clip = self.stepHolder["s" + i];
        var now = song == i + 1, done = song != undefined && i + 1 < song;
        setText(clip.title, Wd.get("dan.songTitle", i));
        clip.bead._visible = now || done;
        tint(clip.bead, now ? RED : WHITE);
        tint(clip.ring, now ? RED : WHITE, now || done ? 1 : 0.4);
        tint(clip.title, now ? WHITE : MUTED);
        clip._alpha = now ? 100 : done ? 60 : 45;
    }
}
Wd.on("dan.song", drawSteps);
Wd.on("dan.songTitle", drawSteps);

self.stem._visible = false;
stop();
