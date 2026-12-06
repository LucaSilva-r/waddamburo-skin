// The entry as the "Drumhead" main menu. First "who's playing?" (account.picking): Guest and the stored accounts as
// bubbles on a dial around the logo, rims turn it, DON picks (account.pick); the entry then starts again with that
// player joined. Then a drum joins with its DON (player.join) and a joined drum's DON opens the modes on the same
// dial, DON decides (session.start). The engine says who is in (player.joined), the countdown (entry.timeLeft: at 0
// the session starts as it is) and when the home player setup has the drums (entry.setup). Each drum's hits come as
// drum.hit, heard per drum.

// ponytail: only the modes session.start knows; settings, replays and the rest need engine verbs first.
var MODES = [
    { glyph: "演", name: "Play", desc: "Browse songs and start a game", mode: "normal" },
    { glyph: "段", name: "Dan Dojo", desc: "Course exams, songs back to back", mode: "dan" },
    { glyph: "対", name: "Online", desc: "Play together with someone far away", mode: "online" }
];
var ITEMS = [this.i0, this.i1, this.i2];
// Guest, then account 0, 1, ... (the engine fills acct<i>/avatar). ponytail: ten accounts shown at most.
var FACES = [this.guest, this.acct0, this.acct1, this.acct2, this.acct3, this.acct4, this.acct5, this.acct6, this.acct7,
    this.acct8, this.acct9];

var CX = 640, CY = 280, RADIUS = 250, STEP = 32;   // the dial: centre (the logo), radius, degrees between modes
var BEAT = 47;                                      // frames per pulse (154 BPM, every other beat)
// The background rings stay still; on each pulse a front leaves the logo's edge and brightens them one after another,
// inside out (one front a pulse, done before the next). Each ring's radius and how faint it is at rest (alpha).
var RINGS = [{ clip: this.ring170, r: 170, a: 7 }, { clip: this.ring250, r: 250, a: 13 }, { clip: this.ring360, r: 360, a: 5 },
    { clip: this.ring480, r: 480, a: 3.5 }];
var FRONT_FROM = 120, FRONT_TO = 520, FRONT_FRAMES = 36;

var self = this;
var joined = [false, false];
var setup = false;
var choosing = false;          // the modes are up
var mode = 0;
var done = false;
var frame = 0;
var shown = 0;                 // 0 to 1: how far the modes have come out
var picking = false;           // who's playing? is up
var picked = false;            // a face was chosen: waiting for its player to join
var names = [];
var faceCount = 1;             // Guest and the accounts
var face = 0;                  // the face on the cursor (0 Guest)
var defaulted = false;
var faceShown = 0;
// Play: the screen settles to its bare drum (the dial folds in, the words fade, the rings rest) before the switch, so
// Song Select can open from the same picture: its drum starts here and glides into its wheel.
var LEAVE = 16;                // frames
var leaving = -1;              // the frame the leave began; -1 none
var calm = 1;                  // 1 to 0 while leaving: the beat's swell and the rings' flash die down

function dial(item, angle) {
    item.angle = angle;
    item.size = 100;
    item.lit = 0;
}

for (var i = 0; i < ITEMS.length; i++) {
    ITEMS[i].glyph.text = MODES[i].glyph;
    dial(ITEMS[i], 90);
}
for (var f = 0; f < FACES.length; f++) {
    dial(FACES[f], 90);
    FACES[f]._alpha = 0;
}
FACES[0].glyph.text = "客";

// The first letter or digit of a name ("[LAWN] Red" gives L).
function initial(text) {
    for (var c = 0; c < text.length; c++) {
        var ch = text.charAt(c);
        if (" []()【】「」<>{}._-~*#@!?".indexOf(ch) < 0) {
            return ch.toUpperCase();
        }
    }
    return "";
}

// Where item i of n sits relative to the chosen one: 0 at the bottom, then alternately right and left.
function offset(i, chosen, n) {
    var off = ((i - chosen) % n + n) % n;
    if (off > n / 2) {
        off -= n;
    }
    return off;
}

// Dan Dojo and Online are one player only: greyed out while both drums are in (the engine refuses them too). Online
// also needs the engine's say (lobby.available: an account and a server, or the local test mode).
function locked(i) {
    var m = MODES[i].mode;
    return (m == "dan" || m == "online") && joined[0] && joined[1] || m == "online" && Wd.get("lobby.available") != true;
}
function lockedWhy(i) {
    return joined[0] && joined[1] ? "One player only" : "Needs a TaikOnline account";
}

function faceName(i) {
    return i == 0 ? "Guest" : names[i - 1] == undefined ? "" : names[i - 1];
}

function refresh() {
    var anyone = joined[0] || joined[1];
    if (setup && Wd.get("seat.open") == true) {
        self.label.text = "Who's playing?";
        self.desc.text = "Each drum chooses its own player";
        self.hintKa.text = "Ka · change";
        self.hintDon.text = "Don · ready";
        place(690);
    } else if (picking) {
        self.label.text = faceName(face);
        self.desc.text = "Who's playing?";
        self.hintKa.text = "Ka · choose";
        self.hintDon.text = "Don · play";
        place(690);
    } else if (choosing) {
        self.label.text = MODES[mode].name;
        self.desc.text = locked(mode) ? lockedWhy(mode) : MODES[mode].desc;
        self.hintKa.text = "Ka · turn";
        self.hintDon.text = "Don · select";
        place(690);
    } else {
        self.label.text = setup || picked ? "" : anyone ? "Hit DON to start" : "Hit DON to join";
        self.desc.text = setup || anyone || picked ? "" : "Each drum joins with its DON";
        self.hintKa.text = "";
        self.hintDon.text = setup || picked ? "" : anyone ? "Don · start" : "Don · join";
        place(612);
    }
    var turning = picking || choosing || setup && Wd.get("seat.open") == true;
    self.ka0._visible = turning;
    self.ka1._visible = turning;
    self.hintKa._visible = turning;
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

// Play goes through the leave first; the other modes switch at once.
function choose(name) {
    if (name == "normal" && !done && leaving < 0) {
        leaving = frame;
        sound("enter.songs");
    } else if (name != "normal") {
        start(name);
        sound(done ? "enter." + name : "ui.error");
    }
}

// One of the skin's sounds (sounds/sounds.json); played for a press, it stands in for the engine's don/ka tick.
function sound(name) {
    Wd.request("sound.play", name);
}

// Eases an item of a dial toward its place: off steps from the bottom, out (0 to 1) how far the dial has come out.
function orbit(item, off, step, out) {
    var far = Math.abs(off);
    item.angle += (90 - off * step - item.angle) * 0.2;
    item.size += ((far == 0 ? 100 : far == 1 ? 73 : 62) - item.size) * 0.2;
    item.lit += ((far == 0 ? 100 : 0) - item.lit) * 0.25;
    var a = item.angle * Math.PI / 180;
    var radius = RADIUS * (0.55 + 0.45 * out);
    item._x = CX + radius * Math.cos(a);
    item._y = CY + radius * Math.sin(a);
    item._xscale = item.size * (0.6 + 0.4 * out);
    item._yscale = item._xscale;
    item._alpha = (far == 0 ? 100 : far == 1 ? 90 : Math.max(25, 70 - far * 12)) * out;
    item.hot._alpha = item.lit;
}

this.onEnterFrame = function() {
    frame++;
    // A big interface size: the line under the title goes (no room between the dial and the bar on a phone).
    self.desc._visible = !(Wd.get("ui.scale") >= 1.3);
    if (leaving >= 0) {
        calm = Math.max(0, 1 - (frame - leaving) / LEAVE);
        var words = calm * 100;
        self.label._alpha = words;
        self.desc._alpha = words;
        self.wordmark._alpha = words;
        if (frame - leaving >= LEAVE) {
            start("normal");
        }
    }
    // The drum beats: the logo swells on the beat and settles, two ripples take turns spreading out.
    // Beats so far: the playing song's (music.beat) while one plays, else a steady pulse of BEAT frames.
    var music = Wd.get("music.beat");
    var beats = music != undefined ? music : frame / BEAT;
    var beat = beats - Math.floor(beats);
    var swell = 100 + 3.5 * Math.max(0, 1 - beat / 0.35) * calm;
    self.logo._xscale = swell;
    self.logo._yscale = swell;
    var ripples = [self.ripple0, self.ripple1];
    for (var r = 0; r < 2; r++) {
        var p = (beats + r) / 2;
        p -= Math.floor(p);
        var out = 1 - Math.pow(1 - p, 3);
        ripples[r]._xscale = 100 + 130 * out;
        ripples[r]._yscale = 100 + 130 * out;
        ripples[r]._alpha = 55 * (1 - p) * calm;
    }
    var travel = beat * BEAT / FRONT_FRAMES;    // 0 to 1 while the front crosses; over 1 it has gone
    var front = FRONT_FROM + (FRONT_TO - FRONT_FROM) * travel;
    var strength = (travel > 1 ? 0 : 1 - 0.5 * travel) * calm;
    for (var k = 0; k < RINGS.length; k++) {
        var ring = RINGS[k];
        var gap = (front - ring.r) / 18;
        ring.clip._alpha = ring.a * (1 + 3 * Math.exp(-gap * gap) * strength);
    }

    nowPlaying(beat);
    atmosphere();

    // One dial at a time comes out of the drum: the faces while choosing who plays, then the modes.
    faceShown += ((picking ? 1 : 0) - faceShown) * 0.12;
    shown += ((choosing && !picking && !setup && leaving < 0 ? 1 : 0) - shown) * (leaving < 0 ? 0.12 : 0.3);
    // Up to nine faces sit 40 degrees apart around the bottom; more spread around the whole drum.
    var faceStep = Math.min(40, 360 / faceCount);
    for (var f = 0; f < FACES.length; f++) {
        if (f < faceCount) {
            orbit(FACES[f], offset(f, face, faceCount), faceStep, faceShown);
        } else {
            FACES[f]._alpha = 0;
        }
    }
    for (var i = 0; i < ITEMS.length; i++) {
        orbit(ITEMS[i], offset(i, mode, MODES.length), STEP, shown);
        if (locked(i)) {
            ITEMS[i]._alpha *= 0.35;
        }
    }
    if (self.seatFrame != undefined) {
        self.seatFrame();
    }
};

// The music player, bottom left (music.*: the engine plays random songs; the media keys pause, skip, go back): the
// disc turns while it plays and beats with the song, the title and artist beside it.
var npShown = 0;
self.npDisc._alpha = self.npTitle._alpha = self.npArtist._alpha = 0;
function nowPlaying(beat) {
    var title = Wd.get("music.title");
    var paused = Wd.get("music.paused") == true;
    npShown += ((title != undefined ? 1 : 0) - npShown) * 0.15;
    if (title != undefined) {
        self.npTitle.text = title;
        // No artist (many charts name none): the folder it is listed in.
        var artist = Wd.get("music.artist");
        var under = artist != undefined && artist != "" ? artist : Wd.get("music.category");
        self.npArtist.text = paused ? "Paused" : under == undefined ? "" : under;
    }
    var pulse = paused ? 100 : 100 + 12 * Math.max(0, 1 - beat / 0.3);
    self.npDisc._xscale = self.npDisc._yscale = pulse;
    if (!paused) {
        self.npDisc._rotation += 1.5;
    }
    self.npDisc._alpha = npShown * (paused ? 45 : 100);
    self.npTitle._alpha = self.npArtist._alpha = npShown * (paused ? 60 : 100);
}

// Blurred song background (crossfading songBg0/songBg1) with subtle GPU audio-reactive shading (menu_bg.slang).
var bgAlpha = [0, 0];
self.flash0._visible = false;
self.flash1._visible = false;
self.glowDrum._visible = false;
self.songBg0._alpha = self.songBg1._alpha = 0;
// One additive overlay carries the light (menu_bg never reads the background), so a crossfade costs one effect pass.
self.atmos._shader = "menu_bg";

// The first light wash's drift (menu_bg's u_skin_param1.zw; the second is its mirror), from the frame count.
function washX() { return 0.24 + 0.07 * Math.sin(frame / 60 * 0.55); }
function washY() { return 0.30 + 0.08 * Math.cos(frame / 60 * 0.43); }

function atmosphere() {
    // Blurred song background crossfade: snap to 0/1 and hide inactive layers to avoid 4K overdraw.
    var hasBg = Wd.get("music.background") == true;
    var slot = Wd.get("music.background.slot");
    var t0 = hasBg && slot == 0 ? 1 : 0;
    var t1 = hasBg && slot == 1 ? 1 : 0;
    bgAlpha[0] += (t0 - bgAlpha[0]) * 0.06;
    bgAlpha[1] += (t1 - bgAlpha[1]) * 0.06;
    if (bgAlpha[0] < 0.005) bgAlpha[0] = 0; else if (bgAlpha[0] > 0.995) bgAlpha[0] = 1;
    if (bgAlpha[1] < 0.005) bgAlpha[1] = 0; else if (bgAlpha[1] > 0.995) bgAlpha[1] = 1;
    self.songBg0._visible = bgAlpha[0] > 0;
    self.songBg1._visible = bgAlpha[1] > 0;
    self.songBg0._alpha = bgAlpha[0] * 100;
    self.songBg1._alpha = bgAlpha[1] * 100;
    self.bg._visible = bgAlpha[0] < 1 && bgAlpha[1] < 1;

    // Warm crimson accent centered on the drum (640, 280); s_audio drives the pulse directly on the GPU.
    self.atmos.setShaderParam(0, 0.92, 0.30, 0.22, calm);
    self.atmos.setShaderParam(1, CX / 1280, CY / 720, washX(), washY());
}

Wd.on("account.picking", function(value) {
    picking = value == true;
    refresh();
});
Wd.on("account.count", function(value) {
    faceCount = Math.min(FACES.length, (value == undefined ? 0 : value) + 1);
    refresh();
});
Wd.on("account.name", function(index, value) {
    names[index] = value;
    var slot = FACES[index + 1];
    if (slot != undefined) {
        slot.glyph.text = value == undefined ? "" : initial("" + value);
    }
    refresh();
});
// The cursor starts on the default account, once.
Wd.on("account.default", function(value) {
    if (!defaulted && value != undefined) {
        defaulted = true;
        face = Math.min(value + 1, faceCount - 1);
        refresh();
    }
});

Wd.on("player.joined", function(isIn) {
    joined[0] = isIn == true;
    // In from who's playing? (or the entry started with them in): straight to the modes.
    if (joined[0] && (picked || frame < 30) && !setup) {
        picked = false;
        chooseMode();
    }
    refresh();
}, 1);
Wd.on("player.joined", function(isIn) {
    joined[1] = isIn == true;
    refresh();
}, 2);
// The home setup closes on who plays: straight to the modes, or back to the songs (a second player joined from there).
Wd.on("entry.setup", function(open) {
    var closed = setup && open != true;
    setup = open == true;
    if (closed && (joined[0] || joined[1])) {
        if (Wd.get("seat.next") == "songs") {
            choose("normal");
        } else {
            chooseMode();
        }
    }
    refresh();
});

// ---- who's playing? (seat.*): a seat for each drum, which chooses on its own (the engine reads the drums) ---------
var seatShown = 0;
var SEATS = [this.seat1, this.seat2];
for (var s = 0; s < 2; s++) {
    SEATS[s].tag.text = (s + 1) + "P";
    SEATS[s].left.text = "‹";
    SEATS[s].right.text = "›";
}
var GLYPHS = { guest: "", code: "#", signIn: "+" };

// The pointer on a seat: its ‹ and › (left and right of the disc) are that drum's rims, the disc its DON.
function seatTap(d) {
    return function() {
        var x = this._xmouse;
        var arrows = this.left._visible;
        Wd.request("seat.press", d, arrows && x < -60 ? "left" : arrows && x > 60 ? "right" : "don");
    };
}
for (var t = 0; t < 2; t++) {
    SEATS[t].onRelease = seatTap(t + 1);
}

function seat(d) {
    var clip = SEATS[d - 1];
    var choice = Wd.get("seat.choice", d);
    var label = Wd.get("seat.label", d);
    var ready = Wd.get("seat.ready", d) == true;
    var code = Wd.get("seat.code", d);
    var message = Wd.get("seat.message", d);
    var avatar = Wd.get("seat.avatar", d) == true;
    // Nobody at this drum yet: an empty seat (what a Don would pick is not shown as if chosen).
    var waiting = Wd.get("seat.waiting", d) == true;
    clip.empty = (clip.empty == undefined ? 0 : clip.empty) + ((waiting ? 1 : 0) - (clip.empty == undefined ? 0 : clip.empty)) * 0.25;
    clip.base._alpha = clip.glyph._alpha = clip.name._alpha = 100 - 55 * clip.empty;
    if (waiting) {
        clip.name.text = "Free";
        clip.glyph.text = "+";
        clip.avatar._visible = clip.hot._visible = clip.left._visible = clip.right._visible = false;
        clip.code.text = "";
        clip.sub.text = "Don · join as a guest   Ka · choose";
        return;
    }
    clip.name.text = label == undefined ? "" : label;
    clip.glyph.text = GLYPHS[choice] != undefined && GLYPHS[choice] != "" ? GLYPHS[choice]
        : label == undefined ? "" : initial("" + label);
    clip.avatar._visible = avatar;
    clip.hot._visible = ready;
    clip.left._visible = clip.right._visible = !ready && code == undefined;
    clip.code.text = code == undefined ? "" : code;
    var sub;
    if (message != undefined) {
        sub = message;
    } else if (code != undefined) {
        var url = Wd.get("seat.codeUrl", d), left = Wd.get("seat.codeSeconds", d);
        sub = (choice == "signIn" ? "Sign in: enter this code" : "Join: enter this code") + (url != undefined ? " at " + url : "")
            + (left != undefined ? "  ·  " + left + " s" : "");
    } else if (ready) {
        sub = "Ready";
    } else if (choice == "code") {
        sub = "Don · show a code to join from a phone";
    } else if (choice == "signIn") {
        sub = "Don · add a TaikOnline account";
    } else {
        sub = "Ka · change   Don · ready";
    }
    clip.sub.text = sub;
}

this.seatFrame = function() {
    var open = setup && Wd.get("seat.open") == true;
    seatShown += ((open ? 1 : 0) - seatShown) * 0.18;
    for (var d = 1; d <= 2; d++) {
        var clip = SEATS[d - 1];
        clip._alpha = seatShown * 100;
        clip._visible = seatShown > 0.01;
        if (open) {
            seat(d);
        }
    }
};
Wd.on("entry.timeLeft", function(left) {
    if (left == 0 && (joined[0] || joined[1])) {
        choose(choosing && !locked(mode) ? MODES[mode].mode : "normal");
    }
});

// A hit of drum d (0 left, 1 right): while choosing who plays, rims turn and DON picks; then DON joins, opens the modes
// and decides, a joined drum's rims turning them.
function hit(d, side, part) {
    if (done || setup || picked || leaving >= 0) {
        return;
    }
    if (picking) {
        if (part == "don") {
            if (Wd.request("account.pick", face - 1)) {
                sound("ui.confirm");
                picked = true;
                picking = false;
                // The chosen player takes the left drum; player.joined then opens the modes.
                Wd.request("player.join", 1);
                refresh();
            } else {
                sound("ui.error");
            }
        } else {
            face = (face + (side == "left" ? faceCount - 1 : 1)) % faceCount;
            sound("ui.move");
            refresh();
        }
        return;
    }
    if (part == "don") {
        if (!choosing) {
            if (joined[d]) {
                chooseMode();
                sound("ui.confirm");
            } else {
                sound(Wd.request("player.join", d + 1) ? "ui.confirm" : "ui.error");
            }
        } else if (joined[d]) {
            if (locked(mode)) {
                sound("ui.error");
            } else {
                choose(MODES[mode].mode);
            }
        } else {
            // The other drum joins while the modes are up (two players): its DON does not choose for them.
            sound(Wd.request("player.join", d + 1) ? "ui.confirm" : "ui.error");
        }
        return;
    }
    if (choosing && joined[d]) {
        mode = (mode + (side == "left" ? MODES.length - 1 : 1)) % MODES.length;
        sound("ui.move");
        refresh();
    }
}

Wd.on("drum.hit", function(side, part) {
    hit(0, side, part);
}, 1);
Wd.on("drum.hit", function(side, part) {
    hit(1, side, part);
}, 2);

Wd.on("entry.back", function() {
    if (done || setup || picked || leaving >= 0) {
        return;
    }
    if (choosing) {
        choosing = false;
        sound("ui.back");
        refresh();
    }
});

// ---- the pointer (mouse, touch) -------------------------------------------------------------------------------------
// The logo is the drum's DON (join, pick the face or mode in front, open the modes; in who's playing? the 1P seat's). A tap on a face or mode beside the
// front one turns the dial to it, as the rims do; a tap on the front one is DON. As the left drum, or the right one
// when only it has joined.

function pointerDon() {
    // Who's playing?: the logo readies the 1P seat (logs its player in).
    if (setup && Wd.get("seat.open") == true) {
        Wd.request("seat.press", 1, "don");
        return;
    }
    hit(joined[0] || !joined[1] ? 0 : 1, "left", "don");
}

function modeTap(i) {
    return function() {
        if (!choosing || done || leaving >= 0) {
            return;
        }
        if (i == mode) {
            pointerDon();
            return;
        }
        mode = i;
        sound("ui.move");
        refresh();
    };
}

function faceTap(i) {
    return function() {
        if (!picking || i >= faceCount) {
            return;
        }
        if (i == face) {
            pointerDon();
            return;
        }
        face = i;
        sound("ui.move");
        refresh();
    };
}

self.logo.onRelease = pointerDon;
// The wheel is a rim: in who's playing? the seat under the pointer's (else 1P's), else the dial's.
var wheel = new Object();
wheel.onMouseWheel = function(delta) {
    if (delta == 0) return;
    var side = delta > 0 ? "left" : "right";
    if (setup && Wd.get("seat.open") == true) {
        Wd.request("seat.press", SEATS[1].hitTest(_root._xmouse, _root._ymouse, false) ? 2 : 1, side);
        return;
    }
    hit(joined[0] || !joined[1] ? 0 : 1, side, "ka");
};
Mouse.addListener(wheel);
for (var i = 0; i < ITEMS.length; i++) {
    ITEMS[i].onRelease = modeTap(i);
}
for (var f = 0; f < FACES.length; f++) {
    FACES[f].onRelease = faceTap(f);
}

refresh();
stop();

// The pause button (top right): Escape (app.back), the screen's pause menu.
var pauseButton = self.pauseButton;
Wd.tint(pauseButton.disc, "surface");
Wd.tint(pauseButton.ring, "text", 0.3);
Wd.tint(pauseButton.icon, "muted");
pauseButton.onRelease = function() { Wd.request("app.back"); };
pauseButton.onRollOver = function() { Wd.tint(pauseButton.ring, "text", 0.8); Wd.tint(pauseButton.icon, "text"); };
pauseButton.onRollOut = function() { Wd.tint(pauseButton.ring, "text", 0.3); Wd.tint(pauseButton.icon, "muted"); };

// The bell left of the pause button: the notices panel (notices.open); a red dot while there are notices.
var bellButton = self.bellButton;
Wd.tint(bellButton.disc, "surface");
Wd.tint(bellButton.ring, "text", 0.3);
Wd.tint(bellButton.icon, "muted");
Wd.tint(bellButton.badge, "red");
bellButton.onRelease = function() { Wd.request("notices.open"); };
bellButton.onRollOver = function() { Wd.tint(bellButton.ring, "text", 0.8); Wd.tint(bellButton.icon, "text"); };
bellButton.onRollOut = function() { Wd.tint(bellButton.ring, "text", 0.3); Wd.tint(bellButton.icon, "muted"); };
Wd.on("notices.count", function(count) { bellButton.badge._visible = count > 0; });
bellButton.badge._visible = Wd.get("notices.count") > 0;
