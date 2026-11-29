// The results, Drumhead look (one drum's: the first that played; ponytail: 2P shows player 1 only until its layout).
// Opens on the shutter's shut drum: the doors part, the drum glides to the left third, the soul gauge fills round its
// rim while the score counts up, then the crown crest lands on the rim. A DON skips to the end; another (after a
// moment) clears the screen to the bare drum and asks the engine to go on (result.continue): the song wheel grows from
// that drum (scenes.json opensFrom). Fifteen seconds go on by themselves.

var HOLD = 60;            // frames before a DON counts (a late hit of the song must not skip the results)
var LIMIT = 15 * 60;
var OPEN = 30;            // the doors
var MOVE_AT = 4, MOVE = 38;
var IN_AT = 24, IN = 24;  // header and panel
var GAUGE_AT = 36, GAUGE = 60;
var CREST_AT = GAUGE_AT + GAUGE, CREST = 12;
var EXIT = 16;
var FROM_X = 640, FROM_Y = 360, TO_X = 360, TO_Y = 372;
var SEGMENTS = 50;

var WHITE = [243, 235, 232], MUTED = [179, 165, 166], GOLD = [242, 193, 78], RED = [214, 34, 43];
var TRACK = [38, 30, 33], GREY_RIM = [58, 47, 51], ROLL = [240, 180, 58];
var COURSES = { easy: 0, normal: 1, hard: 2, oni: 3, ura: 4 };
var COURSE_EN = ["Easy", "Normal", "Hard", "Oni", "Ura"];
var COURSE_GLYPH = ["易", "普", "難", "鬼", "裏"];
var COURSE_RGB = [[240, 138, 42], [124, 191, 58], [74, 143, 214], [224, 54, 122], [138, 82, 217]];
var GENRE_NAME = { jpop: "Pop", anime: "Anime", vocaloid: "Vocaloid", doyo: "Children & folk", variety: "Variety",
    classic: "Classical", game: "Game music", namco: "Namco original" };
var GENRE_RGB = { jpop: [224, 80, 122], anime: [240, 122, 58], vocaloid: [47, 181, 172], doyo: [74, 155, 224],
    variety: [107, 191, 74], classic: [176, 138, 90], game: [122, 106, 224], namco: [217, 166, 46] };

var self = this;
var drumClip = this.drum, header = this.header, panel = this.panel;
var t = 0, waited = 0;
var exiting = -1;         // frames into the exit, -1 before it
var asked = false;
var hitNow = false;

Wd.on("drum.hit", function(side, part) { if (part == "don") hitNow = true; }, 1);
Wd.on("drum.hit", function(side, part) { if (part == "don") hitNow = true; }, 2);

function clamp(v) { return v < 0 ? 0 : v > 1 ? 1 : v; }
function easeOut(v) { return 1 - Math.pow(1 - v, 3); }
function ease(v) { return v < 0.5 ? 4 * v * v * v : 1 - Math.pow(-2 * v + 2, 3) / 2; }
function mix(a, b, k) { return [a[0] + (b[0] - a[0]) * k, a[1] + (b[1] - a[1]) * k, a[2] + (b[2] - a[2]) * k]; }
function tint(clip, rgb, alpha) {
    clip.transform.colorTransform = new flash.geom.ColorTransform(rgb[0] / 255, rgb[1] / 255, rgb[2] / 255,
        alpha == undefined ? 1 : alpha, 0, 0, 0, 0);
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
function num(name, fallback) {
    var v = Wd.get(name, player);
    return v == undefined ? fallback : v;
}

// ---- what is shown (the engine tells the results before the first frame) ---------------------------------------

var player = 1, score = 0, gauge = 0, clearLine = 0.8, cleared = false, fullCombo = false, allGood = false;
var genreRgb = MUTED, lit = 0, clearSeg = 40, best;

function load() {
    if (Wd.has("result.score", 1)) player = 1;
    else if (Wd.has("result.score", 2)) player = 2;
    else return;

    score = num("result.score", 0);
    best = Wd.get("result.best", player);
    var good = num("result.good", 0), ok = num("result.ok", 0), bad = num("result.bad", 0);
    gauge = num("result.gauge", 0);
    clearLine = num("result.gaugeClearLine", 0.8);
    cleared = Wd.get("result.cleared", player) == true;
    fullCombo = Wd.get("result.fullCombo", player) == true;
    allGood = fullCombo && ok == 0;
    var course = COURSES[Wd.get("result.course", player)];
    if (course == undefined) course = 3;
    var genre = Wd.get("song.genre");
    genreRgb = GENRE_RGB[genre] == undefined ? MUTED : GENRE_RGB[genre];
    lit = Math.round(gauge * SEGMENTS);
    clearSeg = Math.round(clearLine * SEGMENTS);

    header.title.text = Wd.get("song.title") == undefined ? "" : Wd.get("song.title");
    var level = Wd.get("play.level", player);
    header.meta.text = (GENRE_NAME[genre] == undefined ? "" : GENRE_NAME[genre] + "  ·  ") + COURSE_EN[course]
        + (level == undefined ? "" : "  ★" + level);
    header.courseGlyph.text = COURSE_GLYPH[course];
    tint(header.courseDisc, COURSE_RGB[course]);
    tint(header.dot, genreRgb);

    drumClip.scoreLabel.text = "Score";
    drumClip.score.text = "0";
    if (best == undefined) {
        drumClip.delta.text = "";
        drumClip.deltaNote.text = "";
    } else if (score > best) {
        drumClip.delta.text = "+" + thousands(score - best);
        drumClip.deltaNote.text = "new best";
    } else {
        drumClip.delta.text = score == best ? "±0" : "−" + thousands(best - score);
        tint(drumClip.delta, MUTED);
        drumClip.deltaNote.text = "best " + thousands(best);
    }

    var pct = Math.round(gauge * 100), linePct = Math.round(clearLine * 100);
    panel.outcome.text = allGood ? "Donderful combo" : fullCombo ? "Full combo" : cleared ? "Cleared" : "Not cleared";
    tint(panel.outcome, fullCombo ? GOLD : cleared ? WHITE : MUTED);
    panel.outcomeNote.text = allGood ? "Every note GOOD  ·  soul gauge " + pct + "%"
        : fullCombo ? "No note missed  ·  soul gauge " + pct + "%"
        : cleared ? "Soul gauge " + pct + "%  ·  past the clear line"
        : "Soul gauge " + pct + "%  ·  the line was at " + linePct + "%";
    tint(panel.rule1, TRACK);

    var judged = good + ok + bad;
    var acc = judged == 0 ? 100 : Math.round((good + ok * 0.5) / judged * 1000) / 10;
    var accText = "" + acc;
    if (accText.indexOf(".") < 0) accText += ".0";
    var TALLY = [["良", GOLD, thousands(good)], ["可", WHITE, thousands(ok)], ["不可", MUTED, thousands(bad)],
        ["連打", ROLL, thousands(num("result.rolls", 0))], ["Max combo", MUTED, thousands(num("result.maxCombo", 0))],
        ["Accuracy", MUTED, accText + "%"]];
    for (var i = 0; i < TALLY.length; i++) {
        panel["tl" + i].text = TALLY[i][0];
        tint(panel["tl" + i], TALLY[i][1]);
        panel["tv" + i].text = TALLY[i][2];
    }

    if (allGood) {
        self.crestGlyph.text = "極";
    } else {
        self.crestGlyph.text = fullCombo ? "全" : cleared ? "成" : "";
        tint(self.crest, fullCombo ? GOLD : MUTED);
    }

    var name = Wd.get("player.name", player);
    self.name.text = name == undefined ? "" : name;
    self.side.text = player + "P";
    tint(self.tag, player == 1 ? RED : [66, 169, 207]);
    tint(self.hintDon, RED);
    self.hint.text = "Don  ·  continue";
    var showPlayer = name != undefined;
    self.pill._visible = self.tag._visible = self.side._visible = self.name._visible = showPlayer;

    // The clear line's tick on the gauge.
    var tickAngle = clearLine * 360;
    drumClip.tick._x = 232.5 * Math.sin(tickAngle * Math.PI / 180);
    drumClip.tick._y = -232.5 * Math.cos(tickAngle * Math.PI / 180);
    drumClip.tick._rotation = tickAngle;
}

// ---- each frame ------------------------------------------------------------------------------------------------------

function draw() {
    var x = exiting < 0 ? 0 : clamp(exiting / EXIT);
    var keep = 1 - x;          // what clears away on the exit

    var doors = easeOut(clamp(t / OPEN));
    self.doorL._x = 640 - 880 * doors;
    self.doorR._x = 640 + 880 * doors;
    self.doorL._visible = self.doorR._visible = doors < 1;

    var q = ease(clamp((t - MOVE_AT) / MOVE));
    drumClip._x = FROM_X + (TO_X - FROM_X) * q;
    drumClip._y = FROM_Y + (TO_Y - FROM_Y) * q;

    // The shutter's white mark becomes the drumhead's faint genre mark, then leaves for the wheel's.
    var mark = drumClip.mark;
    var markScale = 180 / 280 + (1 - 180 / 280) * q;
    mark._xscale = mark._yscale = markScale * 100;
    mark._rotation = -24 * q;
    tint(mark, mix(WHITE, genreRgb, q), (0.95 + (0.12 - 0.95) * q) * keep);
    drumClip.outer._alpha = 12 * (1 - q);

    var a = easeOut(clamp((t - IN_AT) / IN)) * keep;
    header._alpha = a * 100;
    header._x = 40 - 24 * (1 - a);
    panel._alpha = a * 100;
    panel._x = 720 + 40 * (1 - a) + 60 * x;
    for (var r = 0; r < 3; r++)
        self["bgRing" + r]._alpha = [6, 4.5, 3][r] * a;

    // The gauge fills to its end as the score counts up.
    var g = easeOut(clamp((t - GAUGE_AT) / GAUGE));
    var n = Math.floor(lit * g + 0.0001);
    for (var s = 0; s < SEGMENTS; s++) {
        var seg = drumClip["s" + s];
        if (s < n)
            tint(seg, s < clearSeg ? RED : GOLD, keep);
        else
            tint(seg, TRACK, q * keep);
    }
    tint(drumClip.tick, WHITE, q * keep);
    drumClip.score.text = thousands(score * g);
    drumClip.score._alpha = drumClip.scoreLabel._alpha = q * keep * 100;

    var c = clamp((t - CREST_AT) / CREST);
    var drop = easeOut(c);
    drumClip.delta._alpha = drumClip.deltaNote._alpha = drop * keep * 100;
    panel.outcome._alpha = panel.outcomeNote._alpha = drop * 100;
    var crest = allGood ? self.crestRainbow : self.crest;
    var shownCrest = self.crestGlyph.text != "";
    crest._alpha = shownCrest ? drop * keep * 100 : 0;
    crest._xscale = crest._yscale = 160 - 60 * drop;
    self.crestGlyph._alpha = crest._alpha;
    self.crestGlyph._xscale = self.crestGlyph._yscale = crest._xscale;
    tint(drumClip.rim, cleared ? RED : mix(RED, GREY_RIM, drop), keep);
    drumClip.head._alpha = keep * 100;

    // A full combo rings the drum once.
    var rp = clamp((t - CREST_AT) / 34);
    self.ripple._alpha = fullCombo && rp > 0 && rp < 1 ? 60 * (1 - rp) * keep : 0;
    self.ripple._xscale = self.ripple._yscale = (0.85 + 0.75 * easeOut(rp)) * 100;
    if (fullCombo)
        tint(self.ripple, allGood ? WHITE : GOLD);

    self.hint._alpha = self.hintDon._alpha = (waited >= HOLD ? 1 : 0) * keep * 100;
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
    if (Wd.has("result.score", player)) {
        if (t == GAUGE_AT && lit > 0)
            Wd.request("sound.play", "result.gauge-fill");
        if (previous < CREST_AT && t >= CREST_AT) {
            var cue = allGood ? "result.perfect" : !cleared ? "result.fail"
                : gauge >= 1 ? "result.full-gauge" : "result.clear";
            Wd.request("sound.play", cue);
        }
    }
    draw();
};

load();
draw();
stop();
