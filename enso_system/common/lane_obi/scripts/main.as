// The board: score, combo, the drum and this play's counts (the song's progress is under its title, song_info; the
// course and the pause button are on the name plate, player_name). With two players each lane arranges itself
// (play.lane, play.lanes): its counts on the outer side, its score towards the other lane.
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

// These rings follow the drum but extend across the stage.
Wd.on("play.fullScreenVideo", function(on) {
    self.ring0._visible = self.ring1._visible = self.ring2._visible = on != true;
});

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

// Drumrolls and balloons in one count (the others are bound fields).
var rolls = 0, balloons = 0;
Wd.on("play.rollHits", function(value) { rolls = value == undefined ? 0 : value; self.counts.pRoll.roll.text = "" + (rolls + balloons); });
Wd.on("play.balloonHits", function(value) { balloons = value == undefined ? 0 : value; self.counts.pRoll.roll.text = "" + (rolls + balloons); });

// Where things go, in the board's own units: alone (under the lane), or the top or bottom of two (the drum and score
// centred on the lane with its note names).
var DRUM = ["disc", "ring0", "ring1", "ring2", "don_left", "don_right", "ka_left", "ka_right", "combo", "score", "scoreLabel"];
var drumY = [];
for (var i = 0; i < DRUM.length; i++) {
    drumY.push(self[DRUM[i]]._y);
}
var scoreX = self.score._x, labelX = self.scoreLabel._x;
function arrange() {
    var lanes = Wd.get("play.lanes"), lane = Wd.get("play.lane");
    var two = lanes == 2;
    var top = lane != 1;
    // A stage narrower than 1280 (4:3; scenes.json "narrow": "center"): gameplay stays centred, so the 1280 box's left
    // is cut by this much (board units). The score goes above the drum (one player, and the top of two lanes) or under
    // it (the bottom lane), the drum where it was.
    var width = Wd.get("stage.width");
    var cut = width != undefined && width < 1280 ? (1280 - width) / 2 / 0.9 : 0;
    self.counts._visible = showCounts && Wd.get("dan.rank") == undefined;
    var lowered = Wd.get("play.laneBottom") == true;
    // Below the progress bar, clear of notes flying to the gauge.
    self.counts._y = !two ? (lowered ? -496 : 199.7) : top ? -51.4 : 227.8;
    var down = two ? 14.3 : 0;
    for (var k = 0; k < DRUM.length; k++) {
        self[DRUM[k]]._y = drumY[k] + down;
    }
    // Stacked: the score's right edge at the drum's (300).
    var stacked = cut > 0;
    var scoreY = !stacked ? 3 + down : !two ? (lowered ? -118 : -100) : top ? -104 : 133;
    self.score._x = stacked ? -30 : scoreX;
    self.scoreLabel._x = stacked ? -30 : labelX;
    self.score._y = scoreY;
    self.scoreLabel._y = scoreY - 3;
}
Wd.on("play.lanes", arrange);
Wd.on("play.laneBottom", arrange);
Wd.on("play.lane", arrange);
Wd.on("dan.rank", arrange);
Wd.on("stage.width", arrange);

arrange();

stop();
