// The board: score, combo, the drum, the course, the progress and this play's counts. With two players each lane
// arranges itself (play.lane, play.lanes): its course and counts on the outer side, its score towards the other lane.
var self = this;
// Skin settings (off: the counts hidden, the drum stays dark).
var showCounts = Wd.setting("counts") != false, drumHits = Wd.setting("drumHit") != false;
// 1234567 as "1,234,567".
function grouped(n) {
    var s = "" + n;
    var out = "";
    while (s.length > 3) {
        out = "," + s.substr(s.length - 3) + out;
        s = s.substr(0, s.length - 3);
    }
    return s + out;
}

Wd.on("play.score", function(score) {
    self.score.text = score == undefined ? "" : grouped(score);
});
// The drum lights up where it was struck: side is left or right, part is don (the face) or ka (the rim).
Wd.on("drum.hit", function(side, part) {
    // Frames count from 1 in a script: 2 is the first lit frame (1 is the rest, which stops).
    if (drumHits) self[part + "_" + side].gotoAndPlay(2);
});
Wd.on("play.combo", function(combo) {
    // (undefined >= 10 is true in ActionScript 2: asked for outright.)
    self.combo.text = combo != undefined && combo >= 10 ? "" + combo : "";
});

// The course top left, the song's progress under the score and the drum (in the genre's colour).
var COURSE_EN = { easy: "Easy", normal: "Normal", hard: "Hard", oni: "Oni", ura: "Ura" };
var COURSE_GLYPH = { easy: "易", normal: "普", hard: "難", oni: "鬼", ura: "裏" };
// A skin colour (theme.json) as [r, g, b], for the colours this script blends.
function rgb(name) {
    var c = Wd.color(name);
    return [c >> 16 & 255, c >> 8 & 255, c & 255];
}
var COURSE_RGB = { easy: rgb("course.easy"), normal: rgb("course.normal"), hard: rgb("course.hard"), oni: rgb("course.oni"), ura: rgb("course.ura") };
// (Not named course: the timeline's text field has that name.)
var shownCourse = undefined, stars = undefined;

function tint(clip, rgb) {
    clip.transform.colorTransform = new flash.geom.ColorTransform(rgb[0] / 255, rgb[1] / 255, rgb[2] / 255, 1, 0, 0, 0, 0);
}

function showCourse() {
    self.top.crest._visible = shownCourse != undefined;
    if (shownCourse == undefined) {
        self.top.course.text = "";
        return;
    }
    self.top.crest.glyph.text = COURSE_GLYPH[shownCourse];
    tint(self.top.crest.disc, COURSE_RGB[shownCourse]);
    self.top.course.text = COURSE_EN[shownCourse] + (stars != undefined ? "  ★" + stars : "");
}

Wd.on("play.course", function(value) { shownCourse = value; showCourse(); });
Wd.on("play.level", function(value) { stars = value; showCourse(); });
Wd.on("play.progress", function(value) {
    self.progress._xscale = value == undefined ? 0 : Math.max(0, Math.min(1, value)) * 100;
});
// Drumrolls and balloons in one count (the others are bound fields).
var rolls = 0, balloons = 0;
Wd.on("play.rollHits", function(value) { rolls = value == undefined ? 0 : value; self.counts.pRoll.roll.text = "" + (rolls + balloons); });
Wd.on("play.balloonHits", function(value) { balloons = value == undefined ? 0 : value; self.counts.pRoll.roll.text = "" + (rolls + balloons); });

// Where things go, in the board's own units: alone (under the lane, course top left), or the top or bottom of two (the
// course beside the name pill in its corner, the drum and score centred on the lane with its note names).
var DRUM = ["disc", "ring0", "ring1", "ring2", "don_left", "don_right", "ka_left", "ka_right", "combo", "score", "scoreLabel"];
var drumY = [];
for (var i = 0; i < DRUM.length; i++) {
    drumY.push(self[DRUM[i]]._y);
}
var scoreX = self.score._x, labelX = self.scoreLabel._x, progressX = self.progress._x, progressY = self.progress._y;
function arrange() {
    var lanes = Wd.get("play.lanes"), lane = Wd.get("play.lane");
    var two = lanes == 2;
    var top = lane != 1;
    // A stage narrower than 1280 (4:3; scenes.json "narrow": "center"): gameplay stays centred, so the 1280 box's left
    // is cut by this much (board units). The top row moves in by as much; the score goes under the drum (one player),
    // or above the top lane's drum and under the bottom one's (two), the drum where it was.
    var width = Wd.get("stage.width");
    var cut = width != undefined && width < 1280 ? (1280 - width) / 2 / 0.9 : 0;
    self.counts._visible = showCounts && Wd.get("dan.rank") == undefined;
    self.counts._y = !two ? 199.7 : top ? -51.4 : 227.8;
    // The top row (pause button on a phone, course crest, course): level with the name pill.
    self.top._y = !two ? -172.6 : top ? -202.6 : 335.2;
    self.top._x = (two ? 317.4 : 0.8) + cut;
    self.top.pause._visible = top;
    var down = two ? 14.3 : 0;
    for (var k = 0; k < DRUM.length; k++) {
        self[DRUM[k]]._y = drumY[k] + down;
    }
    // Stacked: the score's right edge at the drum's (300).
    var stacked = cut > 0;
    var scoreY = !stacked ? 3 + down : !two ? 123 : top ? -104 : 133;
    self.score._x = stacked ? -30 : scoreX;
    self.scoreLabel._x = stacked ? -30 : labelX;
    self.score._y = scoreY;
    self.scoreLabel._y = scoreY - 3;
    // One progress bar for both (under the song's title, song_info); stacked, under the score from the drum's left.
    self.progressTrack._visible = self.progress._visible = !two;
    self.progressTrack._x = self.progressClip._x = self.progress._x = stacked ? 160 : progressX;
    self.progressTrack._y = self.progressClip._y = self.progress._y = stacked ? 262 : progressY;
}
Wd.on("play.lanes", arrange);
Wd.on("play.lane", arrange);
Wd.on("dan.rank", arrange);
Wd.on("stage.width", arrange);

self.progress._xscale = 0;
showCourse();
arrange();

stop();

// The pause button (a touch or the mouse; Escape too): app.back, the pause menu. A touch on it is the skin's, not a
// drum hit.
var pause = self.top.pause;
Wd.tint(pause.disc, "surface", 0.85);
Wd.tint(pause.ring, "text", 0.35);
Wd.tint(pause.icon, "text", 0.9);
pause.onPress = function() { Wd.tint(pause.ring, "text", 0.9); };
pause.onReleaseOutside = function() { Wd.tint(pause.ring, "text", 0.35); };
pause.onRelease = function() {
    Wd.tint(pause.ring, "text", 0.35);
    Wd.request("app.back");
};
