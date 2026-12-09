// Off in the skin's settings ("flights"): none shown.
this._visible = Wd.setting("flights") != false;
// A note that was hit flies from the target to the gauge: the hits are heard from the provider, each one gets a
// flight of its own (the sprite exported as "flight", a still per note look), moved here along a curve and removed
// when it lands. The lane below the other (play.lane 1, two players) has its gauge under it: its notes curve down.
var self = this;
var MOST = 128;        // flights in the air at once: past that the oldest gives its place
var FRAMES = 30;       // a flight's length
var SMALL = 100, BIG = 150;  // % scales that make a flight the size of its note on the lane
var FROM_X = 413, FROM_Y = 73;          // the target, in this movie's units
var TO_X = 1282, TO_Y = -24;            // the gauge's end over a top lane
var BELOW_Y = 192;                      // the gauge's end under the bottom lane
var BEND_X = 640, BEND_Y = -260;        // the curve's pull (mirrored for the bottom lane)
var next = 0;

function step() {
    // Gone the tick after it lands: the landing tick is drawn (removed on it, the flight stopped a step short of the
    // gauge's end, about where the bar ends).
    if (this.t >= FRAMES) {
        this.removeMovieClip();
        return;
    }
    var t = ++this.t / FRAMES;
    var u = 1 - t;
    var below = Wd.get("play.lane") == 1;
    var toY = below ? BELOW_Y : TO_Y;
    var bendY = below ? 2 * FROM_Y - BEND_Y : BEND_Y;
    this._x = u * u * FROM_X + 2 * u * t * BEND_X + t * t * TO_X;
    this._y = u * u * FROM_Y + 2 * u * t * bendY + t * t * toY;
    this._xscale = this._yscale = this.size * (1 - 0.4 * t);
}

function fly(look, big) {
    var f = self.attachMovie("flight", "f" + next, next);
    next = (next + 1) % MOST;
    f.gotoAndStop(look);
    f.t = 0;
    f.size = big ? BIG : SMALL;
    f._x = FROM_X;
    f._y = FROM_Y;
    f._xscale = f._yscale = f.size;
    f.onEnterFrame = step;
}

// Every note hit, and every hit on a drumroll (balloons and kusudama are not drumrolls: no flights).
Wd.on("note.judged", function(result, big, kind) {
    if (result != "bad") fly(kind, big);
});
Wd.on("roll.hit", function(part, big) {
    fly(part, big);
});
stop();
