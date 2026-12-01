// The link to the score server (network.state): green online, yellow while checking or when the server refuses this
// machine, red when it cannot be reached; nothing when no server is set. On the entry (the main menu), song select
// dan select and the results sit top right, beside the clock; during play nowhere (the gameplay screen keeps its corners); elsewhere top left.

var WORDS = { online: "TaikOnline", checking: "Connecting…", noToken: "Not registered", unauthorized: "Not authorised",
    noInternet: "No internet", unreachable: "Offline", timeout: "Offline", serverError: "Server error" };

var self = this;
var state;
var screen = Wd.get("screen.name");
var menu = topRight(screen);

function topRight(screen) {
    return screen == "entry" || screen == "select" || screen == "danSelect" || screen == "result";
}
var frames = 0;

function show(status, shown) {
    var known = shown && state != undefined && state != "none";
    status.ok._visible = known && state == "online";
    status.warn._visible = known && (state == "checking" || state == "noToken" || state == "unauthorized");
    status.off._visible = known && !status.ok._visible && !status.warn._visible;
    status.label.text = known ? WORDS[state] : "";
}

function refresh() {
    show(self.atLeft, !menu && screen != "play");
    show(self.atRight, menu);
    tick();
}

function two(n) {
    return n < 10 ? "0" + n : "" + n;
}

function tick() {
    var now = new Date();
    self.clock.text = menu ? now.getHours() + ":" + two(now.getMinutes()) : "";
}

Wd.on("network.state", function(value) {
    state = value;
    refresh();
});
Wd.on("screen.name", function(value) {
    screen = value;
    menu = topRight(screen);
    refresh();
});

this.onEnterFrame = function() {
    if (++frames % 60 == 0) {
        tick();
    }
};

refresh();
stop();
