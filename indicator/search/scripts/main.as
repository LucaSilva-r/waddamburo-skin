// The song search: what the engine says shows (scope search), drawn as the pause menu is. The cursor (search.selected)
// is 0 on the field, 1 on on the last searches, then Clear history. Each new search.revision is drawn, then answered
// with search.drawn. The pointer: the field opens the results, a choice is pressed (search.press), Close or a press
// beside everything closes.

var self = this;
var drawn = -1;
var made = 0;

Wd.tint(self.veil, "background", 0.62);

function attach(id, y) {
    var clip = self.page.attachMovie(id, "c" + made, made);
    made++;
    clip._y = y;
    return clip;
}

function clearAll() {
    for (var i = 0; i < made; i++)
        if (self.page["c" + i] != undefined) self.page["c" + i].removeMovieClip();
    made = 0;
}

// A clip the pointer presses (its whole box: hitArea), its words lit under it.
function pressable(clip, row, rest) {
    clip.hit._visible = false;
    clip.hitArea = clip.hit;
    clip.onRelease = function() { Wd.request("search.press", row); };
    clip.onRollOver = function() { Wd.tint(clip.label, "text"); };
    clip.onRollOut = function() { Wd.tint(clip.label, rest); };
}

// A choice as the pause menu's: the cursor's bigger with a red mark under it.
function choice(y, text, row, selected) {
    var clip = attach("choice", y);
    var on = row == selected;
    clip.label.text = text;
    clip._xscale = clip._yscale = on ? 120 : 92;
    var rest = on ? "text" : "muted";
    Wd.tint(clip.label, rest);
    clip.mark._visible = on;
    Wd.tint(clip.mark, "red");
    pressable(clip, row, rest);
}

function draw() {
    clearAll();
    var selected = Wd.get("search.selected");
    var history = Wd.get("search.historyCount");
    var clear = Wd.get("search.clearLabel");
    var lines = Wd.get("search.legendCount");
    // The column's height, centred in the stage's height left by the interface size (the page grows from the top):
    // heading, field, count, the last searches, clear, the keys. Too tall, the keys and filters go first, then the
    // oldest searches (a phone's keyboard covers the lower half anyway).
    var grown = Wd.get("ui.scale");
    var room = 720 / (grown > 1 ? grown : 1) - 40;
    var fixed = 30 + 70 + 40 + 40 + (clear != undefined ? 64 : 0);
    if (fixed + history * 52 + 30 + lines * 24 > room) lines = 0;
    while (history > 1 && fixed + history * 52 > room) history--;
    var height = fixed + history * 52 + (lines > 0 ? 30 + lines * 24 : 0);
    var y = Math.max(20, (room + 40) / 2 - height / 2);
    // A phone's keyboard up (it covers all but the top third): the heading, the field and the count at the very top,
    // nothing else (the last searches would be under it).
    var keyboard = Wd.get("search.keyboard") == "up";
    if (keyboard) {
        // Centred above the keyboard when the phone says where it starts (stage units; the page grows from the
        // top, so in its units that is keyboardTop / ui.scale); the block is ~100 tall (heading to count).
        var keyboardTop = Wd.get("search.keyboardTop");
        y = keyboardTop == undefined ? 10 : Math.max(4, (keyboardTop / (grown > 1 ? grown : 1) - 100) / 2);
    }
    var head = attach("head", y);
    head.label.text = ("" + Wd.get("search.title")).toUpperCase();
    Wd.tint(head.label, "text", 0.7);
    y += keyboard ? 40 : 30 + 40;
    var field = attach("fieldLine", y);
    field.label.text = Wd.get("search.field");
    Wd.tint(field.label, "text");
    Wd.tint(field.bar, "red", selected == 0 ? 1 : 0.5);
    pressable(field, 0, "text");
    // A phone: the screen keyboard's button at the field's right end (hides it, or brings it back).
    var screenKeyboard = Wd.get("search.keyboard");
    if (screenKeyboard != undefined) {
        var kb = attach("keyboardButton", y);
        kb._x = 336;
        kb.hit._visible = false;
        kb.hitArea = kb.hit;
        Wd.tint(kb.icon, "text", screenKeyboard == "up" ? 0.9 : 0.5);
        kb.onRelease = function() { Wd.request("search.keyboardToggle"); };
    }
    y += keyboard ? 44 : 52;
    var count = attach("countLine", y);
    count.label.text = Wd.get("search.count");
    Wd.tint(count.label, "blue");
    if (keyboard) {
        self.close.text = Wd.get("search.closeLabel");
        return;
    }
    y += 48;
    var recent = attach("head", y);
    recent.label.text = ("" + Wd.get("search.recentLabel")).toUpperCase();
    Wd.tint(recent.label, "text", 0.5);
    y += 44;
    for (var i = 0; i < history; i++) {
        choice(y, "" + Wd.get("search.history", i), i + 1, selected);
        y += 52;
    }
    if (clear != undefined) {
        y += 12;
        choice(y, ("" + clear).toUpperCase(), Wd.get("search.historyCount") + 1, selected); // after every search, shown or not
        y += 52;
    }
    y += 30;
    for (var l = 0; l < lines; l++) {
        var line = attach("legendLine", y + l * 24);
        line.label.text = Wd.get("search.legend", l);
        Wd.tint(line.label, l == 0 ? "text" : "blue", l == 0 ? 0.7 : 0.8);
    }
    self.close.text = Wd.get("search.closeLabel");
}

// Close, and a press beside everything (the veil takes the whole stage; the page's parts hold their own).
self.close.onRelease = function() { Wd.request("search.close"); };
self.veil.onRelease = function() { Wd.request("search.close"); };

this.onEnterFrame = function() {
    var revision = Wd.get("search.revision");
    if (revision != drawn) {
        draw();
        drawn = revision;
        Wd.request("search.drawn", revision);
    }
};

stop();
