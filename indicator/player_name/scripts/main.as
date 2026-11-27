// A name board: its own drum's player (the engine tells each board its drum's player.name and player.joined; in a
// song the lane does). Hidden while the drum has no player.

var self = this;
var name;
var joined;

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
    self.board._visible = shown;
    self.label.text = shown ? name : "";
    self.initial.text = shown ? initial(String(name)) : "";
}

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
