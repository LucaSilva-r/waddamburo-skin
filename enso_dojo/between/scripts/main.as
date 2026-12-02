// A dan course's song-switch banner: slides in on dan.songStart right as each song's 6s lead-in begins, softly dims
// the exam panel underneath while keeping it visible, and glides out ~1.8s before the notes arrive.

var self = this;
var strip = this.strip;
var scrim = this.scrim;
var HOLD = 250, IN = 16, OUT = 22;
var BASE_Y = 532;
var left = 0;
var activeSong = 0;

function rgb(name) {
    var c = Wd.color(name);
    return [c >> 16 & 255, c >> 8 & 255, c & 255];
}
var WHITE = rgb("text"), MUTED = rgb("muted"), RED = rgb("red"), BG = rgb("background"), SURFACE = rgb("surface");

function tint(clip, c, alpha) {
    clip.transform.colorTransform = new flash.geom.ColorTransform(c[0] / 255, c[1] / 255, c[2] / 255,
        alpha == undefined ? 1 : alpha, 0, 0, 0, 0);
}

function setText(field, text) {
    if (field.text != text) field.text = text;
}

tint(scrim, BG);
tint(strip.panel, SURFACE, 0.94);
tint(strip.barFill, RED, 0.85);

var dots = 0;

function songCount() {
    var n = 0;
    while (n < 6 && Wd.get("dan.songTitle", n) != undefined) n++;
    return Math.max(1, n);
}

function show(song) {
    if (song == undefined) return;
    activeSong = song;
    var n = songCount();
    setText(strip.label, "SONG " + song + " OF " + n);
    var title = Wd.get("song.title");
    var sub = Wd.get("song.subtitle");
    if (title == undefined || title == "") title = Wd.get("dan.songTitle", song - 1);
    setText(strip.title, title == undefined ? "" : title);
    var hasSub = sub != undefined && sub != "";
    setText(strip.sub, hasSub ? sub : "");
    strip.title._y = hasSub ? 1 : 9;

    var spacing = n > 4 ? 34 : 42;
    var rightX = 392;
    var startX = rightX - spacing * (n - 1);
    for (; dots < n; dots++) {
        var d = strip.dotHolder.attachMovie("dot", "d" + dots, dots);
        tint(d.back, SURFACE);
    }
    for (; dots > n; dots--) strip.dotHolder["d" + (dots - 1)].removeMovieClip();
    for (var i = 0; i < n; i++) {
        var c = strip.dotHolder["d" + i];
        var now = i + 1 == song, done = i + 1 < song;
        c._x = startX + spacing * i;
        c._y = 0;
        c._xscale = c._yscale = now ? 100 : 80;
        c.disc._visible = now || done;
        tint(c.disc, now ? RED : WHITE, now ? 1 : 0.68);
        tint(c.ring, now ? RED : WHITE, now || done ? 1 : 0.35);
        setText(c.num, "" + (i + 1));
        tint(c.num, now ? WHITE : done ? BG : MUTED);
    }
}

Wd.on("dan.songStart", function(song) {
    if (song == undefined) return;
    left = HOLD;
    show(song);
});
Wd.on("song.title", function() {
    if (left > 0) show(activeSong);
});
Wd.on("song.subtitle", function() {
    if (left > 0) show(activeSong);
});

this.onEnterFrame = function() {
    if (left <= 0) {
        strip._visible = false;
        scrim._visible = false;
        return;
    }
    left--;
    var t = HOLD - left;
    var inP = Math.min(1, t / IN);
    var outP = Math.min(1, left / OUT);
    var easeIn = 1 - (1 - inP) * (1 - inP) * (1 - inP);
    var easeOut = outP * outP;
    var k = Math.min(easeIn, easeOut);

    strip._visible = true;
    scrim._visible = true;
    strip._alpha = k * 100;
    scrim._alpha = k * 42;
    strip._y = BASE_Y + (1 - easeIn) * 18 - (1 - easeOut) * 10;
    strip.barFill._xscale = Math.max(0, left / HOLD) * 100;
};

strip._visible = false;
scrim._visible = false;
stop();
