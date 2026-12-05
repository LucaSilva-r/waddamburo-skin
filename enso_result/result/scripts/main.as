// The results, Drumhead look. Opens on the shutter's shut drum: the doors part and the drum glides to its place (one
// player: the left third, the outcome and counts on the right; two: it splits, a smaller drum for each half with the
// outcome and counts under it). The soul gauge fills round each rim while the score counts up, then the crown crest
// lands on the rim. A DON skips to the end; another (after a moment) clears the screen to the bare drum and asks the
// engine to go on (result.continue): the song wheel grows from that drum (scenes.json opensFrom). Fifteen seconds go
// on by themselves.
//
// A dan course's results (dan.passed told) use the same screen: the rank in the header, 金合格 / 合格 / 不合格 as the
// outcome and the crest, the course's exams (where they ended, against their red and gold targets) and its songs in
// the panel instead of the counts. scenes.json's dani-result places this movie.

var HOLD = 60;            // frames before a DON counts (a late hit of the song must not skip the results)
var LIMIT = 15 * 60;
var OPEN = 30;            // the doors
var MOVE_AT = 4, MOVE = 38;
var IN_AT = 24, IN = 24;  // header and panels
var GAUGE_AT = 36, GAUGE = 60;
var CREST_AT = GAUGE_AT + GAUGE, CREST = 12;
var EXIT = 16;
var FROM_X = 640, FROM_Y = 360;
var SEGMENTS = 50;
var RIM_R = 232.5;        // where the gauge's segments and the clear line's tick sit, in the drum's units
var CREST_UP = 216;       // the crown crest above the drum's centre, in the drum's units

// The skin's colours (theme.json), by name.
var WHITE = "text", MUTED = "muted", GOLD = "gold", RED = "red", TRACK = "surfaceHigh", GREY_RIM = "line", ROLL = "roll";
var COURSES = { easy: 0, normal: 1, hard: 2, oni: 3, ura: 4 };
var COURSE_KEYS = ["easy", "normal", "hard", "oni", "ura"];
var COURSE_EN = ["Easy", "Normal", "Hard", "Oni", "Ura"];
var COURSE_GLYPH = ["易", "普", "難", "鬼", "裏"];
var GENRE_NAME = { jpop: "Pop", anime: "Anime", vocaloid: "Vocaloid", doyo: "Children & folk", variety: "Variety",
    classic: "Classical", game: "Game music", namco: "Namco original" };

// The screen's content is one clip, fitted to the stage (movie.json "fit"); the bars, pill, hint and doors hold the edges.
var root = this;
var self = this.block;
var header = self.header, panel = self.panel;
var t = 0, waited = 0;
var exiting = -1;         // frames into the exit, -1 before it
var asked = false;
var hitNow = false;

Wd.on("drum.hit", function(side, part) { if (part == "don") hitNow = true; }, 1);
Wd.on("drum.hit", function(side, part) { if (part == "don") hitNow = true; }, 2);
// A click or tap anywhere is DON too.
var pointer = new Object();
pointer.onMouseUp = function() { hitNow = true; };
Mouse.addListener(pointer);

function clamp(v) { return v < 0 ? 0 : v > 1 ? 1 : v; }
function easeOut(v) { return 1 - Math.pow(1 - v, 3); }
function ease(v) { return v < 0.5 ? 4 * v * v * v : 1 - Math.pow(-2 * v + 2, 3) / 2; }
// Between two of the skin's colours (by name), k of the way: [r, g, b] for Wd.tint.
function mix(a, b, k) {
    var x = Wd.color(a), y = Wd.color(b);
    var from = [x >> 16 & 255, x >> 8 & 255, x & 255], to = [y >> 16 & 255, y >> 8 & 255, y & 255];
    return [from[0] + (to[0] - from[0]) * k, from[1] + (to[1] - from[1]) * k, from[2] + (to[2] - from[2]) * k];
}
function tint(clip, colour, alpha) {
    Wd.tint(clip, colour, alpha == undefined ? 1 : alpha);
}

// ---- what is shown (the engine tells the results before the first frame) ---------------------------------------

var DAN = Wd.has("dan.passed");
var PASSED = Wd.get("dan.passed");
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

var players = [];         // each drum that played: its numbers and its clips
var two = false;
var genreRgb = "genre.none";

function readPlayer(n, drum, crest, rainbow, glyph, ripple) {
    function num(name, fallback) {
        var v = Wd.get(name, n);
        return v == undefined ? fallback : v;
    }
    var p = { n: n, drum: drum, crest: crest, rainbow: rainbow, glyph: glyph, ripple: ripple };
    p.score = num("result.score", 0);
    p.best = Wd.get("result.best", n);
    p.good = num("result.good", 0);
    p.ok = num("result.ok", 0);
    p.bad = num("result.bad", 0);
    p.gauge = num("result.gauge", 0);
    p.clearLine = num("result.gaugeClearLine", 0.8);
    p.cleared = Wd.get("result.cleared", n) == true;
    p.fullCombo = Wd.get("result.fullCombo", n) == true;
    p.allGood = p.fullCombo && p.ok == 0;
    p.course = COURSES[Wd.get("result.course", n)];
    if (p.course == undefined) p.course = 3;
    p.level = Wd.get("play.level", n);
    p.lit = Math.round(p.gauge * SEGMENTS);
    p.clearSeg = Math.round(p.clearLine * SEGMENTS);
    var judged = p.good + p.ok + p.bad;
    var acc = judged == 0 ? 100 : Math.round((p.good + p.ok * 0.5) / judged * 1000) / 10;
    p.acc = ("" + acc).indexOf(".") < 0 ? acc + ".0%" : acc + "%";
    p.tally = [["良", GOLD, Wd.format(p.good, "{,}")], ["可", WHITE, Wd.format(p.ok, "{,}")], ["不可", MUTED, Wd.format(p.bad, "{,}")],
        ["連打", ROLL, Wd.format(num("result.rolls", 0), "{,}")], ["Max combo", MUTED, Wd.format(num("result.maxCombo", 0), "{,}")],
        ["Accuracy", MUTED, p.acc]];
    p.outcome = p.allGood ? "Donderful combo" : p.fullCombo ? "Full combo" : p.cleared ? "Cleared" : "Not cleared";
    p.outcomeColour = p.fullCombo ? GOLD : p.cleared ? WHITE : MUTED;
    // A course with no soul gauge exam has no line on its gauge.
    p.noLine = Wd.get("result.gaugeClearLine", n) == undefined;
    if (p.noLine) p.clearSeg = SEGMENTS + 1;
    if (DAN) {
        p.outcome = PASSED == "gold" ? "金合格" : PASSED == "red" ? "合格" : "不合格";
        p.outcomeColour = PASSED == "gold" ? GOLD : PASSED == "red" ? RED : MUTED;
    }
    return p;
}

function dressDrum(p) {
    var d = p.drum;
    d.scoreLabel.text = "Score";
    d.score.text = "0";
    if (p.best == undefined) {
        d.delta.text = "";
        d.deltaNote.text = "";
    } else if (p.score > p.best) {
        d.delta.text = Wd.format(p.score - p.best, "+{,}");
        d.deltaNote.text = "new best";
    } else {
        d.delta.text = p.score == p.best ? "±0" : Wd.format(p.best - p.score, "−{,}");
        tint(d.delta, MUTED);
        d.deltaNote.text = "best " + Wd.format(p.best, "{,}");
    }
    if (DAN) {
        p.glyph.text = PASSED == "gold" ? "金" : PASSED == "red" ? "合" : "";
        tint(p.crest, PASSED == "gold" ? GOLD : RED);
    } else if (p.allGood) {
        p.glyph.text = "極";
    } else {
        p.glyph.text = p.fullCombo ? "全" : p.cleared ? "成" : "";
        tint(p.crest, p.fullCombo ? GOLD : MUTED);
    }
    // The clear line's tick on the gauge.
    var angle = p.clearLine * 360;
    d.tick._x = RIM_R * Math.sin(angle * Math.PI / 180);
    d.tick._y = -RIM_R * Math.cos(angle * Math.PI / 180);
    d.tick._rotation = angle;
    d.tick._visible = !p.noLine;
}

// ---- a dan course's panel ------------------------------------------------------------------------------------------

function grade(type, value, target, gold) {
    var d = EXAMS[type];
    var under = d != undefined && d.under;
    if (gold > 0 && (under ? value < gold : value >= gold)) return "gold";
    return (under ? value < target : value >= target) ? "red" : "no";
}

function dressDan(first) {
    var dan = panel.dan;
    tint(dan.rule, TRACK);
    var count = Wd.get("dan.exam.count");
    count = count == undefined ? 0 : Math.min(4, count);
    for (var e = 0; e < 4; e++) {
        var row = dan["x" + e];
        row._visible = e < count;
        if (e >= count) continue;
        var type = Wd.get("dan.exam.type", e);
        var d = EXAMS[type];
        if (d == undefined) d = { glyph: "?", name: type, unit: "", under: false };
        var target = Wd.get("dan.exam.target", e), gold = Wd.get("dan.exam.gold", e), value = Wd.get("dan.exam.value", e);
        target = target == undefined ? 0 : target;
        gold = gold == undefined ? 0 : gold;
        value = value == undefined ? 0 : value;
        var g = grade(type, value, target, gold);
        var colour = g == "gold" ? GOLD : g == "red" ? RED : MUTED;
        row.glyph.text = d.glyph;
        row.name.text = d.name;
        row.rule.text = Wd.format(target, "{,}") + d.unit + (d.under ? " 未満" : " 以上")
            + (gold > 0 ? "  ·  金 " + Wd.format(gold, "{,}") + d.unit + (d.under ? " 未満" : "") : "");
        row.value.text = Wd.format(value, "{,}") + d.unit;
        row.mark.text = g == "gold" ? "金" : g == "red" ? "合格" : "不合格";
        tint(row.mark, colour);
        tint(row.ring, colour, g == "no" ? 0.4 : 1);
        tint(row.glyph, g == "no" ? MUTED : WHITE);
    }
    var y = 34 + 44 * count + 6;
    dan.songsHead.text = "課題曲";
    dan.colGood.text = "良";
    dan.colOk.text = "可";
    dan.colBad.text = "不可";
    tint(dan.colGood, GOLD);
    dan.songsHead._y = dan.colGood._y = dan.colOk._y = dan.colBad._y = y;
    var songs = 0;
    while (songs < 3 && Wd.get("dan.songTitle", songs) != undefined) songs++;
    for (var i = 0; i < 3; i++) {
        var sr = dan["s" + i];
        sr._visible = i < songs;
        if (i >= songs) continue;
        sr._y = y + 28 + 30 * i;
        var good = Wd.get("dan.songGood", i);
        sr.num.text = "" + (i + 1);
        sr.title.text = Wd.get("dan.songTitle", i);
        sr.good.text = good == undefined ? "–" : Wd.format(good, "{,}");
        sr.ok.text = good == undefined ? "–" : Wd.format(Wd.get("dan.songOk", i), "{,}");
        sr.bad.text = good == undefined ? "–" : Wd.format(Wd.get("dan.songBad", i), "{,}");
        sr._alpha = good == undefined ? 45 : 100;
    }
    dan.totals._y = y + 28 + 30 * songs + 12;
    dan.totals.text = "最大コンボ " + Wd.format(Wd.get("result.maxCombo", first.n), "{,}") + "   ·   連打 "
        + Wd.format(Wd.get("result.rolls", first.n), "{,}") + "   ·   魂ゲージ " + Math.round(first.gauge * 100) + "%";
}

// Who played (a name pill with the course: one per half with two players).
function dressWho(who, p) {
    var name = Wd.get("player.name", p.n);
    who.name.text = name == undefined ? "Guest" : name;
    who.tag.side.text = p.n + "P";
    tint(who.tag.disc, "player." + p.n);
    who.crest.glyph.text = COURSE_GLYPH[p.course];
    tint(who.crest.disc, "course." + COURSE_KEYS[p.course]);
    who.course.text = COURSE_EN[p.course] + (p.level == undefined ? "" : "  ★" + p.level);
}

// The outcome and the counts under a drum (two players).
function dressLow(low, p) {
    low.outcome.text = p.outcome;
    tint(low.outcome, p.outcomeColour);
    for (var i = 0; i < 6; i++) {
        low["tl" + i].text = p.tally[i][0];
        tint(low["tl" + i], p.tally[i][1]);
        low["tv" + i].text = p.tally[i][2];
        tint(low["r" + i], TRACK);
    }
}

function load() {
    if (Wd.has("result.score", 1))
        players.push(readPlayer(1, self.drum, self.crest, self.crestRainbow, self.crestGlyph, self.ripple));
    if (Wd.has("result.score", 2))
        players.push(players.length == 0
            ? readPlayer(2, self.drum, self.crest, self.crestRainbow, self.crestGlyph, self.ripple)
            : readPlayer(2, self.drum2, self.crest2, self.crestRainbow2, self.crestGlyph2, self.ripple2));
    if (players.length == 0)
        return;
    two = players.length == 2;
    // Where each drum goes, and how big it is there.
    if (two) {
        players[0].to = [320, 336, 0.7];
        players[1].to = [960, 336, 0.7];
    } else {
        players[0].to = [360, 372, 1];
    }

    var genre = Wd.get("song.genre");
    genreRgb = genre != undefined && Wd.color("genre." + genre) != undefined ? "genre." + genre : "genre.none";
    var first = players[0];
    header.title.text = Wd.get("song.title") == undefined ? "" : Wd.get("song.title");
    // One player: their course in the header; two: each pill has its own.
    header.meta.text = (GENRE_NAME[genre] == undefined ? "" : GENRE_NAME[genre]) + (two ? ""
        : (GENRE_NAME[genre] == undefined ? "" : "  ·  ") + COURSE_EN[first.course] + (first.level == undefined ? "" : "  ★" + first.level));
    header.courseGlyph.text = two ? "" : COURSE_GLYPH[first.course];
    header.courseDisc._visible = !two;
    tint(header.courseDisc, "course." + COURSE_KEYS[first.course]);
    tint(header.dot, genreRgb);
    if (DAN) {
        // The rank: its crest in the tier's colour (kyu blue, dan red, the masters gold, a challenge purple).
        var rank = Wd.get("dan.rank");
        var played = Wd.get("dan.songsPlayed");
        header.title.text = Wd.get("dan.name") == undefined ? "" : Wd.get("dan.name");
        header.meta.text = "Dan dojo" + (played == undefined ? "" : "  ·  " + played + (played == 1 ? " song played" : " songs played"));
        header.courseGlyph.text = rank == undefined ? "段" : rank <= 10 ? "級" : rank <= 20 ? "段" : rank <= 24 ? "達" : "挑";
        tint(header.courseDisc, rank == undefined || (rank > 10 && rank <= 20) ? RED : rank <= 10 ? "blue" : rank <= 24 ? GOLD : "course.ura");
        tint(header.dot, RED);
    }

    for (var i = 0; i < players.length; i++)
        dressDrum(players[i]);
    self.drum2._visible = self.crest2._visible = self.crestRainbow2._visible = self.crestGlyph2._visible = self.ripple2._visible = two;
    self.low1._visible = self.low2._visible = self.who1._visible = self.who2._visible = two;
    panel._visible = !two;
    if (two) {
        dressLow(self.low1, players[0]);
        dressLow(self.low2, players[1]);
        dressWho(self.who1, players[0]);
        dressWho(self.who2, players[1]);
    } else {
        panel.outcome.text = first.outcome;
        tint(panel.outcome, first.outcomeColour);
        var pct = Math.round(first.gauge * 100), linePct = Math.round(first.clearLine * 100);
        panel.outcomeNote.text = first.allGood ? "Every note GOOD  ·  soul gauge " + pct + "%"
            : first.fullCombo ? "No note missed  ·  soul gauge " + pct + "%"
            : first.cleared ? "Soul gauge " + pct + "%  ·  past the clear line"
            : "Soul gauge " + pct + "%  ·  the line was at " + linePct + "%";
        tint(panel.rule1, TRACK);
        for (var k = 0; k < 6; k++) {
            panel["tl" + k].text = first.tally[k][0];
            tint(panel["tl" + k], first.tally[k][1]);
            panel["tv" + k].text = first.tally[k][2];
            panel["tl" + k]._visible = panel["tv" + k]._visible = !DAN;
        }
        panel.dan._visible = DAN;
        panel.rule1._visible = !DAN;
        if (DAN) {
            var songsPlayed = Wd.get("dan.songsPlayed"), songCount = 0;
            while (songCount < 6 && Wd.get("dan.songTitle", songCount) != undefined) songCount++;
            panel.outcomeNote.text = PASSED == "gold" ? "Every exam at gold" : PASSED == "red" ? "Every exam passed"
                : songsPlayed != undefined && songsPlayed < songCount ? "The course ended after song " + songsPlayed : "An exam was missed";
            dressDan(first);
        }
    }

    // The bottom bar's name pill: one player only (two have theirs over the drums).
    var name = Wd.get("player.name", first.n);
    root.name.text = name == undefined ? "" : name;
    root.side.text = first.n + "P";
    tint(root.tag, "player." + first.n);
    tint(root.hintDon, RED);
    root.hint.text = "Don  ·  continue";
    root.pill._visible = root.tag._visible = root.side._visible = root.name._visible = name != undefined && !two;
}

// ---- each frame ------------------------------------------------------------------------------------------------------

function drawPlayer(p, q, keep, g, drop) {
    var d = p.drum, to = p.to;
    var x = FROM_X + (to[0] - FROM_X) * q, y = FROM_Y + (to[1] - FROM_Y) * q, size = 1 + (to[2] - 1) * q;
    d._x = x;
    d._y = y;
    d._xscale = d._yscale = size * 100;

    // The shutter's white mark becomes the drumhead's faint genre mark, then leaves for the wheel's.
    var mark = d.mark;
    var markScale = 180 / 280 + (1 - 180 / 280) * q;
    mark._xscale = mark._yscale = markScale * 100;
    mark._rotation = -24 * q;
    tint(mark, mix(WHITE, genreRgb, q), (0.95 + (0.12 - 0.95) * q) * keep);
    d.outer._alpha = 12 * (1 - q);

    // The gauge fills to its end as the score counts up.
    var n = Math.floor(p.lit * g + 0.0001);
    for (var s = 0; s < SEGMENTS; s++) {
        var seg = d["s" + s];
        if (s < n)
            tint(seg, s < p.clearSeg ? RED : GOLD, keep);
        else
            tint(seg, TRACK, q * keep);
    }
    tint(d.tick, WHITE, q * keep);
    d.score.text = Wd.format(p.score * g, "{,}");
    d.score._alpha = d.scoreLabel._alpha = q * keep * 100;
    d.delta._alpha = d.deltaNote._alpha = drop * keep * 100;
    tint(d.rim, p.cleared ? RED : mix(RED, GREY_RIM, drop), keep);
    d.head._alpha = keep * 100;

    var crest = p.allGood ? p.rainbow : p.crest;
    (p.allGood ? p.crest : p.rainbow)._alpha = 0;
    crest._x = p.glyph._x = x;
    crest._y = p.glyph._y = y - CREST_UP * size;
    crest._alpha = p.glyph.text != "" ? drop * keep * 100 : 0;
    crest._xscale = crest._yscale = (160 - 60 * drop) * size;
    p.glyph._alpha = crest._alpha;
    p.glyph._xscale = p.glyph._yscale = crest._xscale;

    // A full combo rings the drum once.
    var rp = clamp((t - CREST_AT) / 34);
    p.ripple._x = x;
    p.ripple._y = y;
    p.ripple._alpha = p.fullCombo && rp > 0 && rp < 1 ? 60 * (1 - rp) * keep : 0;
    p.ripple._xscale = p.ripple._yscale = (0.85 + 0.75 * easeOut(rp)) * size * 100;
    if (p.fullCombo)
        tint(p.ripple, p.allGood ? WHITE : GOLD);
}

function draw() {
    var x = exiting < 0 ? 0 : clamp(exiting / EXIT);
    var keep = 1 - x;          // what clears away on the exit

    var doors = easeOut(clamp(t / OPEN));
    root.doorL._x = 640 - 880 * doors;
    root.doorR._x = 640 + 880 * doors;
    root.doorL._visible = root.doorR._visible = doors < 1;

    var q = ease(clamp((t - MOVE_AT) / MOVE));
    var a = easeOut(clamp((t - IN_AT) / IN)) * keep;
    var g = easeOut(clamp((t - GAUGE_AT) / GAUGE));
    var drop = easeOut(clamp((t - CREST_AT) / CREST));
    for (var i = 0; i < players.length; i++)
        drawPlayer(players[i], q, keep, g, drop);

    header._alpha = a * 100;
    header._x = 40 - 24 * (1 - a);
    panel._alpha = a * 100;
    panel._x = 720 + 40 * (1 - a) + 60 * x;
    panel.outcome._alpha = panel.outcomeNote._alpha = drop * 100;
    for (var r = 0; r < 3; r++)
        self["bgRing" + r]._alpha = two ? 0 : [6, 4.5, 3][r] * a;
    if (two) {
        self.who1._alpha = self.who2._alpha = a * 100;
        self.low1._alpha = self.low2._alpha = a * 100;
        self.low1.outcome._alpha = self.low2.outcome._alpha = drop * 100;
    }
    root.hint._alpha = root.hintDon._alpha = (waited >= HOLD ? 1 : 0) * keep * 100;
}

this.onEnterFrame = function() {
    var don = hitNow;
    hitNow = false;
    waited++;
    if (exiting >= 0) {
        exiting++;
        draw();
        // A refusal (printed for whoever debugs) keeps the results up.
        if (exiting >= EXIT && !asked)
            asked = Wd.request("result.continue");
        return;
    }
    var previous = t;
    t++;
    if (don && waited >= HOLD) {
        if (t < CREST_AT + CREST)
            t = CREST_AT + CREST;
        else
            exiting = 0;
    } else if (waited >= LIMIT) {
        exiting = 0;
    }
    if (players.length > 0) {
        var first = players[0];
        if (t == GAUGE_AT && first.lit > 0)
            Wd.request("sound.play", "result.gauge-fill");
        if (previous < CREST_AT && t >= CREST_AT) {
            var cue = DAN ? (PASSED == "gold" ? "result.full-gauge" : PASSED == "red" ? "result.clear" : "result.fail")
                : first.allGood ? "result.perfect" : !first.cleared ? "result.fail"
                : first.gauge >= 1 ? "result.full-gauge" : "result.clear";
            Wd.request("sound.play", cue);
        }
    }
    draw();
};

load();
draw();
stop();
