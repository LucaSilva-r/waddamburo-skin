// A name board: its own drum's player (the engine tells each board its drum's player.name and player.joined; in a
// song the lane does) and their avatar (the engine fills avatar; a guest shows their initial). Hidden while the drum
// has no player. On the entry the board slides in from the left as its player joins; elsewhere it is just there.

var SLIDE = -320;              // where a sliding board starts, left of its place
var self = this;
var name;
var joined;
var wasShown = false;
var x = 0;
// On the entry a lone right drum's board takes the left one's place (the boards sit side by side from the left).
var LEFT_PLACE = -284;         // the left board's place, from the right one's (scenes.json entry: x 32 and 316)
var target = 0;

// The first letter or digit of the name ("[LAWN] Red" gives L).
function initial(text) {
    for (var i = 0; i < text.length; i++) {
        var c = text.charAt(i);
        if (" []()【】「」<>{}._-~*#@!?".indexOf(c) < 0) {
            return c.toUpperCase();
        }
    }
    return "";
}

function refresh() {
    var shown = name != undefined && joined != false;
    target = Wd.get("player.side") == 1 && Wd.get("screen.name") == "entry" && Wd.get("player.joined", 1) != true ? LEFT_PLACE : 0;
    if (shown && !wasShown && Wd.get("screen.name") == "entry") {
        x = target + SLIDE;
    }
    wasShown = shown;
    self.plate._visible = shown;
    self.plate.initial.text = shown ? initial("" + name) : "";
    mods();
}

// The play options at the board's right end, right to left: the speed ("1.5x"), vanish, inverse, random (gold a
// little, red a lot), shin-uchi (Lucide icons), thin lines between them. The name takes the widest field that fits
// (the narrow ones shrink the name rather than cut it).
function rgb(n) {
    var c = Wd.color(n);
    return [c >> 16 & 255, c >> 8 & 255, c & 255];
}
var GOLD = rgb("gold"), RED = rgb("red");
var NAME_FIELDS = [[214, "label"], [160, "label160"], [120, "label120"], [90, "label90"]];

function tint(clip, c) {
    clip.transform.colorTransform = new flash.geom.ColorTransform(c[0] / 255, c[1] / 255, c[2] / 255, 1, 0, 0, 0, 0);
}

var parts = 0;
function part(id, x, colour) {
    var clip = self.plate.mods.attachMovie(id, "m" + parts, parts);
    parts++;
    clip._x = x;
    tint(clip, colour);
    return clip;
}

function mods() {
    var list = [];
    var speed = Wd.get("player.speed");
    if (speed != undefined && speed != 1) list.push({id: "speed", w: 26, colour: GOLD,
        text: (speed == Math.floor(speed) ? speed + ".0" : "" + speed) + "x"});
    if (Wd.get("player.doron") == true) list.push({id: "vanish", w: 14, colour: GOLD});
    if (Wd.get("player.abekobe") == true) list.push({id: "inverse", w: 14, colour: GOLD});
    var random = Wd.get("player.random");
    if (random > 0) list.push({id: "random", w: 14, colour: random == 2 ? RED : GOLD});
    if (Wd.get("player.shinuchi") == true) list.push({id: "shinuchi", w: 14, colour: GOLD});
    for (; parts > 0; parts--) self.plate.mods["m" + (parts - 1)].removeMovieClip();
    var shown = name != undefined && joined != false;
    var x = 258;
    for (var i = list.length - 1; i >= 0 && shown; i--) {
        var m = list[i];
        var clip = part(m.id, m.id == "speed" ? x : x - m.w / 2, m.colour);
        if (m.text != undefined) clip.art.text = m.text;
        x -= m.w;
        if (i > 0) {
            part("line", x - 5, [255, 255, 255])._alpha = 30;
            x -= 10;
        }
    }
    // The name field's right edge (44 + width) stays left of the first option.
    var room = x - 44 - 8;
    var field = 0;
    while (parts > 0 && field < NAME_FIELDS.length - 1 && NAME_FIELDS[field][0] > room) field++;
    for (var f = 0; f < NAME_FIELDS.length; f++)
        self.plate[NAME_FIELDS[f][1]].text = shown && f == field ? name : "";
}

Wd.on("player.name", function(value) {
    name = value;
    refresh();
});
Wd.on("player.joined", function(value) {
    joined = value;
    refresh();
});
Wd.on("player.joined", refresh, 1);
Wd.on("player.side", refresh);
Wd.on("player.speed", mods);
Wd.on("player.doron", mods);
Wd.on("player.abekobe", mods);
Wd.on("player.random", mods);
Wd.on("player.shinuchi", mods);

refresh();
stop();
