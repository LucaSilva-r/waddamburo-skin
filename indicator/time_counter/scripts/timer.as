// The timer: the screen's countdown (timer.left, seconds; none: no timer runs, and it hides) and, on song select, the
// song tab (song.stage 1 to 4, red for the credit's last song: song.finalStage). The engine counts; this draws. The
// ring is the time left of the countdown's start (the most seen since it began: the engine gives no total), running
// down clockwise from the top. The last ten seconds turn it red, each with a small jump and a ripple.

var self = this;
var left;                 // seconds left, undefined while no timer runs
var total;                // the countdown's length (its first value; a restart sets it again)
var sec;                  // whole seconds shown
var stage;
var finalStage = false;
var shown = true;
var tick = 0;             // frames left of the tick animation

var PIECES = 120;         // ring pieces, 3 degrees each
var TEXT = Wd.color("text"), RED = Wd.color("red");
if (TEXT == undefined) TEXT = 0xf3ebe8; // (no skin theme: a movie viewed on its own)
if (RED == undefined) RED = 0xd6222b;
var ring = self.face.ring;
for (var i = 0; i < PIECES; i++) {
    ring.attachMovie("segment", "p" + i, i)._rotation = i * 360 / PIECES;
}
var ringColour;

// The pieces are white: each is tinted (a colour on the holder does not reach attached clips).
function colour(c) {
    if (c == ringColour) return;
    ringColour = c;
    var tint = new flash.geom.ColorTransform((c >> 16 & 255) / 255, (c >> 8 & 255) / 255, (c & 255) / 255, 1, 0, 0, 0, 0);
    for (var i = 0; i < PIECES; i++) ring["p" + i].transform.colorTransform = tint;
}

function drawRing() {
    var part = left == undefined || total == undefined || total <= 0 ? 0 : Math.max(0, Math.min(1, left / total));
    var lit = part * PIECES;
    for (var i = 0; i < PIECES; i++) {
        var piece = ring["p" + i];
        // The last piece fades as it goes, so the ring shortens smoothly.
        piece._visible = i < lit;
    }
    colour(sec != undefined && sec <= 9 ? RED : TEXT);
    for (var j = 0; j < PIECES && j < lit; j++) ring["p" + j]._alpha = j + 1 <= lit ? 100 : (lit - j) * 100;
}

function refresh() {
    self.face._visible = sec != undefined;
    self.face.digits.text = sec == undefined ? "" : "" + sec;
    var small = sec != undefined && sec >= 100 ? 75 : 100;
    self.face.digits._xscale = small;
    self.face.digits._yscale = small;
    drawRing();

    var tab = stage != undefined && stage >= 1 && stage <= 4;
    self.song._visible = tab;
    self.song.normal.text = tab && !finalStage ? stage + "曲目" : "";
    self.song.final.text = tab && finalStage ? stage + "曲目" : "";
    self._visible = shown;
}

Wd.on("timer.left", function(value) {
    var before = sec;
    if (value == undefined) total = undefined;
    else if (total == undefined || value > total) total = value;
    left = value;
    sec = value == undefined ? undefined : Math.ceil(value);
    if (sec != before && sec != undefined && sec <= 9) tick = 24;
    refresh();
});
Wd.on("timer.shown", function(flag) {
    shown = flag != false;
    refresh();
});
Wd.on("song.stage", function(number) {
    stage = number;
    refresh();
});
Wd.on("song.finalStage", function(flag) {
    finalStage = flag == true;
    refresh();
});

this.onEnterFrame = function() {
    // The tick: the face jumps a little and settles, a ring ripples out from it and fades.
    var t = tick / 24;
    var size = 100 + (tick > 12 ? (tick - 12) * 0.6 : 0);
    self.face._xscale = size;
    self.face._yscale = size;
    self.ripple._visible = tick > 0 && self.face._visible;
    self.ripple._xscale = self.ripple._yscale = 100 + (1 - t) * 45;
    self.ripple._alpha = t * 70;
    if (tick > 0) tick--;
};

refresh();
stop();
