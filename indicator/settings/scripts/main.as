// The settings: the page the engine has up (scope menu), drawn. Sidebar layout: the sections (group.*) listed at the
// left, the cursor's section's rows at the right under its title; pages layout: the page's rows alone. The rows scroll
// to keep the cursor in view; only the rows on screen are made. A centred page (the pause menu, a question) is
// centred text: its title, message, a red rule and the choices, the cursor's large with a red mark. Each new
// page.revision is drawn, then answered with page.drawn.

var self = this;
var TOP = 126, BOTTOM = 600, ROW = 50, HEAD = 56, WIDTH = 760;
var drawn = -1, drawnScale = 1;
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
        if (dragged) return; // the end of a drag, not a tap
        if (!stepper) {
            Wd.request("item.press", i);
            return;
        }
        var x = this._xmouse;
        var less = this.less._x;
        var k = scale(); // the arrows grow with the interface size about their middles
        Wd.request("item.press", i, !this.less._visible ? 0 : x > 746 - 20 * k ? 1 : x > less - 24 * k && x < less + 24 * k ? -1 : 0);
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
        var header = attach(self.page, "head", x, y);
        header.label.text = ("" + Wd.get("item.label", i)).toUpperCase();
        header.label._y = 30 * scale();
        return;
    }
    var clip = attach(self.page, "row", x, y);
    var on = i == selected;
    // Taller with the interface size: its words grow in place (fit ui in movie.json), the row around them.
    var k = scale();
    clip.hit._yscale = 1250 * k;
    clip.tick._y = 15 * k;
    clip.label._y = clip.value._y = 25 * k;
    clip.less._y = clip.more._y = 23 * k;
    clip.line._y = 49 * k;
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
    clip.less._x = clip.value._x - (clip.value.textWidth + 20) * k; // just before the value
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

// The interface size (ui.scale, 1 when the engine has none).
function scale() {
    var s = Wd.get("ui.scale");
    return s > 1 ? s : 1;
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
    // Close (a touch screen has no Escape): back a page, or out of the menu at its first.
    self.close.text = depth > 1 ? "BACK" : "CLOSE";
    Wd.tint(self.close, "text", 0.85);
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
        // Further apart as the interface grows, as far as every section stays above the footer.
        var item = attach(self.groups, "section", 0, r * Math.min(44 * scale(), 500 / groups));
        item.tick._y = -10 * scale();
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
    var k = scale();
    var head = attach(self.page, "pageHead", x, 72);
    head.label._y = 18 * k;
    head.pos._y = 24 * k;
    head.line._y = 52 * k;
    var top = 72 + 54 * k;
    head.label.text = ("" + title).toUpperCase();
    head.pos.text = current >= 0 ? (current + 1) + " / " + groups : "";
    Wd.tint(head.line, "text", 0.14);
    // The rows: each one's place, then the window around the cursor.
    var at = [];
    var y = 0, cursorAt = 0;
    for (var i = first; i < last; i++) {
        at.push(y);
        if (i == selected) cursorAt = y;
        y += (Wd.get("item.kind", i) == "header" ? HEAD : ROW) * k;
    }
    // Taller rows with the interface size: fewer fit, the rest scroll.
    var window = BOTTOM - top;
    var scroll = Math.max(0, Math.min(cursorAt + ROW * k / 2 - window / 2, y - window));
    // From a row's top: a row cut by the window's top would be left out, a gap above the first one shown. The next
    // row's top (the last row still fits), never past the cursor's.
    for (var j = 0; j < at.length; j++)
        if (at[j] >= scroll - 4) {
            scroll = Math.min(at[j], cursorAt);
            break;
        }
    rowsFirst = first;
    rowsLast = last;
    rowsLeft = x - 20;
    rowStep = ROW * k;
    var bottom = top;
    for (var n = first; n < last; n++) {
        var at_ = top + at[n - first] - scroll;
        if (at_ < top - 4 || at_ + ROW * k > BOTTOM + 4) continue;
        row(x, at_, n, selected, editing);
        bottom = at_ + ROW * k;
    }
    // The cursor's hint under the rows.
    var hint = selected >= 0 ? Wd.get("item.hint", selected) : undefined;
    attach(self.page, "hintLine", x, bottom + 18).label.text = hint == undefined ? "" : hint;
}

// Dragging the rows (a touch screen has no wheel): the cursor moves a row per row height, the rows with it; let go
// moving, it runs on and slows (a fling). Headers and text-only rows are skipped, as the rims skip them.
var rowsFirst = 0, rowsLast = 0, rowsLeft = 0, rowStep = ROW;
var drag = undefined, dragged = false, fling = 0, flingAt = 0;

function stepCursor(n) {
    var at = Wd.get("item.selected");
    for (; n != 0; n += n > 0 ? -1 : 1) {
        var next = at;
        do next += n > 0 ? 1 : -1;
        while (next >= rowsFirst && next < rowsLast && (Wd.get("item.kind", next) == "header" || Wd.get("item.kind", next) == "info"));
        if (next < rowsFirst || next >= rowsLast) break;
        at = next;
    }
    if (at != Wd.get("item.selected")) Wd.request("item.point", at);
}

var dragger = new Object();
dragger.onMouseDown = function() {
    fling = 0;
    dragged = false;
    var page = self.page;
    drag = self._visible && Wd.get("page.centred") != true && page._xmouse > rowsLeft && !(Wd.get("item.editing") == true)
        ? {at: page._ymouse, last: page._ymouse, v: 0} : undefined;
};
dragger.onMouseMove = function() {
    if (drag == undefined) return;
    var y = self.page._ymouse;
    drag.v = drag.v * 0.5 + (y - drag.last) * 0.5;
    drag.last = y;
    if (!dragged && Math.abs(y - drag.at) < 12) return;
    dragged = true;
    var n = (drag.at - y) / rowStep; // the finger up: the rows up, the cursor down
    n = n > 0 ? Math.floor(n) : Math.ceil(n);
    drag.at -= n * rowStep;
    stepCursor(n);
};
dragger.onMouseUp = function() {
    if (drag != undefined && dragged && Math.abs(drag.v) > 4) {
        fling = -drag.v;
        flingAt = 0;
    }
    drag = undefined;
};
Mouse.addListener(dragger);

function flingTick() {
    if (fling == 0) return;
    flingAt += fling;
    var n = flingAt / rowStep;
    n = n > 0 ? Math.floor(n) : Math.ceil(n);
    flingAt -= n * rowStep;
    stepCursor(n);
    fling *= 0.9;
    if (Math.abs(fling) < 1.5 || !self._visible) fling = 0;
}

self.close.onRelease = function() { Wd.request("app.back"); };

var asked;
this.onEnterFrame = function() {
    flingTick();
    var wanted = Wd.setting("settingsLayout") == "pages" ? "pages" : "sidebar";
    if (wanted != asked) {
        asked = wanted;
        Wd.request("page.useLayout", wanted);
    }
    var revision = Wd.get("page.revision");
    if (revision != drawn || scale() != drawnScale) {
        drawnScale = scale();
        draw();
        drawn = revision;
        Wd.request("page.drawn", revision);
    }
};

stop();
