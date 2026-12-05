// The settings: the page the engine has up (scope menu), drawn. Sidebar layout: the sections (group.*) listed at the
// left, the cursor's section's rows at the right under its title; pages layout: the page's rows alone. The rows scroll
// to keep the cursor in view; only the rows on screen are made. A centred page (the pause menu, a question) is
// centred text: its title, message, a red rule and the choices, the cursor's large with a red mark. Each new
// page.revision is drawn, then answered with page.drawn.

var self = this;
var TOP = 126, BOTTOM = 600, ROW = 50, HEAD = 56, WIDTH = 760;
var drawn = -1;
var made = 0;

Wd.tint(self.veil, "background", 0.6);
Wd.tint(self.divider, "text", 0.1);

function attach(holder, id, x, y) {
    var clip = holder.attachMovie(id, "c" + made, made);
    made++;
    clip._x = x;
    clip._y = y;
    return clip;
}

function clearAll() {
    // Each clip is in one of the holders.
    var holders = [self.page, self.groups, self.ask];
    for (var i = 0; i < made; i++)
        for (var h = 0; h < holders.length; h++)
            if (holders[h]["c" + i] != undefined) holders[h]["c" + i].removeMovieClip();
    made = 0;
}

// The pointer: a click or tap presses a row, a section's name goes to its first row; under the pointer a row's words
// light up. The rows scroll with the cursor, so hovering does not move it. An option is only selected by a click; its
// ‹ › (stepper), shown under the pointer and while the option is being edited, step its value down or up.
var hovered = undefined; // the row under the pointer: a redraw makes its clip again, still hovered
function pressable(clip, label, i, rest, stepper) {
    clip.onRelease = function() {
        if (!stepper) {
            Wd.request("item.press", i);
            return;
        }
        var x = this._xmouse;
        var less = this.less._x;
        Wd.request("item.press", i, !this.less._visible ? 0 : x > 726 ? 1 : x > less - 24 && x < less + 24 ? -1 : 0);
    };
    clip.onRollOver = function() {
        hovered = i;
        Wd.tint(label, "text");
        if (stepper) clip.less._visible = clip.more._visible = true;
    };
    clip.onRollOut = function() {
        if (hovered == i) hovered = undefined;
        Wd.tint(label, rest);
        if (stepper) clip.less._visible = clip.more._visible = clip.editing;
    };
}

function row(x, y, i, selected, editing) {
    var kind = Wd.get("item.kind", i);
    if (kind == "header") {
        attach(self.page, "head", x, y).label.text = ("" + Wd.get("item.label", i)).toUpperCase();
        return;
    }
    var clip = attach(self.page, "row", x, y);
    var on = i == selected;
    clip.tick._visible = on;
    Wd.tint(clip.tick, editing && on ? "gold" : "red");
    Wd.tint(clip.line, "text", 0.07);
    // The whole row takes the pointer, not only its words.
    clip.hit._visible = false;
    clip.hitArea = clip.hit;
    clip.label.text = ("" + Wd.get("item.label", i)).toUpperCase();
    var rest = Wd.get("item.alert", i) == true ? "red" : kind == "info" || !on ? "muted" : "text";
    Wd.tint(clip.label, rest);
    if (kind != "info") {
        pressable(clip, clip.label, i, rest, kind == "option");
    }
    var value = Wd.get("item.value", i);
    if (value == undefined) value = kind == "command" ? ">" : "";
    clip.less.text = "‹";
    clip.more.text = "›";
    clip.editing = kind == "option" && on && editing;
    clip.less._visible = clip.more._visible = clip.editing || kind == "option" && hovered == i;
    if (hovered == i && kind != "info") Wd.tint(clip.label, "text");
    clip.value.text = value;
    clip.less._x = clip.value._x - clip.value.textWidth - 20; // just before the value
    Wd.tint(clip.value, editing && on || Wd.get("item.changed", i) == true ? "gold" : kind == "command" ? "muted" : "text");
}

// A centred page: title, message, red rule, then the choices (side by side when two), the cursor's hint under them.
function drawAsk(count, selected) {
    var message = Wd.get("page.message");
    var side = count == 2;
    var height = 22 + (message == undefined ? 0 : 64) + 30 + (side ? 52 : count * 52) + 40;
    var y = -height / 2;
    var head = attach(self.ask, "askHead", 0, y);
    head.label.text = ("" + Wd.get("page.title")).toUpperCase();
    Wd.tint(head.label, "text", 0.7);
    y += 22;
    if (message != undefined) {
        attach(self.ask, "askText", 0, y + 36).label.text = message;
        y += 64;
    }
    Wd.tint(attach(self.ask, "rule", 0, y + 10).bar, "red");
    y += 50;
    for (var i = 0; i < count; i++) {
        var choice = attach(self.ask, "choice", side ? (i == 0 ? -120 : 120) : 0, side ? y : y + i * 52);
        var on = i == selected;
        choice.label.text = ("" + Wd.get("item.label", i)).toUpperCase();
        choice._xscale = choice._yscale = on ? 120 : 92;
        Wd.tint(choice.label, on ? "text" : "muted");
        pressable(choice, choice.label, i, on ? "text" : "muted");
        choice.mark._visible = on;
        Wd.tint(choice.mark, "red");
    }
    y += side ? 52 : count * 52;
    var hint = selected >= 0 ? Wd.get("item.hint", selected) : undefined;
    attach(self.ask, "askNote", 0, y + 10).label.text = hint == undefined ? "" : hint;
}

// A section's name: the cursor goes to its first row the cursor can take (past headers and text-only rows).
function sectionTap(at) {
    return function() {
        var count = Wd.get("item.count");
        while (at < count - 1 && (Wd.get("item.kind", at) == "header" || Wd.get("item.kind", at) == "info")) at++;
        Wd.request("item.point", at);
    };
}

function draw() {
    clearAll();
    var depth = Wd.get("page.depth");
    var shown = depth > 0;
    self._visible = shown;
    if (!shown) return;
    var count = Wd.get("item.count");
    var selected = Wd.get("item.selected");
    var editing = Wd.get("item.editing") == true;
    var groups = Wd.get("group.count");
    var sidebar = groups > 0;
    var centred = Wd.get("page.centred") == true;
    self.divider._visible = sidebar && !centred;
    self.kicker.text = sidebar && !centred ? ("" + Wd.get("page.title")).toUpperCase() : "";
    Wd.tint(self.kicker, "text", 0.75);
    self.railFoot.text = sidebar && !centred ? "Left / Right: sections    Shift+Esc: built-in settings" : "";
    self.legend.text = centred ? "Rims: move    Centre: pick    Esc: back"
        : editing ? "Rims: change    Centre: set    Esc: back" : "Rims: move    Centre: change    Esc: back";
    if (centred) {
        drawAsk(count, selected);
        return;
    }
    // The sections: the cursor's lit; its rows are the ones from its first to the next section's.
    var current = -1;
    for (var g = 0; g < groups; g++)
        if (Wd.get("group.item", g) <= selected) current = g;
    for (var r = 0; r < groups; r++) {
        var item = attach(self.groups, "section", 0, r * 44);
        var on = r == current;
        item.label.text = ("" + Wd.get("group.label", r)).toUpperCase();
        item.label._xscale = item.label._yscale = on ? 112 : 100;
        item.tick._visible = on;
        Wd.tint(item.tick, "red");
        Wd.tint(item.label, on ? "text" : "muted");
        pressable(item, item.label, -1, on ? "text" : "muted");
        item.onRelease = sectionTap(Wd.get("group.item", r));
    }
    var first = 0, last = count;
    var title = Wd.get("page.title");
    if (current >= 0) {
        first = Wd.get("group.item", current);
        if (current + 1 < groups) last = Wd.get("group.item", current + 1);
        title = Wd.get("group.label", current);
        if (Wd.get("item.kind", first) == "header") first++;
    }
    var x = sidebar ? 440 : 260;
    var head = attach(self.page, "pageHead", x, 72);
    head.label.text = ("" + title).toUpperCase();
    head.pos.text = current >= 0 ? (current + 1) + " / " + groups : "";
    Wd.tint(head.line, "text", 0.14);
    // The rows: each one's place, then the window around the cursor.
    var at = [];
    var y = 0, cursorAt = 0;
    for (var i = first; i < last; i++) {
        at.push(y);
        if (i == selected) cursorAt = y;
        y += Wd.get("item.kind", i) == "header" ? HEAD : ROW;
    }
    var window = BOTTOM - TOP;
    var scroll = Math.max(0, Math.min(cursorAt + ROW / 2 - window / 2, y - window));
    var bottom = TOP;
    for (var n = first; n < last; n++) {
        var top = TOP + at[n - first] - scroll;
        if (top < TOP - 4 || top + ROW > BOTTOM + 4) continue;
        row(x, top, n, selected, editing);
        bottom = top + ROW;
    }
    // The cursor's hint under the rows.
    var hint = selected >= 0 ? Wd.get("item.hint", selected) : undefined;
    attach(self.page, "hintLine", x, bottom + 18).label.text = hint == undefined ? "" : hint;
}

var asked;
this.onEnterFrame = function() {
    var wanted = Wd.setting("settingsLayout") == "pages" ? "pages" : "sidebar";
    if (wanted != asked) {
        asked = wanted;
        Wd.request("page.useLayout", wanted);
    }
    var revision = Wd.get("page.revision");
    if (revision != drawn) {
        draw();
        drawn = revision;
        Wd.request("page.drawn", revision);
    }
};

stop();
