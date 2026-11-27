// The entry as the "Drumhead" main menu. A drum joins with its DON (player.join); a joined drum's DON opens the menu:
// the modes orbit the logo on a dial below it, rims turn it, DON decides (session.start). The engine says who is in
// (player.joined), the countdown (entry.timeLeft: at 0 the session starts as it is) and when the home player setup has
// the drums (entry.setup). Each drum's hits come as drum.hit, heard per drum.

// ponytail: only the modes session.start knows; settings, replays and the rest need engine verbs first.
var MODES = [
    { glyph: "演", name: "Play", desc: "Browse songs and start a game", mode: "normal" },
    { glyph: "段", name: "Dan Dojo", desc: "Course exams, songs back to back", mode: "dan" }
];
var ITEMS = [this.i0, this.i1];

var CX = 640, CY = 280, RADIUS = 250, STEP = 32;   // the dial: centre (the logo), radius, degrees between modes
var BEAT = 47;                                      // frames per pulse (154 BPM, every other beat)

var self = this;
var joined = [false, false];
var setup = false;
var choosing = false;          // the menu is up
var mode = 0;
var done = false;
var frame = 0;
var shown = 0;                 // 0 to 1: how far the dial has come out

// Each item's place on the dial, eased toward its target every frame.
for (var i = 0; i < ITEMS.length; i++) {
    ITEMS[i].glyph.text = MODES[i].glyph;
    ITEMS[i].angle = 90;
    ITEMS[i].size = 100;
    ITEMS[i].lit = 0;
}

// Where a mode sits relative to the chosen one: 0 at the bottom, then alternately right and left.
function offset(i) {
    var n = MODES.length;
    var off = ((i - mode) % n + n) % n;
    if (off > n / 2) {
        off -= n;
    }
    return off;
}

function refresh() {
    if (choosing) {
        self.label.text = MODES[mode].name;
        self.desc.text = MODES[mode].desc;
        self.hintKa.text = "Ka · turn";
        self.hintDon.text = "Don · select";
        place(690);
    } else {
        var anyone = joined[0] || joined[1];
        self.label.text = setup ? "" : anyone ? "Hit DON to start" : "Hit DON to join";
        self.desc.text = setup || anyone ? "" : "Each drum joins with its DON";
        self.hintKa.text = "";
        self.hintDon.text = setup ? "" : anyone ? "Don · start" : "Don · join";
        place(612);
    }
    self.ka0._visible = choosing;
    self.ka1._visible = choosing;
    self.hintKa._visible = choosing;
    self.donChip._visible = self.hintDon.text != "";
}

// The DON hint's chip at x, its words beside it.
function place(x) {
    self.donChip._x = x;
    self.hintDon._x = x + 18;
}

function chooseMode() {
    choosing = true;
    refresh();
}

function start(name) {
    // A refusal (printed for whoever debugs) keeps the screen as it is.
    if (!done && Wd.request("session.start", name)) {
        done = true;
    }
}

this.onEnterFrame = function() {
    frame++;
    // The drum beats: the logo swells on the beat and settles, two ripples take turns spreading out.
    var beat = (frame % BEAT) / BEAT;
    var swell = 100 + 3.5 * Math.max(0, 1 - beat / 0.35);
    self.logo._xscale = swell;
    self.logo._yscale = swell;
    var ripples = [self.ripple0, self.ripple1];
    for (var r = 0; r < 2; r++) {
        var p = ((frame + r * BEAT) % (BEAT * 2)) / (BEAT * 2);
        var out = 1 - Math.pow(1 - p, 3);
        ripples[r]._xscale = 100 + 130 * out;
        ripples[r]._yscale = 100 + 130 * out;
        ripples[r]._alpha = 55 * (1 - p);
    }

    // The dial comes out of the drum when the menu opens.
    shown += ((choosing ? 1 : 0) - shown) * 0.12;
    for (var i = 0; i < ITEMS.length; i++) {
        var item = ITEMS[i];
        var off = offset(i);
        var far = Math.abs(off);
        item.angle += (90 - off * STEP - item.angle) * 0.2;
        item.size += ((far == 0 ? 100 : far == 1 ? 73 : 59) - item.size) * 0.2;
        item.lit += ((far == 0 ? 100 : 0) - item.lit) * 0.25;
        var a = item.angle * Math.PI / 180;
        var radius = RADIUS * (0.55 + 0.45 * shown);
        item._x = CX + radius * Math.cos(a);
        item._y = CY + radius * Math.sin(a);
        item._xscale = item.size * (0.6 + 0.4 * shown);
        item._yscale = item._xscale;
        item._alpha = (far == 0 ? 100 : far == 1 ? 90 : 50) * shown;
        item.hot._alpha = item.lit;
    }
};

Wd.on("player.joined", function(isIn) {
    joined[0] = isIn == true;
    refresh();
}, 1);
Wd.on("player.joined", function(isIn) {
    joined[1] = isIn == true;
    refresh();
}, 2);
// The home setup closes on who plays: straight to the menu.
Wd.on("entry.setup", function(open) {
    var closed = setup && open != true;
    setup = open == true;
    if (closed && (joined[0] || joined[1])) {
        chooseMode();
    }
    refresh();
});
Wd.on("entry.timeLeft", function(left) {
    if (left == 0 && (joined[0] || joined[1])) {
        start(choosing ? MODES[mode].mode : "normal");
    }
});

// A hit of drum d (0 left, 1 right): DON joins, then opens the menu, then decides; a joined drum's rims turn the dial.
function hit(d, side, part) {
    if (done || setup) {
        return;
    }
    if (part == "don") {
        if (!choosing) {
            if (joined[d]) {
                chooseMode();
            } else {
                Wd.request("player.join", d + 1);
            }
        } else if (joined[d]) {
            start(MODES[mode].mode);
        }
        return;
    }
    if (choosing && joined[d]) {
        mode = (mode + (side == "left" ? MODES.length - 1 : 1)) % MODES.length;
        refresh();
    }
}

Wd.on("drum.hit", function(side, part) {
    hit(0, side, part);
}, 1);
Wd.on("drum.hit", function(side, part) {
    hit(1, side, part);
}, 2);

refresh();
stop();
