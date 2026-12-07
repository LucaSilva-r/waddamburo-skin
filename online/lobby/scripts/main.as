// Drumhead online lobby. The engine says which page the lobby is on (lobby.page) and how the room stands (room.*,
// partner.*, match.turn, preview.*, pick.*); this lists that page's choices as pill rows (rims move, DON picks, each
// row asks the engine with Wd.request) and shows the two players as drumheads facing each other. The prompt's typing
// is the engine's (the modal shows lobby.field); so is the back button.
var self = this;
var menu = self.menu;
var stage = self.stage;
var MAX = 8;
var ROW = 62;
var COURSES = ["easy", "normal", "hard", "oni", "ura"];
var NAMES = { easy: "Easy", normal: "Normal", hard: "Hard", oni: "Oni", ura: "Ura" };

var rows = [];      // this frame's rows: { label, right, course, act }
var cards = [];
var cursor = 0;
var dragY = undefined, dragged = false; // a finger dragging the list: a row's height moves the cursor a row
var first = 0;      // the row at the top of the list: a long list (an osu! set's charts, many rooms) scrolls
var fitRows = 0;    // how many rows fit under this page's words
var shownPage = "";
var frame = 0;
var themSize = 0;   // 0 to 1: the other player's drum, there or not

for (var i = 0; i < MAX; i++) {
    var c = menu.list.attachMovie("row", "r" + i, i);
    c._y = i * ROW;
    c.index = i;
    c.onPress = function() { dragY = _root._ymouse; dragged = false; };
    c.onRelease = function() {
        var at = first + this.index;
        if (dragged || at >= rows.length) return;
        cursor = at;
        // An option: a click changes it (its left half steps back, its right half on), no editing mode for the mouse.
        if (rows[at].step != undefined) {
            editing = -1;
            rows[at].step(this._xmouse < this._width / 2 ? -1 : 1);
            Wd.request("sound.play", "ui.move");
            return;
        }
        pick();
    };
    cards.push(c);
}
// The background rings rest faint, as on the entry.
self.ringOuter._alpha = 4;
self.ringInner._alpha = 9;
Wd.tint(stage.me.rim, "player.1");
Wd.tint(stage.them.rim, "player.2");
self.hintKa.text = "Ka · move";
self.hintDon.text = "Don · select";

function row(label, act) { return { label: label, act: act }; }
function ask(name, a, b) {
    var taken = b != undefined ? Wd.request(name, a, b) : a != undefined ? Wd.request(name, a) : Wd.request(name);
    Wd.request("sound.play", taken ? "ui.confirm" : "ui.error");
}
function choiceName(c) { return c == "host" ? "Host" : c == "guest" ? "Guest" : "Take turns"; }
function nextChoice(c) { return c == "host" ? "guest" : c == "guest" ? "turns" : "host"; }
function joinRoom(k) { return function() { ask("room.join", k); }; }
function playChart(k) { return function() { ask("pick.play", k); }; }

// The play options, as rows: DON on one starts changing it (rims step it), DON again is done. The engine keeps them
// for the song (options.step; player.speed and the others follow).
var RANDOM = ["Off", "A little", "A lot"];
var editing = -1;   // the row being changed, -1 none
function onOff(v) { return v == true ? "On" : "Off"; }
function option(label, key, value) {
    var o = row(label, null);
    o.value = value;
    o.step = function(dir) { Wd.request("options.step", key, dir, 1); };
    return o;
}
function optionRows(r) {
    var speed = Wd.get("player.speed");
    r.push(option("Speed", "speed", "×" + (speed == undefined ? "1.0" : (Math.round(speed * 10) / 10 + (speed == Math.floor(speed) ? ".0" : "")))));
    r.push(option("Hidden", "doron", onOff(Wd.get("player.doron"))));
    r.push(option("Mirror", "abekobe", onOff(Wd.get("player.abekobe"))));
    var random = Wd.get("player.random");
    r.push(option("Random", "random", RANDOM[random == undefined ? 0 : random]));
    r.push(option("Shinuchi", "shinuchi", onOff(Wd.get("player.shinuchi"))));
}


// The first letter or digit of a name ("[LAWN] Red" gives L).
function initial(text) {
    if (text == undefined) return "";
    for (var c = 0; c < text.length; c++) {
        var ch = text.charAt(c);
        if (" []()【】「」<>{}._-~*#@!?".indexOf(ch) < 0) return ch.toUpperCase();
    }
    return "";
}

// This player's name as the other one sees it.
function myName() {
    return Wd.get("lobby.name");
}

// The other player's name in capitals, for the caps lines.
function partnerCaps() {
    var name = Wd.get("partner.name");
    return name == undefined ? "" : name.toUpperCase();
}

// The rows of the page the lobby is on, its heading and words.
function build(p) {
    var r = [];
    var heading = "";
    var body = "";
    var crumb = "ONLINE";
    if (p == "warning") {
        heading = "How online play connects";
        body = "Direct: your game connects straight to the other player's. Fastest, but they can see your IP address."
            + "\n\nRelay only: everything goes through the server, so neither of you sees the other's address. Hits arrive a little later.";
        r.push(row("Connect directly", function() { ask("lobby.connect", "direct"); }));
        r.push(row("Relay only (private)", function() { ask("lobby.connect", "relay"); }));
        r.push(row("Not now", function() { ask("lobby.answer", false); }));
    } else if (p == "share") {
        heading = "Share your song?";
        body = "The other player doesn't have this song. Send them a copy for this session? It is gone when they close the game.";
        r.push(row("Share it", function() { ask("lobby.answer", true); }));
        r.push(row("Don't share", function() { ask("lobby.answer", false); }));
    } else if (p == "home") {
        heading = "Play online";
        r.push(row("Quick play", function() { ask("lobby.quickPlay"); }));
        r.push(row("Host a room", function() { ask("room.host"); }));
        r.push(row("Public rooms", function() { ask("rooms.show", true); }));
        r.push(row("Join with a code", function() { ask("room.joinCode"); }));
        var relay = Wd.get("lobby.connection") == "relay";
        var connection = row("Connection", function() { ask("lobby.connect", Wd.get("lobby.connection") == "relay" ? "direct" : "relay"); });
        connection.right = relay ? "RELAY ONLY" : "DIRECT";
        r.push(connection);
        r.push(row("Back", function() { ask("lobby.back"); }));
    } else if (p == "rooms") {
        heading = "Public rooms";
        crumb = "ONLINE  ·  ROOMS";
        var n = Wd.get("rooms.count");
        for (var k = 0; k < n; k++) {
            var room = row(Wd.get("rooms.name", k), joinRoom(k));
            if (Wd.get("rooms.locked", k) == true) room.right = "LOCKED";
            r.push(room);
        }
        r.push(row("Back", function() { ask("rooms.show", false); }));
    } else if (p == "prompt") {
        heading = "Play online";
    } else if (p == "searching") {
        heading = "Looking for a player";
        r.push(row("Stop searching", function() { ask("room.leave"); }));
    } else if (p == "room" && Wd.get("pick.title") != undefined) {
        // Their song is here: this player's course for it.
        heading = Wd.get("pick.title");
        crumb = "ONLINE  ·  " + partnerCaps() + "'S PICK";
        // No words under the title: the charts get the room (the status line says who picked it).
        var charts = Wd.get("pick.count");
        var theirs = Wd.get("pick.course");
        for (var ch = 0; ch < charts; ch++) {
            var chart = row(Wd.get("pick.chartName", ch), playChart(ch));
            chart.course = Wd.get("pick.chartCourse", ch);
            var stars = Wd.get("pick.chartStars", ch);
            chart.right = (stars != undefined ? "★ " + stars : "");
            // The other player's course for it.
            if (chart.course == theirs) chart.right = partnerCaps() + "  " + chart.right;
            if (chart.label == undefined) chart.label = NAMES[chart.course];
            r.push(chart);
        }
        optionRows(r);
        r.push(row("Leave room", function() { ask("room.leave"); }));
    } else if (p == "room" && Wd.get("match.waiting") == true) {
        // This player's pick, waiting for the other's course.
        heading = Wd.get("match.song");
        crumb = "ONLINE  ·  YOUR PICK  ·  " + (NAMES[Wd.get("match.course")] != undefined ? NAMES[Wd.get("match.course")] : "").toUpperCase();
        r.push(row("Cancel pick", function() { ask("pick.cancel"); }));
        r.push(row("Leave room", function() { ask("room.leave"); }));
    } else if (p == "room") {
        heading = Wd.get("room.name") != undefined ? Wd.get("room.name") : "In the room";
        crumb = Wd.get("room.isQuick") == true ? "ONLINE  ·  QUICK PLAY" : "ONLINE  ·  ROOM";
        if (Wd.get("match.turn") == "mine") r.push(row("Choose a song", function() { ask("lobby.chooseSong"); }));
        if (Wd.get("room.isHost") == true && Wd.get("room.isQuick") != true) {
            var songPicks = row("Song picks", function() { ask("room.set", "choice", nextChoice(Wd.get("room.choice"))); });
            songPicks.right = choiceName(Wd.get("room.choice")).toUpperCase();
            r.push(songPicks);
            var open = row("Room", function() { ask("room.set", "public", Wd.get("room.public") != true); });
            open.right = Wd.get("room.public") == true ? "PUBLIC" : "PRIVATE";
            r.push(open);
            var password = row("Password", function() { ask("room.set", "password"); });
            password.right = Wd.get("room.locked") == true ? "ON" : "OFF";
            r.push(password);
        }
        r.push(row("Leave room", function() { ask("room.leave"); }));
    }
    menu.crumb.text = crumb;
    menu.heading.text = heading;
    menu.body.text = body;
    menu.body._visible = body != "";
    menu.list._y = body != "" ? 296 : 122;
    fitRows = body != "" ? 4 : 7;
    return r;
}

// Where the cursor starts on a page: the other player's course in the course list, else the top.
function startCursor() {
    var theirs = Wd.get("pick.course");
    if (Wd.get("pick.title") == undefined || theirs == undefined) return 0;
    for (var k = 0; k < Wd.get("pick.count"); k++) {
        if (Wd.get("pick.chartCourse", k) == theirs) return k;
    }
    return 0;
}

function pick() {
    if (cursor >= rows.length) return;
    var r = rows[cursor];
    if (r.step != undefined) {
        editing = editing == cursor ? -1 : cursor;
        Wd.request("sound.play", "ui.confirm");
        return;
    }
    r.act();
}

// The stage: both drums, the link, whose pick it is, the other player's cursor.
function showStage(p) {
    var inRoom = p == "room" || p == "searching";
    var partner = Wd.get("partner.joined") == true;
    // Alone (no room yet) this player's drum sits in the middle; in a room it steps left for the other one.
    var meX = inRoom ? 790 : 940;
    stage.me._x += (meX - stage.me._x) * 0.15;
    stage.meName._x = stage.meTitle._x = stage.me._x;
    var me = myName();
    stage.me.glyph.text = initial(me);
    // An account picture fills the drumhead instead of the initial.
    stage.me.glyph._visible = Wd.get("lobby.avatar") != true;
    stage.them.glyph._visible = Wd.get("partner.avatar") != true;
    stage.meName.text = me == undefined ? "" : me;
    stage.them.glyph.text = partner ? initial(Wd.get("partner.name")) : "?";
    themSize += ((partner ? 1 : 0.82) - themSize) * 0.15;
    stage.them._xscale = stage.them._yscale = themSize * 100;
    stage.them._alpha = partner ? 100 : 40;
    stage.them._visible = stage.themName._visible = stage.themTitle._visible = inRoom;
    stage.wire._visible = inRoom;
    var link = Wd.get("partner.link");
    var ping = Wd.get("partner.ping");
    var dan = Wd.get("partner.dan");
    stage.link.text = !partner || link == undefined ? "" : (link == "relayed" ? "RELAYED" : "DIRECT")
        + (ping == undefined ? "" : "  ·  " + ping + " MS") + (dan == undefined ? "" : "  ·  DAN " + dan);
    Wd.tint(stage.wire, partner ? "player.2" : "line", partner ? 0.6 : 1);

    // Whose pick it is: that drum's rim breathes.
    var turn = Wd.get("match.turn");
    var choosing = Wd.get("pick.title") != undefined;
    stage.turn.text = !inRoom || !partner ? "" : choosing ? "PICK YOUR COURSE"
        : Wd.get("match.waiting") == true ? partnerCaps() + " IS PICKING A COURSE"
        : turn == "mine" ? "YOUR PICK" : turn == "theirs" ? partnerCaps() + " IS PICKING" : "";
    var beat = 70 + 30 * Math.sin(frame / 12);
    stage.me.rim._alpha = turn == "mine" || choosing ? beat : 100;
    stage.them.rim._alpha = turn == "theirs" && !choosing ? beat : 100;

    var title = Wd.get("preview.title");
    stage.preview._visible = inRoom && turn == "theirs" && !choosing && title != undefined;
    if (stage.preview._visible) showLevels(Wd.get("preview.levels"));
}

// "3,5,6,7," as one coloured dot and number per course the song has.
function showLevels(levels) {
    var parts = levels == undefined ? [] : levels.split(",");
    for (var i = 0; i < COURSES.length; i++) {
        var lv = stage.preview["lv" + i];
        var has = i < parts.length && parts[i] != "";
        lv._visible = has;
        if (!has) continue;
        lv.n.text = parts[i];
        Wd.tint(lv.dot, "course." + COURSES[i]);
    }
}

function hit(side, part) {
    var typing = Wd.get("lobby.field");
    if (rows.length == 0 || typing != undefined && typing != "") return;
    if (part == "don") {
        pick();
        return;
    }
    if (editing >= 0 && editing < rows.length) {
        rows[editing].step(side == "left" ? -1 : 1);
        Wd.request("sound.play", "ui.move");
        return;
    }
    cursor = (cursor + (side == "left" ? -1 : 1) + rows.length) % rows.length;
    Wd.request("sound.play", "ui.move");
}
// Either drum moves the cursor (one player online, on whichever side). Per drum, as the entry and Song Select listen:
// a screen that publishes its own values is not "player 1's" movie to the provider.
Wd.on("drum.hit", hit, 1);
Wd.on("drum.hit", hit, 2);

// The mouse wheel moves the cursor too (the list scrolls with it).
var wheel = {};
wheel.onMouseWheel = function(delta) {
    if (rows.length == 0 || delta == 0) return;
    if (editing >= 0 && editing < rows.length) {
        rows[editing].step(delta > 0 ? 1 : -1);
        return;
    }
    cursor = Math.max(0, Math.min(rows.length - 1, cursor + (delta > 0 ? -1 : 1)));
};
wheel.onMouseMove = function() {
    if (dragY == undefined) return;
    var dy = _root._ymouse - dragY;
    if (Math.abs(dy) < ROW) return;
    dragged = true;
    dragY += dy > 0 ? ROW : -ROW;
    var to = Math.max(0, Math.min(rows.length - 1, cursor + (dy > 0 ? -1 : 1)));
    if (to == cursor) return;
    cursor = to;
    editing = -1;
    Wd.request("sound.play", "ui.move");
};
wheel.onMouseUp = function() { dragY = undefined; };
Mouse.addListener(wheel);

// The rows shown: a window of fitRows around the cursor. A faded first or last row says more are above or below.
function scrollTo() {
    var fit = Math.min(fitRows, MAX);
    first = Math.max(0, Math.min(cursor - Math.floor(fit / 2), rows.length - fit));
    return fit;
}

self.onEnterFrame = function() {
    frame++;
    var p = Wd.get("lobby.page");
    rows = build(p);
    var key = p + "|" + Wd.get("pick.title");
    if (key != shownPage) {
        shownPage = key;
        editing = -1;
        cursor = startCursor();
    }
    if (cursor >= rows.length) cursor = rows.length - 1;
    if (cursor < 0) cursor = 0;
    var fit = scrollTo();
    for (var i = 0; i < MAX; i++) {
        var c = cards[i];
        var at = first + i;
        c._visible = i < fit && at < rows.length;
        if (!c._visible) continue;
        var r = rows[at];
        var on = at == cursor;
        c._alpha = i == 0 && first > 0 || i == fit - 1 && at < rows.length - 1 ? 45 : 100;
        c.focus._visible = on;
        Wd.tint(c.bg, on ? "surfaceHigh" : "surface");
        c.dot._visible = r.course != undefined;
        if (c.dot._visible) Wd.tint(c.dot, "course." + r.course);
        c.label._x = c.dot._visible ? 48 : 28;
        c.label.text = r.label;
        c.right.text = r.value != undefined ? (at == editing ? "‹  " + r.value + "  ›" : r.value) : r.right == undefined ? "" : r.right;
        if (at == editing) Wd.tint(c.bg, "line");
    }
    self.ka0._visible = self.don0._visible = self.hintKa._visible = self.hintDon._visible = rows.length > 0;
    self.hintKa.text = editing >= 0 ? "Ka · change" : "Ka · move";
    self.hintDon.text = editing >= 0 ? "Don · done" : "Don · select";
    showStage(p);
};

self.prompt.ok.label.text = "OK";
self.prompt.cancel.label.text = "Cancel";
Wd.tint(self.prompt.ok.bg, "red");
Wd.tint(self.prompt.cancel.bg, "surface");
self.prompt.ok.onRelease = function() { ask("lobby.submit"); };
self.prompt.cancel.onRelease = function() { ask("lobby.cancel"); };

stop();
