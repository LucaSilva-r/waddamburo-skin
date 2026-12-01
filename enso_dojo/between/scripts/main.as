// A dan course's card as each song starts: its songs as crests (一 二 三), the coming one big and red with a
// ripple, the ones played small and white, those to come hollow; the song's number, title and subtitle under them.
// It comes in on dan.song, holds three seconds and goes.

var self = this;
var card = this.card;
var HOLD = 180, IN = 14, OUT = 24;
var GLYPHS = ["一", "二", "三", "四", "五", "六"];
var left = 0;               // frames the card still shows

function rgb(name) {
    var c = Wd.color(name);
    return [c >> 16 & 255, c >> 8 & 255, c & 255];
}
var WHITE = rgb("text"), MUTED = rgb("muted"), RED = rgb("red"), BG = rgb("background"), INK = rgb("background");

function tint(clip, c, alpha) {
    clip.transform.colorTransform = new flash.geom.ColorTransform(c[0] / 255, c[1] / 255, c[2] / 255,
        alpha == undefined ? 1 : alpha, 0, 0, 0, 0);
}

function setText(field, text) {
    if (field.text != text) field.text = text;
}

tint(card.cover, BG);
tint(card.glow, RED, 0.16);
tint(card.line, WHITE, 0.14);
tint(card.ripple0, RED);
tint(card.ripple1, RED);

function songs() {
    var n = 0;
    while (n < 6 && Wd.get("dan.songTitle", n) != undefined) n++;
    return Math.max(1, Math.min(3, n));
}

function show() {
    var song = Wd.get("dan.song");
    if (song == undefined) return;
    var n = songs();
    var xs = n == 1 ? [640] : n == 2 ? [555, 725] : [470, 640, 810];
    card.line._x = xs[0];
    card.line._xscale = (xs[n - 1] - xs[0]) / 340 * 100;
    card.line._visible = n > 1;
    for (var i = 0; i < 3; i++) {
        var c = card["c" + i];
        c._visible = i < n;
        if (i >= n) continue;
        var now = i + 1 == song, done = i + 1 < song;
        c._x = xs[i];
        c.baseScale = now ? 100 : 37;
        c.disc._visible = now || done;
        tint(c.disc, now ? RED : WHITE);
        tint(c.ring, now ? RED : WHITE, now || done ? 1 : 0.4);
        setText(c.glyph, GLYPHS[i]);
        tint(c.glyph, now ? WHITE : done ? INK : MUTED);
        if (now) {
            card.ripple0._x = card.ripple1._x = xs[i];
        }
    }
    setText(card.label, song + "曲目 · SONG " + song + " OF " + n);
    var title = Wd.get("song.title");
    var sub = Wd.get("song.subtitle");
    setText(card.title, title == undefined ? "" : title);
    setText(card.sub, sub == undefined ? "" : sub);
}

Wd.on("dan.song", function(song) {
    if (song == undefined) return;
    left = HOLD;
    show();
});
// The title can come after the song's number: the card follows it while it shows.
Wd.on("song.title", function() {
    if (left > 0) show();
});
Wd.on("song.subtitle", function() {
    if (left > 0) show();
});

this.onEnterFrame = function() {
    if (left <= 0) {
        card._visible = false;
        return;
    }
    left--;
    var t = HOLD - left;
    var k = Math.min(1, t / IN) * Math.min(1, left / OUT);
    card._visible = true;
    card._alpha = k * 100;
    for (var i = 0; i < 3; i++) {
        var c = card["c" + i];
        var grow = c.baseScale * (0.85 + 0.15 * Math.min(1, t / IN));
        c._xscale = c._yscale = grow;
    }
    // Two ripples a beat apart run out from the coming song's crest.
    for (var r = 0; r < 2; r++) {
        var p = ((t + r * 47) % 94) / 94;
        var ring = card["ripple" + r];
        ring._xscale = ring._yscale = 100 + 90 * p;
        ring._alpha = (1 - p) * 60;
    }
};

card._visible = false;
stop();
