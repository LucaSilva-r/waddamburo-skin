// A name board: its own drum's player (the engine tells each board its drum's player.name and player.joined; in a
// song the lane does) and their avatar (the engine fills avatar; a guest shows their initial). Hidden while the drum
// has no player. On the entry the board slides in from the left as its player joins; elsewhere it is just there.

var SLIDE = -320;              // where a sliding board starts, left of its place
var self = this;
var name;
var joined;
var wasShown = false;
var x = 0;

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
    if (shown && !wasShown && Wd.get("screen.name") == "entry") {
        x = SLIDE;
    }
    wasShown = shown;
    self.plate._visible = shown;
    self.plate.label.text = shown ? name : "";
    self.plate.initial.text = shown ? initial("" + name) : "";
}

this.onEnterFrame = function() {
    x += (0 - x) * 0.18;
    self.plate._x = Math.abs(x) < 0.5 ? 0 : x;
    self.plate._alpha = 100 * (1 - Math.min(1, Math.abs(x) / -SLIDE));
};

Wd.on("player.name", function(value) {
    name = value;
    refresh();
});
Wd.on("player.joined", function(value) {
    joined = value;
    refresh();
});

refresh();
stop();
