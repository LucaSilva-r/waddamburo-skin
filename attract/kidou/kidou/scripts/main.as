// The boot: the logo drum comes in and is struck once (a ripple, the rings light up from it), the wordmark rises under
// it, then the game goes on to the main menu, whose first frame is this one's last (logo, rings, wordmark at the same
// places and strengths): one picture, no cut. The game moves on when told so: _global.is_end.

var END = 150;              // frames before the menu
var HIT = 44;               // the strike
var RINGS = [{ clip: this.ring170, r: 170, a: 7 }, { clip: this.ring250, r: 250, a: 13 }, { clip: this.ring360, r: 360, a: 5 },
    { clip: this.ring480, r: 480, a: 3.5 }];
var self = this;
var frame = 0;
var told = false;

function clamp01(v) { return v < 0 ? 0 : v > 1 ? 1 : v; }
// Out with a small overshoot (the drumhead's give).
function backOut(t) { var s = 1.7; t -= 1; return t * t * ((s + 1) * t + s) + 1; }

this.onEnterFrame = function() {
    frame++;
    // The drum comes in: small and faint to its place, settling past it.
    var come = clamp01((frame - 8) / (HIT - 8));
    var size = 55 + 45 * backOut(come);
    // The strike: a swell that settles (as the menu's beat does), one ripple out, a front over the rings.
    var since = frame - HIT;
    var swell = since >= 0 ? 6 * Math.max(0, 1 - since / 20) : 0;
    self.logo._xscale = self.logo._yscale = size + swell;
    self.logo._alpha = 100 * clamp01(come * 2);
    var p = clamp01(since / 48);
    var out = 1 - Math.pow(1 - p, 3);
    self.ripple._xscale = self.ripple._yscale = 100 + 130 * out;
    self.ripple._alpha = since >= 0 ? 70 * (1 - p) : 0;
    var front = 120 + 400 * clamp01(since / 36);
    var settle = clamp01((frame - 20) / 40);
    for (var k = 0; k < RINGS.length; k++) {
        var ring = RINGS[k];
        var gap = (front - ring.r) / 18;
        ring.clip._alpha = ring.a * settle * (1 + (since >= 0 && since < 40 ? 4 * Math.exp(-gap * gap) : 0));
    }
    self.glowDrum._alpha = 22 * clamp01((frame - HIT) / 30);
    // The wordmark rises in after the strike; the note comes and goes before the menu (it has none).
    var words = clamp01((frame - HIT - 8) / 30);
    self.wordmark._alpha = 100 * words;
    self.wordmark._y = 428 + 14 * (1 - words) * (1 - words);
    self.note._alpha = 100 * Math.min(clamp01((frame - 70) / 24), clamp01((END - 8 - frame) / 20));
    if (frame >= END && !told) {
        told = true;
        _global.is_end = true;
    }
};
stop();
