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
    self.plate.label.text = shown ? name : "";
    self.plate.initial.text = shown ? initial("" + name) : "";
}

this.onEnterFrame = function() {
    x += (target - x) * 0.18;
    self.plate._x = Math.abs(x - target) < 0.5 ? target : x;
    self.plate._alpha = 100 * (1 - Math.min(1, Math.abs(x - target) / -SLIDE));
};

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

refresh();
stop();
