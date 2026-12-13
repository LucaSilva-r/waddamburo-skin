// Song select, Drumhead wheel. A big drum sits off the left edge in the genre colour of what is under the cursor (the
// Waddamburo mark on the drumhead, turning with the spokes; ripples on the beat). The library rides the drum's rim as spokes: genre folders (DON
// opens or closes one in place), songs with their level for the shown course; the cursor's row level on the right of
// the drum, grown. Right: the song's details, its five courses as crests, the online top three for the shown course.
// DON on a song moves the drum to the crests: rims pick one (or the back crest), DON plays it (select.course, then
// song.start). Either drum drives the one cursor. After the back crest, the wrench crest opens the drum's play options
// (options.step), worked like the settings menu: rims move up and down, DON enters a row (then the rims change it and
// DON leaves it), DON on Done closes.
//
// The screen opens from the entry's drum: its logo, rings and glow start where the entry left them (centre 640,280)
// and glide left, growing into the drumhead and its rims, while the spokes come out along the rim.
//
// The dan dojo (screen.name danSelect) is this same wheel over the dojo's rows: series folders, their courses as
// spokes (the bead a medal once passed, row.medal; the level ring the rank's crest, row.rank). In place of the
// course crests the panel shows the course's songs (chart.*) and exams (dan.exam.*); DON on a course asks to confirm
// (danAsk), DON again plays it (course.start), a rim goes back.
//
// The engine gives rows by index only: the movie keeps each row's clip on its node across an open or a close by
// shifting the rows under the opened one by the change in rows.count.

var CX = -140, CY = 360;    // the drum's centre once in place (left of the stage: the titles get the room)
var RIM = 480;              // the rim the spokes stand on (room inside it for a cleared song's badge)
var HEAD = 410;             // the drumhead's radius
var FROM_X = 640, FROM_Y = 280; // the entry's drum
var FROM_HEAD = 120, FROM_RIM = 170;
var INTRO = 42;             // frames the drum takes from the entry's place to its own
var BEAT = 47;              // frames per pulse, as the entry
var FRONT_TO = 980, FRONT_FRAMES = 36; // the beat's front: how far it goes and in how many frames
var GAP = 6;                // arc length between spokes
// The spokes' easing (what is left of the distance after one tick) is the list's "wheel" in movie.json: the engine
// moves them, this script only says where each goes when something changes.
var WINDOW = 24;            // rows asked for on each side of the cursor
// Every level on the rim: a folder opens in place, its rows in the list after it (one folder open at a time: opening
// another closes the rest, LibraryRows.Single).
var arcR = RIM;             // the radius the rows' spacing is measured on
var SEEN = 1.05;            // radians either side of the cursor that are on screen

// The rings: where the entry had them (radius, alpha) and where they end up on the wheel.
var RINGS = [
    { name: "rim", from: 170, fromA: 7, to: 480, toA: 22, size: 440 },
    { name: "ringA", from: 250, fromA: 13, to: 560, toA: 6, size: 560 },
    { name: "ringB", from: 360, fromA: 5, to: 700, toA: 4, size: 700 },
    { name: "ringC", from: 480, fromA: 3.5, to: 900, toA: 3, size: 700 }
];

// The entry's drum, for going back to it (a second player joins): the rings where the entry has them.
var ENTRY_RINGS = [];
for (var er = 0; er < RINGS.length; er++) {
    ENTRY_RINGS.push([RINGS[er].from, RINGS[er].fromA]);
}

// From the results the drum starts where theirs was left: bare, at the left third, its rings round it.
var FROM_ENTRY = Wd.get("screen.from") != "result";
if (!FROM_ENTRY) {
    FROM_X = 360;
    FROM_Y = 372;
    FROM_HEAD = 202;
    FROM_RIM = 210;
    var from = [[210, 0], [300, 6], [460, 4.5], [640, 3]];
    for (var k = 0; k < RINGS.length; k++) {
        RINGS[k].from = from[k][0];
        RINGS[k].fromA = from[k][1];
    }
}

var COURSES = ["easy", "normal", "hard", "oni", "ura"];
var COURSE_EN = ["Easy", "Normal", "Hard", "Oni", "Ura"];
var COURSE_GLYPH = ["易", "普", "難", "鬼", "裏"];
// A skin colour (theme.json) as [r, g, b], for the colours this script blends.
function rgb(name) {
    var c = Wd.color(name);
    return [c >> 16 & 255, c >> 8 & 255, c & 255];
}
var COURSE_RGB = [rgb("course.easy"), rgb("course.normal"), rgb("course.hard"), rgb("course.oni"), rgb("course.ura")];
var WHITE = rgb("text");
// best.crown's tags: played but not cleared, cleared, full combo, all GOOD.
var CROWNS = {
    none: { text: "NOT CLEARED", rgb: rgb("crown.none"), a: 0.12 },
    clear: { text: "CLEAR", rgb: rgb("crown.clear"), a: 0.55 },
    fullCombo: { text: "FULL COMBO", rgb: rgb("crown.fullCombo"), a: 0.85 },
    dondaful: { text: "DONDERFUL", rgb: rgb("crown.dondaful"), a: 0.85 }
};
var MUTED = rgb("muted");
var DARK = rgb("background"); // a level on a crown-coloured disc
var SURFACE = rgb("surface");
var ENTRY_RED = rgb("red");  // the entry's ripples, which the wheel's take over
// Genre colours: a folder's name picks one by a word in it, else by its letters.
var GENRES = [
    { words: ["vocaloid", "ボーカロイド", "ボカロ"], rgb: rgb("genre.vocaloid") },
    { words: ["anime", "アニメ"], rgb: rgb("genre.anime") },
    { words: ["pop", "ポップ"], rgb: rgb("genre.jpop") },
    { words: ["child", "kids", "folk", "どうよう", "童謡"], rgb: rgb("genre.doyo") },
    { words: ["variety", "バラエティ"], rgb: rgb("genre.variety") },
    { words: ["classic", "クラシック"], rgb: rgb("genre.classic") },
    { words: ["game", "ゲーム"], rgb: rgb("genre.game") },
    { words: ["namco", "ナムコ"], rgb: rgb("genre.namco") }
];

var self = this;
var DAN = Wd.get("screen.name") == "danSelect";
var EXAMS = {
    soul_gauge: { glyph: "魂", name: "魂ゲージ", en: "Soul gauge", unit: "%", under: false },
    goods: { glyph: "良", name: "良", en: "GOOD", unit: "", under: false },
    oks: { glyph: "可", name: "可", en: "OK", unit: "", under: true },
    bads: { glyph: "不", name: "不可", en: "BAD", unit: "", under: true },
    combo: { glyph: "続", name: "最大コンボ", en: "Max combo", unit: "", under: false },
    hits: { glyph: "叩", name: "叩けた数", en: "Hits", unit: "", under: false },
    score: { glyph: "点", name: "スコア", en: "Score", unit: "", under: false },
    rolls: { glyph: "連", name: "連打数", en: "Drumroll", unit: "", under: false }
};
// A series' colour (its game's edition colour), as the genres colour song folders.
var SERIES = { green: [107, 191, 74], blue: [74, 143, 214], yellow: [232, 197, 90], red: [214, 34, 43], white: [243, 235, 232],
    murasaki: [138, 82, 217], kimidori: [156, 204, 58], momoiro: [224, 80, 122], sorairo: [66, 169, 207], "katsu-don": [240, 138, 42] };
var GOLD_RGB = rgb("gold"), RED_RGB = rgb("red");
// A rank's crest: kyu blue 級, dan red 段, the four masters gold 達, a challenge purple 挑.
function rankRgb(rank) {
    return rank == undefined ? MUTED : rank <= 10 ? rgb("blue") : rank <= 20 ? RED_RGB : rank <= 24 ? GOLD_RGB : rgb("course.ura");
}
function rankGlyph(rank) {
    return rank == undefined ? "段" : rank <= 10 ? "級" : rank <= 20 ? "段" : rank <= 24 ? "達" : "挑";
}

var list = this.list;
var panels = [];            // every row clip made, bound or not
var byRow = {};             // row -> panel
var made = 0;
var started = false;
var frame = 0;
var pending = undefined;    // an open or a close waiting for rows.count to change
var opened = undefined;     // {row, from, to, until}: nodes that slide out of their parent
var windowFirst = -1;
var look = 0;               // bumped when every row's look must be redone (the shown course changed)
var shownKey = "";
var lastGenre = "";
var genreRgbNow = MUTED;    // the drum's colour, eased toward the cursor's genre
var genreTo = MUTED;

var courseTold = false;     // the engine has the shown course (asked again each frame until it takes it)
var mode = "browse";        // browse the wheel, or "course": the drum picks a course of the song under the cursor
var course = 3;             // the course shown (and played): oni
var choice = 3;             // the crest under the drum in course mode; -1 the back crest
// Two players: each drum's own crest (its rims move it, its DON locks it in); the song starts once both are in.
var picks = [3, 3];
var locked = [false, false];
function two() {
    return Wd.get("player.joined", 1) == true && Wd.get("player.joined", 2) == true;
}

// The play options: a panel per drum (0 left, 1 right), opened from the wrench crest (choice or pick -2).
var TOOL = -2;
var BOARD = -3; // the leaderboard crest (one player): Wd.request("scores.show")
var OPT_KEYS = ["speed", "doron", "abekobe", "random", "shinuchi"];
var OPT_LABELS = ["Speed", "Vanish", "Inverse", "Random", "Shin-uchi"];
var OPT_RANDOM = ["Off", "Whimsical", "Haphazard"];
var OPT_ROWS = OPT_KEYS.length + 1; // and Done
var optOpen = [false, false], optRow = [0, 0], optEditing = [false, false];
var optHover = [-1, -1]; // the row under the pointer (its ‹ › show)

// One player: the drum that is playing (either drum drives the cursor; the options are that player's).
function soloDrum() {
    return Wd.get("player.joined", 1) == true ? 0 : 1;
}

// The drum this frame (the intro moves it): centre, drumhead and rim radii, 0 to 1 how far in.
var drumX = FROM_X, drumY = FROM_Y, headR = FROM_HEAD, rimR = FROM_RIM, inward = 0;
var spin = 0;                // degrees the mark has turned: the spokes' travel along the rim

// Screen shapes: the drum and its wheel hold the stage's left edge, the panel its right one (anchored in movie.json).
// Narrower than 16:9 (to 4:3) the drum goes further left and the wheel and the panel draw smaller.
var stageWidth = 1280;
var narrow = 0;             // 0 at 16:9 and wider, 1 at 4:3
var panelScale = 1;
var ui = 1;                 // the interface size (ui.scale)
var compactPanel = false;   // the online ranks left out so the panel can grow (a big interface size)
var placedScale = -1;       // the panel scale the fixed panel parts were last placed for

function readStage() {
    var width = Wd.get("stage.width");
    stageWidth = width == undefined ? 1280 : width;
    narrow = Math.max(0, Math.min(1, (1280 - stageWidth) / 320));
    var grown = Wd.get("ui.scale");
    ui = grown > 1 ? grown : 1;
    // The panel grows with the interface size as far as it stays above the (grown) bottom bar: its parts from y 96
    // to about 580 (the online ranks' last row). When that would hold it back, the online ranks go (the leaderboard
    // behind the board crest has them) and it ends at the best score's row, about y 410. The dojo keeps its parts.
    var room = 720 - 52 * ui - 12 - 96;
    compactPanel = !DAN && ui > 1 && room / (580 - 96) < 1 + (ui - 1) / 2;
    // Half as much as the rest: grown fully, its crests crowd the wheel's titles.
    var panelGrown = 1 + (ui - 1) / 2;
    panelScale = (1 - 0.15 * narrow) * Math.max(1, Math.min(panelGrown, room / ((compactPanel ? 410 : 580) - 96)));
}

// Where the drum's centre goes: its place on a 16:9 screen, kept from the stage's left edge (movies are drawn in the
// middle of the stage, so a wider one has its left edge left of 0).
function homeX() {
    // A bigger interface size takes it further left: the grown titles get room before the panel.
    return CX - (stageWidth - 1280) / 2 - 70 * narrow - 150 * (ui - 1);  // 4:3 keeps its place (it was -60 - 150)
}

// The panel is drawn smaller about its top right corner on a narrow stage.
function sx(x) {
    return 1248 - (1248 - x) * panelScale;
}

function sy(y) {
    return 96 + (y - 96) * panelScale;
}

function panelPart(clip, x, y, scale) {
    clip._x = sx(x);
    clip._y = sy(y);
    clip._xscale = scale * panelScale;
    clip._yscale = clip._xscale;
}

// The panel's fixed parts, again when the stage's shape changed.
function placePanel() {
    if (placedScale == panelScale) {
        return;
    }
    placedScale = panelScale;
    panelPart(self.courseName, 848, 346, 100);
    for (var p = 0; p < 10; p++) {
        panelPart(self["pip" + p], 950 + 23 * p, 346, 100);
    }
    panelPart(self.best, 848, 388, 100);
    panelPart(self.sRule, 848, 420, 100);
    panelPart(self.sLabel, 848, 446, 100);
    panelPart(self.r0, 848, 482, 100);
    panelPart(self.r1, 848, 516, 100);
    panelPart(self.r2, 848, 550, 100);
}

// ---- helpers --------------------------------------------------------------------------------------------------------

function setText(field, text) {
    if (field.text != text) {
        field.text = text;
    }
}

// A clip keeps the tint it was last given: most are the same frame after frame, and each new one is an object.
// This run of the script: a skin save swaps the movie in place, keeping the clips' variables (a tint cached on them)
// but not their colours, so a cache from an earlier run does not count.
var greying = false; // dress() of a spoke on the side the cursor is not on: every colour its grey
function tint(clip, rgb, alpha) {
    var a = alpha == undefined ? 1 : alpha;
    if (greying) {
        var l = (rgb[0] * 0.3 + rgb[1] * 0.59 + rgb[2] * 0.11) * 0.8;
        rgb = [l, l, l];
    }
    clip.tintA = a; // fade() multiplies it
    Wd.tint(clip, rgb, a);
}

// a toward b by k; b itself once within half a level (the drum's colour then stops changing).
function mix(a, b, k) {
    if (Math.abs(a[0] - b[0]) < 0.5 && Math.abs(a[1] - b[1]) < 0.5 && Math.abs(a[2] - b[2]) < 0.5) {
        return b;
    }
    return [a[0] + (b[0] - a[0]) * k, a[1] + (b[1] - a[1]) * k, a[2] + (b[2] - a[2]) * k];
}

function ease(t) {
    return t < 0.5 ? 4 * t * t * t : 1 - Math.pow(-2 * t + 2, 3) / 2;
}

function thousands(n) {
    var s = "" + Math.floor(n);
    var out = "";
    while (s.length > 3) {
        out = "," + s.substr(s.length - 3) + out;
        s = s.substr(0, s.length - 3);
    }
    return s + out;
}

function genreRgb(name) {
    if (name == undefined || name == "") {
        return MUTED;
    }
    if (DAN && SERIES[name.toLowerCase()] != undefined) {
        return SERIES[name.toLowerCase()];
    }
    var low = name.toLowerCase();
    for (var g = 0; g < GENRES.length; g++) {
        for (var w = 0; w < GENRES[g].words.length; w++) {
            if (low.indexOf(GENRES[g].words[w]) >= 0) {
                return GENRES[g].rgb;
            }
        }
    }
    var sum = 0;
    for (var c = 0; c < name.length; c++) {
        sum += name.charCodeAt(c);
    }
    return GENRES[sum % GENRES.length].rgb;
}

// The genre folder a row is under (a top row's own name), as the engine says (row.folder); the last one found while
// the row has no values yet.
function genreOf(r) {
    var folder = Wd.get("row.folder", r);
    return folder == undefined ? lastGenre : folder;
}

// row.levels as five numbers (undefined where the song has no such course); undefined for a row without them.
function levelsOf(r) {
    var text = Wd.get("row.levels", r);
    if (text == undefined) {
        return undefined;
    }
    var out = [];
    var part = "";
    for (var i = 0; i <= text.length; i++) {
        var ch = i < text.length ? text.charAt(i) : ",";
        if (ch == ",") {
            out.push(part == "" ? undefined : parseInt(part, 10));
            part = "";
        } else {
            part += ch;
        }
    }
    return out;
}

// A spoke's share of the rim, as arc length.
// Bigger with the interface size (the spokes grow about their rim point: fit ui in movie.json): fewer on the rim.
function size(kind, selected) {
    if (kind == "folder" || kind == "back") {
        return (selected ? 60 : 44) * ui;
    }
    return (selected ? 116 : 40) * ui;
}

// ---- spokes ---------------------------------------------------------------------------------------------------------

function take() {
    for (var i = 0; i < panels.length; i++) {
        if (panels[i].row == undefined && !panels[i].dying) {
            return panels[i];
        }
    }
    var clip = list.attachMovie("row", "p" + made, made);
    made++;
    var p = {clip: clip, row: undefined, goal: 0, f: 0, dying: false, sel: undefined, look: -1};
    clip.onRelease = function() { tapRow(p); };
    // The engine's wheel: faded out (folded into its parent, or off the window's ends) it is free again; near the
    // centre it says how near (blend() grows the big look).
    clip.onGone = function() { release(p); };
    clip.onFocus = function(f) { p.f = f; };
    panels.push(p);
    return p;
}

// Fills a spoke with its node's look (again when it is selected or not, or the shown course changed).
function dress(p, selected) {
    var r = p.row;
    var kind = Wd.get("row.kind", r);
    var c = p.clip;
    p.kind = kind;
    p.sel = selected;
    p.look = look;
    greying = p.grey == true;
    p.playable = Wd.get("row.playable", r) != false;
    // A back row looks like a folder: its bead, "× CLOSE" in the folder's colour.
    var back = kind == "back";
    var folder = kind == "folder" || back;
    var genre = genreOf(r);
    var rgb = genreRgb(genre);
    var title = Wd.get("row.title", r);
    p.title = title;
    p.depth = Wd.get("row.depth", r); // a row's node keeps its depth (its index moves when a folder opens above it)
    var sub = Wd.get("row.subtitle", r);
    title = title == undefined ? "" : title;
    sub = sub == undefined ? "" : sub;

    // A folder: a hollow bead, its name in its colour and how many songs.
    c.bring._visible = folder;
    c.htext._visible = folder;
    c.hcount._visible = folder;
    if (folder) {
        tint(c.bring, rgb);
        setText(c.htext, back ? "×  CLOSE" : title.toUpperCase());
        tint(c.htext, rgb);
        var count = back ? undefined : Wd.get("row.count", r);
        var word = DAN ? (count == 1 ? " course" : " courses") : (count == 1 ? " song" : " songs");
        setText(c.hcount, count == undefined ? "" : count + word);
        c.htext._y = count == undefined ? 1 : -4;   // no count under it (a close row): the name level with the bead
    }

    // A song has both looks, compact and big: blend() fades between them by where the spoke is, so the big one is
    // always at the centre (picked by the cursor, a spoke still on its way there drew big off the centre).
    var levels = levelsOf(r);
    var song = !folder;
    // A song's bead is plain (the circle stays calm); its result is in its level ring (below). A dan course passed:
    // its bead is a medal.
    var crown = song ? Wd.get("row.crown", r) : undefined;
    var isCourse = kind == "course";
    var medal = isCourse ? Wd.get("row.medal", r) : undefined;
    var played = medal != undefined;
    p.played = played;
    c.cring._visible = played;
    c.cfill._visible = played && crown != "none";
    if (isCourse && played) {
        tint(c.cring, rankRgb(Wd.get("row.rank", r)));
        tint(c.cfill, medal == "gold" ? GOLD_RGB : RED_RGB);
    }
    c.bead._visible = song && !played;
    c.title._visible = song;
    c.title._x = 24;
    if (song && isCourse) {
        var rank = Wd.get("row.rank", r);
        tint(c.bead, rankRgb(rank));
        setText(c.title, title);
        // No level ring: the bead's colour is the rank's.
        var level = undefined;
        var ringRgb = rankRgb(rank);
    } else if (song) {
        tint(c.bead, rgb);
        setText(c.title, title);
        // A badge inside the rim, the titles all starting at the bead: a cleared song's result (no course is chosen
        // while browsing), the level of the course it was cleared on, on a disc in the crown's colour (row.crown: the
        // hardest course with one); a chart row's own level. Nothing for a song not cleared.
        var cleared = crown != undefined && crown != "none";
        var ci = -1;
        if (cleared && levels != undefined) {
            for (var k = 0; k < COURSES.length; k++) {
                if (COURSES[k] == Wd.get("row.crownCourse", r)) {
                    ci = k;
                }
            }
        }
        var chart = kind == "chart";
        var level = chart ? Wd.get("row.stars", r) : ci < 0 ? undefined : levels[ci];
        var badge = level != undefined && (chart || cleared);
        var ringRgb = chart ? COURSE_RGB[courseIndex(Wd.get("row.course", r))] : cleared ? CROWNS[crown].rgb : WHITE;
        setText(c.lnum, badge ? "" + level : "");
        tint(c.lring, ringRgb);
        tint(c.lfill, ringRgb);
        tint(c.lnum, chart ? WHITE : DARK);
    }
    c.lring._visible = c.lnum._visible = c.lfill._visible = badge == true && song && !isCourse;
    c.lfill._visible = c.lfill._visible && !chart;

    // At the centre: a big bead with a halo; a song also shows its level big, its title and artist.
    var big = song;
    c.halo._visible = true;
    c.bbead._visible = big && !played;
    c.blring._visible = c.blnum._visible = c.lring._visible;
    c.blfill._visible = c.lfill._visible;
    c.big._visible = big;
    tint(c.halo, rgb, 0.22);
    if (big) {
        tint(c.bbead, isCourse ? rankRgb(Wd.get("row.rank", r)) : rgb);
        setText(c.blnum, badge == true ? "" + level : "");
        tint(c.blring, ringRgb);
        tint(c.blfill, ringRgb);
        tint(c.blnum, chart ? WHITE : DARK);
        // The title and artist centred on the row (bigText's layout): the title up to two lines, then cut.
        // Written when the big look first shows (blend()): every text is a new texture, and most spokes pass by small.
        p.btitle = title;
        p.bsub = isCourse ? (medal == "gold" ? "金合格" : medal == "red" ? "合格"
            : Wd.get("row.playable", r) == false ? "Songs missing" : "") : sub;
    }
    c._visible = true;
    p.blend = -1;
    // Its row's values were not given yet (they come a frame after the window moves): dress it again next frame.
    if (Wd.get("row.title", r) == undefined) {
        p.look = -1;
    }
    greying = false;
}

// How big a spoke draws: fully at the wheel's centre, fading out over half a spoke's gap either side of it.
function blend(p) {
    var f = p.f;
    // Scrolling fast, rows pass the centre small: the big look (its texts new textures each row) eases in once the
    // cursor rests (or at once on a row it was drawn for).
    var resting = frame - detailMovedAt >= DETAIL_REST || p.bigFor == p.btitle + "|" + p.bsub;
    var grow = p.grow == undefined ? 1 : p.grow + ((resting ? 1 : 0) - p.grow) * 0.35;
    p.grow = Math.abs(grow - (resting ? 1 : 0)) < 0.01 ? (resting ? 1 : 0) : grow;
    f *= p.grow;
    if (f == p.blend) {
        return;
    }
    p.blend = f;
    var c = p.clip;
    var small = 1 - f;
    fade(c.halo, f);
    // The close row grows at the centre too (its bead and "× CLOSE"), the text kept clear of the bigger bead.
    var g = p.kind == "back" ? 1 + 0.6 * f : 1;
    c.bring._xscale = c.bring._yscale = c.htext._xscale = c.htext._yscale = 100 * g;
    c.htext._x = 24 + 8 * (g - 1);
    if (p.kind == "folder" || p.kind == "back") {
        return;
    }
    fade(c.bead, small);
    // The medal stays, growing to the big bead's size at the centre.
    c.cring._xscale = c.cring._yscale = c.cfill._xscale = c.cfill._yscale = 100 + 50 * f;
    fade(c.lring, small);
    fade(c.lfill, small);
    fade(c.lnum, small);
    fade(c.title, small);
    fade(c.bbead, f);
    fade(c.blring, f);
    fade(c.blfill, f);
    fade(c.blnum, f);
    if (f > 0) {
        setText(c.big.btitle, p.btitle);
        setText(c.big.bsub, p.bsub);
        p.bigFor = p.btitle + "|" + p.bsub;
    }
    fade(c.big, f);
}

// A clip's alpha is its tint's (tint() keeps it) times how far it is faded in: both are the one alpha the clip has.
function fade(clip, f) {
    clip._alpha = f * (clip.tintA == undefined ? 100 : clip.tintA * 100);
}

// The depth in colour: the cursor's, or the rows of the folder it is on once that is open.
function colourLevel(cur) {
    return Wd.get("row.depth", cur) + (Wd.get("row.opened", cur) == true ? 1 : 0);
}

// The folder whose rows are in colour (it keeps its own): the cursor's row once open, else the folder it is in.
function colourHolder(cur) {
    return Wd.get("row.opened", cur) == true ? cur : Wd.get("selected.parent");
}

// Radians either side of the cursor that are on screen: SEEN on the rim, less on a deeper ring (it is bigger: the same
// angle reaches past the screen's top and bottom, spokes nobody sees).
function seen() {
    return Math.min(SEEN, Math.asin(Math.min(1, 430 / arcR)));
}

function bind(r, s, alpha, out, selected) {
    var p = take();
    p.row = r;
    p.goal = s;
    p.clip.wheelSet(s, alpha, out);
    var cur = Wd.get("selected.row");
    p.grey = r != colourHolder(cur) && Wd.get("row.depth", r) != colourLevel(cur); // not dressed twice
    byRow[r] = p;
    dress(p, selected);
    return p;
}

function release(p) {
    if (p.row != undefined && byRow[p.row] == p) {
        byRow[p.row] = undefined;
    }
    p.row = undefined;
    p.dying = false;
    p.clip._visible = false;
}

// The clip showing row r, if any (an entry counts only while its clip still holds that row).
function panelOf(r) {
    var p = byRow[r];
    return p != undefined && p.row == r ? p : undefined;
}

function rebuildIndex() {
    byRow = {};
    for (var i = 0; i < panels.length; i++) {
        if (panels[i].row != undefined) {
            byRow[panels[i].row] = panels[i];
        }
    }
}

// An open or a close took: the rows under it moved by the change in rows.count.
function shift(op, count) {
    var d = count - op.count;
    if (op.open) {
        for (var i = 0; i < panels.length; i++) {
            if (panels[i].row != undefined && panels[i].row > op.row) {
                panels[i].row += d;
            }
        }
        opened = {row: op.row, from: op.row + 1, to: op.row + d, until: frame + 40};
    } else {
        var n = -d;
        var parent = panelOf(op.row);
        for (var j = 0; j < panels.length; j++) {
            var p = panels[j];
            if (p.row == undefined) {
                continue;
            }
            if (p.row > op.row && p.row <= op.row + n) {
                p.row = undefined;       // folds into its parent, fading
                p.dying = true;
                p.into = parent;
            } else if (p.row > op.row + n) {
                p.row -= n;
            }
        }
    }
    rebuildIndex();
}

// ---- layout ---------------------------------------------------------------------------------------------------------

// Each row's place along the rim (arc length from the cursor's row, which sits level with the drum's centre).
// Spaced evenly (the cursor's row as any other): the room the cursor's row takes is opened by roomed(), by where a
// row is, so dragging (which moves them all) never makes the rows jump when the cursor changes row.
// size(kind, false) inlined: this runs for ~50 rows on every step of a scroll.
function targets(cur, count) {
    var t = {};
    var limit = seen() * arcR + 120;
    var folderH = 44 * ui, songH = 40 * ui;
    t[cur] = 0;
    var s = 0;
    var k = Wd.get("row.kind", cur);
    var hc = k == "folder" || k == "back" ? folderH : songH;
    var h = hc;
    for (var r = cur + 1; r < count && s < limit; r++) {
        k = Wd.get("row.kind", r);
        var hr = k == "folder" || k == "back" ? folderH : songH;
        s += h / 2 + GAP + hr / 2;
        t[r] = s;
        h = hr;
    }
    s = 0;
    h = hc;
    for (var q = cur - 1; q >= 0 && s > -limit; q--) {
        k = Wd.get("row.kind", q);
        var hq = k == "folder" || k == "back" ? folderH : songH;
        s -= h / 2 + GAP + hq / 2;
        t[q] = s;
        h = hq;
    }
    return t;
}

// A place from targets() with the cursor's room opened: rows past the middle by more than half a small row are pushed
// out by half the room the selected look needs; nearer the middle, by as much as they are past it (no jump).
function roomed(p, room) {
    return p + room * Math.max(-1, Math.min(1, p / (20 * ui)));
}

// The cursor's big title ends before the panel (both grow with the interface size): its box narrows, a long title
// wraps or shrinks in it (_width: the box, not the text). The panel's left edge, in this movie's units, holds the
// stage's right edge (anchored); the title starts 34 into the spoke, which draws at its scale times ui.scale.
function fitBigTitle(c) {
    var panelLeft = sx(848) + (stageWidth - 1280) / 2;
    var scale = c._xscale / 100 * ui;
    var start = c._x + 34 * scale;
    c.big.btitle._width = Math.max(140, Math.min(370, (panelLeft - 24 - start) / scale));
}

var layoutKey = "";
var layoutT, layoutLevel, layoutHolder, layoutRoom;
var wheelKey = "";
var spinClip, spinAt = 0;   // the cursor's spoke and where it was: its travel turns the drum

function layout() {
    var count = Wd.get("rows.count");
    var cur = Wd.get("selected.row");
    if (count == undefined || cur == undefined || Wd.get("row.kind", cur) == undefined) {
        return;
    }
    // The rows' places, which spokes to bind and how each is dressed change only with the cursor, the rows (anything
    // the engine tells: Wd.changes()) or the look; in between only the easing below runs (a scroll's frames).
    // The path follows the drum (it grows out of the entry's place); the spokes' size with it.
    var k = (0.55 + 0.45 * inward) * (1 - 0.2 * narrow);
    var wk = drumX + "|" + drumY + "|" + rimR + "|" + ui + "|" + k;
    if (wk != wheelKey) {
        wheelKey = wk;
        list.wheel({x: drumX, y: drumY, radius: rimR + 50 * (ui - 1), spacing: arcR, scale: k});
        list._alpha = 100 * Math.min(1, inward * 1.6);
    }
    // Where each spoke goes, which to bind and how each is dressed change only with the cursor, the rows (anything
    // the engine tells: Wd.changes()), the look or a drag; the engine eases them there (the list's "wheel").
    var key = cur + "|" + count + "|" + Wd.changes() + "|" + look + "|" + ui + "|" + arcR + "|" + (opened != undefined)
        + "|" + wheelShift + "|" + mode;
    if (key != layoutKey) {
        layoutKey = key;
        aim(cur, count);
    }
    // Each frame only the cursor's spoke (it turns the drum, its title fits the panel) and the ones near the centre.
    var cp = panelOf(cur);
    if (cp != undefined) {
        var at = cp.clip.wheelAt();
        if (cp.clip == spinClip) {
            spin += (at - spinAt) / RIM * 180 / Math.PI;
        }
        spinClip = cp.clip;
        spinAt = at;
        fitBigTitle(cp.clip);
    }
    for (var i = 0; i < panels.length; i++) {
        var p = panels[i];
        if (p.row != undefined && !p.dying && (p.f > 0 || p.blend != 0)) {   // near the centre, or just dressed
            blend(p);
        }
    }
    if (opened != undefined && frame > opened.until) {
        opened = undefined;
        layoutKey = "";
    }
}

// The rows' places from the cursor: spokes bound to rows coming into view, each one's place and alpha given.
function aim(cur, count) {
    layoutT = targets(cur, count);
    layoutLevel = colourLevel(cur);
    layoutHolder = colourHolder(cur);
    var curKind = Wd.get("row.kind", cur);
    layoutRoom = (size(curKind, true) - size(curKind, false)) / 2;
    var t = layoutT;
    var limit = seen() * arcR;
    // Only the cursor's level is in colour (one folder open at a time: the rows that deep are its folder's), the rest
    // goes grey. On an open folder the cursor stays put: its rows are that level. The folder holding them keeps its colour.
    var level = layoutLevel;
    var holder = layoutHolder;

    // How far behind their places the settled spokes are (they move together: one tells): one that comes in joins
    // them where it is.
    var lag = 0;
    for (var i = 0; i < panels.length; i++) {
        var p = panels[i];
        if (p.row != undefined && !p.dying && t[p.row] != undefined) {
            lag = p.clip.wheelAt() - t[p.row];
            break;
        }
    }
    var first = panels.length == 0;

    var end = Math.min(count, cur + WINDOW);
    for (var r = Math.max(0, cur - WINDOW); r < end; r++) {
        var tr = t[r];
        if (tr == undefined || tr > limit || tr < -limit) {
            continue;
        }
        var bound = byRow[r];
        if (bound != undefined && bound.row == r || Wd.get("row.kind", r) == undefined) {
            continue;
        }
        if (opened != undefined && r >= opened.from && r <= opened.to && panelOf(opened.row) != undefined) {
            bind(r, panelOf(opened.row).clip.wheelAt(), 0, 0, r == cur);
        } else if (first) {
            // The screen's first rows come out of the drum, the far ones last.
            bind(r, t[r] * 0.4, 0, -160 - Math.abs(t[r]) * 0.3, r == cur);
        } else {
            bind(r, roomed(t[r] + wheelShift, layoutRoom) + lag, 1, 0, r == cur);
        }
    }

    var roomSpan = 20 * ui;
    var stepBack = mode == "course" || mode == "confirm";
    for (var k = 0; k < panels.length; k++) {
        var q = panels[k];
        if (q.row == undefined && !q.dying) {
            continue;
        }
        var selected = q.row == cur;
        // Dressed again when its row's title changes too (a regrouped list: its rows told a frame later).
        var grey = !q.dying && q.row != holder && q.depth != level;
        if (!q.dying && (q.sel != selected || q.look != look || q.title != Wd.get("row.title", q.row) || q.grey != grey)) {
            q.grey = grey;
            dress(q, selected);
        }
        var ts;
        var ta;
        if (q.dying) {
            // Folds into its parent, fading (then the engine says it is gone: onGone).
            ts = q.into != undefined && q.into.row != undefined ? q.into.goal : q.goal;
            ta = 0;
        } else if (t[q.row] == undefined) {
            ts = q.row < cur ? -limit - 300 : limit + 300;  // off the window's ends: swings away
            ta = 0;
        } else {
            var base = t[q.row] + wheelShift;
            var pushed = base / roomSpan;  // roomed(), inlined
            ts = base + layoutRoom * (pushed > 1 ? 1 : pushed < -1 ? -1 : pushed);
            // Fainter away from the cursor; while the drum is on the crests the wheel steps back.
            var away = ts < 0 ? -ts : ts;
            var far = away > limit ? 1 : away / limit;
            ta = away > limit + 200 ? 0
                : (q.playable ? 1 : 0.45) * (selected ? 1 : 0.85 - 0.65 * far) * (stepBack && !selected ? 0.4 : 1);
            if (grey) {
                ta *= 0.6;
            }
        }
        q.goal = ts;
        if (wheelShift != 0 && !q.dying) {
            q.clip.wheelTo(ts, ta, 0.35);   // close behind a dragging finger
        } else {
            q.clip.wheelTo(ts, ta);
        }
    }
}

// ---- the drum -------------------------------------------------------------------------------------------------------

// Beats so far: the previewed song's (music.beat) while one plays, else a steady pulse of BEAT frames.
function beatCount() {
    var music = Wd.get("music.beat");
    return music != undefined ? music : frame / BEAT;
}

// Blurred song background (crossfading songBg0/songBg1) with subtle GPU audio-reactive shading (menu_bg.slang).
var bgAlpha = [0, 0];
var bgInit = false;
self.flash0._visible = false;
self.flash1._visible = false;
self.songBg0._alpha = self.songBg1._alpha = 0;
// One additive overlay carries the light (menu_bg never reads the background), so a crossfade costs one effect pass.
self.atmos._shader = "menu_bg";

// The first light wash's drift (menu_bg's u_skin_param1.zw; the second is its mirror), from the frame count.
function washX() { return 0.24 + 0.07 * Math.sin(frame / 60 * 0.55); }
function washY() { return 0.30 + 0.08 * Math.cos(frame / 60 * 0.43); }

function atmosphere(e) {
    // Carry the entry's blurred background seamlessly on frame 0 if the same song came along.
    // Snap to 0/1 and hide inactive layers so 4K fillrate only draws the active backdrop.
    var hasBg = Wd.get("music.background") == true;
    var slot = Wd.get("music.background.slot");
    if (!bgInit) {
        bgInit = true;
        if (FROM_ENTRY && hasBg && (slot == 0 || slot == 1)) {
            bgAlpha[slot] = 1;
        }
    }
    var t0 = hasBg && slot == 0 ? 1 : 0;
    var t1 = hasBg && slot == 1 ? 1 : 0;
    bgAlpha[0] += (t0 - bgAlpha[0]) * 0.06;
    bgAlpha[1] += (t1 - bgAlpha[1]) * 0.06;
    if (bgAlpha[0] < 0.005) bgAlpha[0] = 0; else if (bgAlpha[0] > 0.995) bgAlpha[0] = 1;
    if (bgAlpha[1] < 0.005) bgAlpha[1] = 0; else if (bgAlpha[1] > 0.995) bgAlpha[1] = 1;
    self.songBg0._visible = bgAlpha[0] > 0;
    self.songBg1._visible = bgAlpha[1] > 0;
    self.songBg0._alpha = bgAlpha[0] * 100;
    self.songBg1._alpha = bgAlpha[1] * 100;
    self.bg._visible = bgAlpha[0] < 1 && bgAlpha[1] < 1;

    // Genre-tinted accent centered on the drum wheel; s_audio drives the subtle glow directly on the GPU.
    var ar = genreRgbNow[0] / 255;
    var ag = genreRgbNow[1] / 255;
    var ab = genreRgbNow[2] / 255;
    var cx = drumX / 1280;
    var cy = drumY / 720;
    self.atmos.setShaderParam(0, ar, ag, ab, e);
    self.atmos.setShaderParam(1, cx, cy, washX(), washY());
}

function drum() {
    var e = ease(Math.min(1, introAt / INTRO));
    inward = e;
    drumX = FROM_X + (homeX() - FROM_X) * e;
    drumY = FROM_Y + (CY - FROM_Y) * e;
    headR = FROM_HEAD + (HEAD - FROM_HEAD) * e;
    rimR = FROM_RIM + (RIM - FROM_RIM) * e;

    genreRgbNow = mix(genreRgbNow, genreTo, 0.12);
    var beats = beatCount();
    var beat = beats - Math.floor(beats);
    var swell = 1 + 0.012 * Math.max(0, 1 - beat / 0.35);

    var head = self.head;
    head._x = drumX;
    head._y = drumY;
    head._xscale = headR / HEAD * swell * 100;
    head._yscale = head._xscale;
    tint(head, genreRgbNow, Math.min(1, e * 2.5));

    // The entry's logo grows with the drumhead and gives way to it.
    var logo = self.logo;
    logo._x = drumX;
    logo._y = drumY;
    logo._xscale = headR / FROM_HEAD * 100;
    logo._yscale = logo._xscale;
    logo._alpha = FROM_ENTRY ? Math.max(0, 1 - e * 2.2) * 100 : 0;

    // The mark takes over from the entry's logo and turns with the spokes, in the genre's colour.
    var mark = self.mark;
    mark._x = drumX;
    mark._y = drumY;
    mark._xscale = head._xscale;
    mark._yscale = head._xscale;
    mark._rotation = spin;
    tint(mark, mix(genreRgbNow, WHITE, 0.25), 0.9 * Math.min(1, e * 2.2));

    // The entry's red glow fades; the genre's wash comes up behind the drum and breathes with the music's bass.
    atmosphere(e);
    self.glow._x = drumX;
    self.glow._y = drumY;
    self.glow._alpha = FROM_ENTRY ? 22 * (1 - e) : 0;
    tint(self.wash, genreRgbNow, 0.28 * e);
    self.wash._x = drumX;
    self.wash._xscale = self.wash._yscale = 100;

    for (var k = 0; k < RINGS.length; k++) {
        var ring = RINGS[k];
        var clip = self[ring.name];
        clip._x = drumX;
        clip._y = drumY;
        clip._xscale = (ring.from + (ring.to - ring.from) * e) / ring.size * 100;
        clip._yscale = clip._xscale;
        clip._alpha = ring.fromA + (ring.toA - ring.fromA) * e;
    }

    // On each beat a front leaves the drumhead's edge and brightens the rings one after another, inside out, as on
    // the entry (the rings stay put: nothing bright crosses under the titles). The ripples are kept hidden.
    self.ripple0._visible = self.ripple1._visible = false;
    var beat = beats - Math.floor(beats);
    var travel = beat * BEAT / FRONT_FRAMES;    // 0 to 1 while the front crosses; over 1 it has gone
    var front = (HEAD + (FRONT_TO - HEAD) * travel) * headR / HEAD;
    var strength = (travel > 1 ? 0 : 1 - 0.5 * travel) * e;
    for (var w = 0; w < RINGS.length; w++) {
        var lit = RINGS[w];
        var radius = (lit.from + (lit.to - lit.from) * e);
        var gap = (front - radius) / 30;
        self[lit.name]._alpha = (lit.fromA + (lit.toA - lit.fromA) * e) * (1 + 2.5 * Math.exp(-gap * gap) * strength);
    }
}

// ---- the right side: the selection, its courses, the scores ---------------------------------------------------------

var detail = this.detail;
var detailAlpha = 0;
var detailX = 888;
var levels = undefined;     // the cursor's song's levels

var CREST_EASE = 40;         // frames the crests take to settle (they ease by 0.3 a frame)
var detailsCKey = "", detailsDKey = "", detailsBusyUntil = 0;

var DETAIL_REST = 6;         // frames the cursor rests on a row before the panel shows it
var detailCur, detailMovedAt = 0;

function details() {
    var cur = Wd.get("selected.row");
    var title = Wd.get("selected.title");
    var shownIn = Math.max(0, Math.min(1, (introAt - INTRO * 0.5) / (INTRO * 0.6)));
    var scrolling = false;
    if (title != undefined) {
        // Again whenever anything shown changes (the rows arrive a frame after the cursor moves).
        var key = cur + "|" + title + "|" + course + "|" + Wd.get("selected.bpm") + "|" + Wd.get("row.levels", cur) + "|" + genreOf(cur);
        if (cur != detailCur) {
            // The first row shown shows at once; a move from one row to another waits for the cursor to rest.
            detailMovedAt = detailCur == undefined ? -DETAIL_REST : frame;
            detailCur = cur;
        }
        var moved = shownKey.indexOf(cur + "|" + title + "|") != 0;
        if (key != shownKey && moved && frame - detailMovedAt < DETAIL_REST) {
            // Scrolling: the panel stays hidden, its texts (each a new texture) wait until the cursor rests.
            detailAlpha = 0;
            detailX = 868;
            scrolling = true;
        } else if (key != shownKey) {
            shownKey = key;
            var kind = Wd.get("selected.kind");
            var genre = genreOf(cur);
            if (genre != undefined && genre != "") {
                lastGenre = genre;
            }
            var rgb = genreRgb(genre);
            genreTo = rgb;
            // The folder beside the heading, a breadcrumb (Songs › Recently Played) on a bubble that hugs it (crumb's layout).
            // The folders the cursor is in, and the folder under it ("› Original › J-POP").
            var path = Wd.get("selected.path");
            var crumb = path == undefined ? "" : path;
            if (kind == "folder") {
                crumb = crumb == "" ? title : crumb + " › " + title;
            }
            setText(self.crumb.genre, crumb == "" ? "" : "› " + crumb);
            tint(self.crumb.genre, rgb);
            setText(detail.title, title);
            var bpm = Wd.get("selected.bpm");
            detail.tagBg._visible = bpm != undefined;
            setText(detail.bpm, bpm == undefined ? "" : "BPM " + bpm);
            if (kind == "back") {
                setText(detail.sub, "Closes the folder");
                levels = undefined;
            } else if (kind == "folder") {
                var count = Wd.get("row.count", cur);
                var word = DAN ? (count == 1 ? " course" : " courses") : (count == 1 ? " song" : " songs");
                setText(detail.sub, count == undefined ? "" : count + word);
                levels = undefined;
            } else {
                var sub = Wd.get("row.subtitle", cur);
                setText(detail.sub, sub == undefined ? "" : sub);
                levels = levelsOf(cur);
            }
            if (moved) {
                detailAlpha = 0;
                detailX = 868;
            }
        }
    }
    detailAlpha = 1 + (detailAlpha - 1) * 0.8;
    detailX = 848 + (detailX - 848) * 0.82;
    detail._alpha = detailAlpha * shownIn * 100;
    panelPart(detail, detailX + 40 * (1 - shownIn), 96, 100);
    self.crumb.genre._alpha = shownIn * 100;

    // The rest (crests, levels, scores, the options) is redrawn when what it shows changes, and for CREST_EASE frames
    // after the crests' state does (they grow and slide); a cursor moving through the list changes only its texts.
    var ckey = mode + "|" + choice + "|" + picks[0] + "|" + picks[1] + "|" + locked[0] + "|" + locked[1] + "|" + lastPick
        + "|" + compactPanel + "|" + ui + "|" + stageWidth + "|" + shownIn + "|" + optOpen[0] + "|" + optOpen[1];
    if (ckey != detailsCKey) {
        detailsCKey = ckey;
        detailsBusyUntil = frame + CREST_EASE;
    }
    var dkey = ckey + "|" + Wd.changes() + "|" + wakes + "|" + course + "|" + shownKey;
    // Scrolling, the crests keep the song they show (the panel waits for the cursor to rest): nothing to redraw.
    if ((dkey == detailsDKey || scrolling) && frame > detailsBusyUntil) {
        if (DAN) {
            danDetails(shownIn);
        }
        return;
    }
    detailsDKey = dkey;

    // The crests: each course's level; the shown course filled. In course mode the drum's crest has a stronger halo in
    // its colour and they make room for the back crest.
    // The charts (chart.*: a song's courses, or every difficulty of an osu! set) as crests, CRESTS at a time: the row
    // scrolls to keep the drum's crest in it, a count at either end says how many more there are.
    var onSong = levels != undefined;
    var n = onSong ? chartCount() : 0;
    var shownChart = mode == "course" && choice >= 0 ? choice : firstChoice();
    var focus = mode == "course" ? (two() ? picks[lastPick] : choice) : shownChart;
    // Course mode: the wrench and back crests take the row's first places, so one crest fewer shows (the row scrolls).
    crestShown = mode == "course" ? CRESTS - 1 : CRESTS;
    if (focus >= 0) {
        crestFirst = Math.max(0, Math.min(Math.max(0, n - crestShown), focus - Math.floor(crestShown / 2)));
    }
    crestFirst = Math.min(crestFirst, Math.max(0, n - crestShown));
    // One player on the wrench or back crest: that one grows, the shown course stays filled but small.
    var aside = mode == "course" && !two() && choice < 0;
    for (var i = 0; i < CRESTS; i++) {
        var crest = self["c" + i];
        var j = crestFirst + i;
        var has = j < n && i < crestShown;
        var ci = has ? chartCourse(j) : i;
        var v = has ? Wd.get("chart.stars", j) : undefined;
        setText(crest.glyph, COURSE_GLYPH[ci]);
        setText(crest.level, v == undefined ? "–" : "" + v);
        // Two players choosing: each drum's crest is shown as picked (not only the last one moved).
        // Browsing: no course chosen (the last one comes back once a song is confirmed).
        var on = has && mode != "browse" && (mode == "course" && two() ? j == picks[0] || j == picks[1] : j == shownChart);
        tint(crest.disc, on ? COURSE_RGB[ci] : SURFACE);
        tint(crest.ring, COURSE_RGB[ci], on ? 1 : 0.55);
        var picked = mode == "course" && (two() ? j == picks[0] || j == picks[1] : j == choice);
        tint(crest.halo, COURSE_RGB[ci], mode == "course" && two() ? 0 : picked ? 0.4 : on ? 0.2 : 0);
        // Two players choosing: picked crests are filled, not grown (two grown crests side by side overlap).
        var scale = on && !(mode == "course" && two()) && !aside ? 100 : 82;
        crest.size = crest.size == undefined ? scale : crest.size + (scale - crest.size) * 0.3;
        var homeCrest = (mode == "course" ? 1022 : 882) + i * 70;
        crest.home = crest.home == undefined ? homeCrest : crest.home + (homeCrest - crest.home) * 0.3;
        panelPart(crest, crest.home, 250, crest.size);
        // An end crest with more beyond it fades: the row goes on.
        var edge = i == 0 && crestFirst > 0 || i == crestShown - 1 && j < n - 1;
        crest._alpha = (!has ? (onSong || i >= crestShown ? 0 : 30) : edge ? 55 : 100) * shownIn;
    }
    var before = crestFirst, after = Math.max(0, n - crestFirst - crestShown);
    setText(self.moreL, before > 0 ? "‹ " + before : "");
    setText(self.moreR, after > 0 ? after + " ›" : "");
    panelPart(self.moreL, self.c0.home, 196, 100);
    panelPart(self["moreR"], self["c" + (crestShown - 1)].home, 196, 100);
    self.moreL._alpha = self.moreR._alpha = shownIn * 100;
    // Two players: a 1P and a 2P marker over each drum's crest (bigger once locked in).
    var both = mode == "course" && two();
    for (var m = 0; m < 2; m++) {
        var marker = self["pick" + (m + 1)];
        marker._visible = both;
        if (!both) {
            continue;
        }
        var slot = picks[m] - crestFirst;
        if (picks[m] >= 0 && (slot < 0 || slot >= crestShown)) {
            marker._visible = false;   // its crest is scrolled out of the row
            continue;
        }
        var target = picks[m] == -1 ? self.back : picks[m] == TOOL ? self.tool : self["c" + slot];
        var shared = picks[0] == picks[1];
        setText(marker.tag, (m + 1) + "P");
        tint(marker.disc, rgb("player." + (m + 1)));
        marker._x = target._x + (shared ? (m == 0 ? -15 : 15) * panelScale : 0);
        marker._y = target._y - 50 * panelScale; // over the crest: its level is under it
        marker._xscale = marker._yscale = (locked[m] ? 115 : 85) * panelScale;
        marker._alpha = 100 * shownIn; // full colour while choosing too: dimmed it read as grey
    }
    var back = self.back;
    setText(back.glyph, "戻");
    setText(back.level, "");
    tint(back.disc, SURFACE);
    tint(back.ring, WHITE, 0.3);
    tint(back.halo, WHITE, mode == "course" && (two() ? picks[0] == -1 || picks[1] == -1 : choice == -1) ? 0.3 : 0);
    var backSize = mode == "course" && !two() && choice == -1 ? 100 : 82;
    back.size = back.size == undefined ? backSize : back.size + (backSize - back.size) * 0.3;
    back.home = back.home == undefined ? 882 : back.home + (882 - back.home) * 0.3;
    panelPart(back, back.home, 250, back.size);
    back._alpha += ((mode == "course" ? 100 : 0) - back._alpha) * 0.3;
    drawOptions(shownIn);
    drawEmpty(shownIn);

    var lv = onSong && shownChart >= 0 ? Wd.get("chart.stars", shownChart) : undefined;
    var shownName = onSong && shownChart >= 0 ? Wd.get("chart.name", shownChart) : undefined;
    setText(self.courseName, shownName == undefined ? "" : shownName);
    for (var p = 0; p < 10; p++) {
        var pip = self["pip" + p];
        pip._visible = onSong;
        tint(pip, lv != undefined && p < lv ? COURSE_RGB[course] : WHITE, lv != undefined && p < lv ? 1 : 0.1);
        pip._alpha = shownIn * 100;
    }

    // The player's own best on the shown course: score and crown (the first joined drum's).
    var kindNow = Wd.get("selected.kind");
    var scored = kindNow == "song" || kindNow == "chart";
    var me = Wd.get("player.joined", 1) == false && Wd.get("player.joined", 2) == true ? 2 : 1;
    var bestScore = Wd.get("best.score", me);
    var crown = CROWNS[Wd.get("best.crown", me)];
    var best = self.best;
    best._visible = scored;
    best._alpha = shownIn * 100;
    setText(best.label, bestScore == undefined ? "Not played yet" : "Your best");
    setText(best.score, bestScore == undefined ? "" : thousands(bestScore));
    best.tagBg._visible = crown != undefined;
    setText(best.crown, crown == undefined ? "" : crown.text);
    if (crown != undefined) {
        tint(best.tagBg, crown.rgb, crown.a);
    }

    // The online top three for the shown course.
    var ranks = Wd.get("scores.count");
    self.sRule._alpha = shownIn * 100;
    self.sRule._visible = self.sLabel._visible = !compactPanel;
    setText(self.sLabel, !scored ? "" : ranks == undefined || ranks == 0
        ? "No online scores for " + COURSE_EN[course] + " yet" : "TaikOnline · " + COURSE_EN[course]);
    self.sLabel._alpha = shownIn * 100;
    for (var rk = 0; rk < 3; rk++) {
        var row = self["r" + rk];
        var has = scored && ranks != undefined && rk < ranks && !compactPanel;
        row._visible = has;
        row._alpha = shownIn * 100;
        if (has) {
            setText(row.num, "" + (rk + 1));
            setText(row.who, Wd.get("scores.name", rk));
            setText(row.score, thousands(Wd.get("scores.score", rk)));
        }
    }
    if (DAN) {
        danDetails(shownIn);
    }
}

// ---- the dan dojo: a course's songs and exams in place of the course crests, the confirm prompt --------------------

var danKey = "";
var askAlpha = 0;

function danDetails(shownIn) {
    // What the song wheel shows for a song is not a course's: off.
    var off = ["back", "moreL", "moreR", "courseName", "best", "sRule", "sLabel", "r0", "r1", "r2", "pick1", "pick2"];
    for (var o = 0; o < off.length; o++) {
        self[off[o]]._visible = false;
    }
    for (var c = 0; c < CRESTS; c++) {
        self["c" + c]._visible = false;
    }
    for (var p = 0; p < 10; p++) {
        self["pip" + p]._visible = false;
    }
    var info = self.danInfo;
    var onCourse = Wd.get("selected.kind") == "course";
    info._visible = onCourse;
    info._alpha = detail._alpha;
    info._x = detail._x;
    askAlpha += ((mode == "confirm" ? 1 : 0) - askAlpha) * 0.3;
    self.danAsk._alpha = askAlpha * 100;
    self.danAsk._visible = askAlpha > 0.01;
    self.danAsk._x = detail._x;
    var row = Wd.get("selected.row");
    var key = row + "|" + Wd.get("selected.title") + "|" + Wd.get("chart.count") + "|" + Wd.get("chart.name", 0) + "|"
        + Wd.get("dan.exam.count") + "|" + Wd.get("dan.exam.type", 0) + "|" + Wd.get("row.medal", row);
    if (key == danKey) {
        return;
    }
    danKey = key;
    var songs = onCourse ? Wd.get("chart.count") : 0;
    songs = songs == undefined ? 0 : songs;
    var medal = Wd.get("row.medal", row);
    var path = Wd.get("selected.path");
    if (onCourse) {
        setText(detail.sub, (path == undefined ? "" : path + "  ·  ") + songs + (songs == 1 ? " song" : " songs")
            + (medal == "gold" ? "  ·  金合格" : medal == "red" ? "  ·  合格" : ""));
    }
    for (var s = 0; s < 3; s++) {
        var sr = info["s" + s];
        sr._visible = s < songs;
        if (s >= songs) continue;
        var ci = chartCourse(s);
        setText(sr.num, "" + (s + 1));
        tint(sr.disc, COURSE_RGB[ci]);
        setText(sr.glyph, COURSE_GLYPH[ci]);
        var t = Wd.get("chart.name", s);
        setText(sr.title, t == undefined ? "" : t);
        var stars = Wd.get("chart.stars", s);
        setText(sr.stars, stars == undefined ? "" : "★" + stars);
    }
    var exams = onCourse ? Wd.get("dan.exam.count") : 0;
    exams = exams == undefined ? 0 : exams;
    info.rule._visible = info.head._visible = info.headR._visible = info.headG._visible = exams > 0;
    tint(info.rule, WHITE, 0.1);
    setText(info.head, "Exams");
    setText(info.headR, "合格");
    setText(info.headG, "金合格");
    for (var e = 0; e < 4; e++) {
        var x = info["x" + e];
        x._visible = e < exams;
        if (e >= exams) continue;
        var type = Wd.get("dan.exam.type", e);
        var d = EXAMS[type];
        if (d == undefined) d = { glyph: "?", name: type, en: type, unit: "", under: false };
        var target = Wd.get("dan.exam.target", e);
        var gold = Wd.get("dan.exam.gold", e);
        tint(x.ring, WHITE, 0.3);
        setText(x.glyph, d.glyph);
        setText(x.name, d.name);
        setText(x.rule, d.en + (d.under ? " · under" : " · at least"));
        setText(x.red, target == undefined ? "–" : thousands(target) + d.unit);
        setText(x.gold, gold == undefined || gold == 0 ? "–" : thousands(gold) + d.unit);
    }
    setText(info.note, onCourse && Wd.get("row.playable", row) == false ? "Some of its songs are not in your library" : "");
    // The prompt: the course's crest in its rank's colour, the question, what it holds.
    var rank = Wd.get("row.rank", row);
    tint(self.danAsk.disc, rankRgb(rank));
    setText(self.danAsk.glyph, rankGlyph(rank));
    setText(self.danAsk.ask, "Take the " + Wd.get("selected.title") + " exam?");
    setText(self.danAsk.sub, songs + " songs in a row, no stopping");
}

// DON on a course: the prompt; DON again plays it, a rim takes it back.
function askCourse() {
    if (Wd.get("row.playable", Wd.get("selected.row")) == false) {
        sound("ui.error");
        return;
    }
    mode = "confirm";
    sound("course.lock");
}

function startCourse() {
    started = Wd.request("course.start");
    sound(started ? "song.start" : "ui.error");
    if (!started) {
        mode = "browse";
    }
}

// ---- input ----------------------------------------------------------------------------------------------------------

function show(row) {
    var count = Wd.get("rows.count");
    if (count == undefined || count == 0) {
        return;
    }
    var to = Math.max(0, Math.min(count - 1, row));
    if (to != Wd.get("selected.row")) {
        sound("ui.step");
    }
    Wd.request("select.row", to);
}

// One of the skin's sounds (sounds/sounds.json); played for a press, it stands in for the engine's don/ka tick.
function sound(name) {
    Wd.request("sound.play", name);
}

function showCourse(i) {
    if (i != course) {
        course = i;
        look++;
        Wd.request("select.course", COURSES[i]);
    }
}

var CRESTS = 5;             // crests shown at once
var crestShown = CRESTS;    // crests showing now (course mode: one fewer, the wrench and back crests come first)
var crestFirst = 0;         // the chart on the first crest
var lastPick = 0;           // two players: the drum that moved its crest last (the row follows it)

function chartCount() {
    var n = Wd.get("chart.count");
    return n == undefined ? 0 : n;
}

// A chart's course, as an index in COURSES.
function chartCourse(j) {
    return courseIndex(Wd.get("chart.course", j));
}

// The chart the drum starts on: the first of the shown course, else the hardest up to oni, else the last.
function firstChoice() {
    var n = chartCount();
    if (levels == undefined || n == 0) {
        return -1;
    }
    var best = -1;
    for (var j = 0; j < n; j++) {
        var c = chartCourse(j);
        if (c == course) {
            return j;
        }
        if (c <= 3 && (best < 0 || Wd.get("chart.stars", j) > Wd.get("chart.stars", best))) {
            best = j;
        }
    }
    return best >= 0 ? best : n - 1;
}

// Shows a chart: its course is the shown one (the spokes' levels, the scores), and the engine plays it.
function showChart(j, drum) {
    if (j < 0) {
        return;
    }
    showCourse(chartCourse(j));
    if (drum == undefined) {
        Wd.request("select.chart", j);
    } else {
        Wd.request("select.chart", j, drum);
    }
}

// The next crest the rims reach: the back crest, the wrench, then each course the song has.
function stepChoice(dir) {
    return stepFrom(choice, dir);
}

function stepFrom(from, dir) {
    var n = chartCount();
    // In the row's order: the back crest, the wrench, the leaderboard (one player), then the charts; wrapping at
    // either end.
    var lead = two() ? [-1, TOOL] : [-1, TOOL, BOARD];
    var places = n + lead.length;
    var at = from >= 0 ? from + lead.length : 0;
    for (var l = 0; l < lead.length; l++)
        if (lead[l] == from) at = l;
    at = ((at + dir) % places + places) % places;
    return at < lead.length ? lead[at] : at - lead.length;
}

// Two players: both drums' courses to the engine, then the song.
function playBoth() {
    for (var d = 0; d < 2; d++) {
        if (picks[d] < 0) {
            picks[d] = firstChoice();
        }
        Wd.request("select.chart", picks[d], d + 1);
    }
    started = Wd.request("song.start");
    sound(started ? "song.start" : "ui.error");
    if (!started) {
        locked = [false, false];
    }
}

function playChoice() {
    showChart(choice);
    started = Wd.request("song.start");
    sound(started ? "song.start" : "ui.error");
}

// A course's index in COURSES (oni when unknown).
function courseIndex(name) {
    for (var i = 0; i < COURSES.length; i++) {
        if (COURSES[i] == name) {
            return i;
        }
    }
    return 3;
}

function decide() {
    if (pending != undefined) {
        return;
    }
    var row = Wd.get("selected.row");
    var kind = Wd.get("selected.kind");
    if (kind == "song") {
        choice = firstChoice();
        picks = [choice, choice];
        locked = [false, false];
        if (choice >= 0) {
            mode = "course";
            showChart(choice);
            sound("course.lock");
        } else {
            sound("ui.error");
        }
        return;
    }
    if (kind == "course") {
        askCourse();
        return;
    }
    if (kind == "chart") {
        started = Wd.request("song.start");
        sound(started ? "song.start" : "ui.error");
        return;
    }
    if (kind == "back") {
        closeParent();
        return;
    }
    var open = Wd.get("row.opened", row) != true;
    sound(open ? "ui.confirm" : "ui.back");
    // Another folder open beside it: that one folds away first, then this one opens (then: after the close lands).
    var sibling = Wd.get("selected.openSibling");
    if (open && sibling != undefined && sibling != row) {
        pending = {row: sibling, open: false, count: Wd.get("rows.count"), until: frame + 10, then: row};
        Wd.request("row.close", sibling);
        return;
    }
    pending = {row: row, open: open, count: Wd.get("rows.count"), until: frame + 10};
    Wd.request(open ? "row.open" : "row.close", row);
}

// Out of time: one step a frame towards a song (open what is closed, go down into it), then play its course.
function pickForThePlayer() {
    optOpen = [false, false];
    var row = Wd.get("selected.row");
    var kind = Wd.get("selected.kind");
    if (mode == "course") {
        if (two()) {
            playBoth();
            return;
        }
        if (choice < 0) {
            choice = firstChoice();
        }
        playChoice();
    } else if (kind == "song") {
        choice = firstChoice();
        if (choice >= 0) {
            playChoice();
        }
    } else if (Wd.get("row.opened", row) == true) {
        show(row + 1);
    } else if (kind == "back") {
        show(row - 1);
    } else {
        decide();
    }
}

function hit(d, side, part) {
    wake();
    if (started || joining >= 0) {
        return;
    }
    if (mode == "confirm") {
        if (part == "don") {
            startCourse();
        } else {
            mode = "browse";
            sound("ui.back");
        }
        return;
    }
    // The drum not playing (the other one is): its player joins (who's playing? on the entry, then back here).
    // The dojo has no joining: either drum drives its one cursor.
    if (!DAN && Wd.get("player.joined", d + 1) == false) {
        if (Wd.get("player.joined", 2 - d) == true) {
            leaveForJoin(d);
        }
        return;
    }
    if (empty()) {
        if (part == "don") {
            sound("ui.confirm");
            Wd.request("select.menu");
        } else {
            sound("ui.back");
            Wd.request("select.title");
        }
        return;
    }
    // A drum's options panel takes its hits (one player: whichever drum).
    var od = two() ? d : soloDrum();
    if (optOpen[od]) {
        optionsHit(od, side, part);
        return;
    }
    if (mode == "course" && two()) {
        if (part == "don") {
            if (picks[d] == TOOL) {
                openOptions(d);
                return;
            }
            if (picks[d] == -1) {
                mode = "browse";
                locked = [false, false];
                sound("ui.back");
                return;
            }
            locked[d] = true;
            Wd.request("select.chart", picks[d], d + 1);
            sound("course.lock");
            if (locked[0] && locked[1]) {
                playBoth();
            }
        } else {
            locked[d] = false;
            picks[d] = stepFrom(picks[d], side == "left" ? -1 : 1);
            lastPick = d;
            sound("ui.move");
            if (picks[d] >= 0) {
                showChart(picks[d], d + 1);
            }
        }
        return;
    }
    if (mode == "course") {
        if (part == "don") {
            if (choice == BOARD) {
                sound(Wd.request("scores.show") ? "ui.confirm" : "ui.error");
            } else if (choice == TOOL) {
                openOptions(soloDrum());
            } else if (choice == -1) {
                mode = "browse";
                sound("ui.back");
            } else {
                playChoice();
            }
        } else {
            choice = stepChoice(side == "left" ? -1 : 1);
            sound("ui.move");
            if (choice >= 0) {
                showChart(choice);
            }
        }
        return;
    }
    if (part == "don") {
        decide();
    } else {
        show(Wd.get("selected.row") + (side == "left" ? -1 : 1));
    }
}

// Closes the folder the cursor is in (a back row, the back button or the drum's rim trill); false at the top.
function closeParent() {
    var folder = Wd.get("selected.parent");
    if (folder == undefined || pending != undefined) {
        return false;
    }
    sound("ui.back");
    pending = {row: folder, open: false, count: Wd.get("rows.count"), until: frame + 10};
    Wd.request("row.close", folder);
    return true;
}

// The back button (Backspace, a controller's B): out of the course choice, else out of the folder; at the top back to
// title.
Wd.on("select.back", function() {
    wake();
    if (started || joining >= 0) {
        return;
    }
    if (optOpen[0] || optOpen[1]) {
        optOpen = [false, false];
        sound("ui.back");
        return;
    }
    if (mode == "course" || mode == "confirm") {
        mode = "browse";
        locked = [false, false];
        sound("ui.back");
    } else if (!closeParent() && pending == undefined) {
        sound("ui.back");
        Wd.request("select.title");
    }
});

// The list was built again (an osu! Group or Sort choice): every row index changed, so the spokes let go of theirs.
Wd.on("rows.rebuilt", function() {
    wake();
    for (var i = 0; i < panels.length; i++) {
        release(panels[i]);
    }
    pending = undefined;
    opened = undefined;
    windowFirst = -1;
    look++;
});

Wd.on("drum.hit", function(side, part) {
    hit(0, side, part);
}, 1);
Wd.on("drum.hit", function(side, part) {
    hit(1, side, part);
}, 2);

// ---- play options: the wrench crest and a panel per drum --------------------------------------------------------------

// The engine's names, written out (the skin linter checks each one).
function optValue(key, d) {
    if (key == "speed") return Wd.get("player.speed", d + 1);
    if (key == "doron") return Wd.get("player.doron", d + 1);
    if (key == "abekobe") return Wd.get("player.abekobe", d + 1);
    if (key == "random") return Wd.get("player.random", d + 1);
    return Wd.get("player.shinuchi", d + 1);
}

function optText(key, d) {
    var v = optValue(key, d);
    if (v == undefined) return "–";
    if (key == "speed") return (v == Math.floor(v) ? v + ".0" : "" + v) + "x";
    if (key == "random") return OPT_RANDOM[v];
    return v ? "On" : "Off";
}

function optDefault(key, d) {
    var v = optValue(key, d);
    return key == "speed" ? v == 1 || v == undefined : key == "random" ? !v : v != true;
}

// What the wrench crest says under it: the speed when it is not 1.0x, else whether anything else is on.
function optSummary(d) {
    if (!optDefault("speed", d)) return optText("speed", d);
    for (var i = 1; i < OPT_KEYS.length; i++)
        if (!optDefault(OPT_KEYS[i], d)) return "On";
    return "";
}

function openOptions(d) {
    optOpen[d] = true;
    optRow[d] = 0;
    optEditing[d] = false;
    var panel = self["opt" + (d + 1)];
    for (var i = 0; i < OPT_ROWS; i++)
        if (panel.list["r" + i] == undefined)
            optPressable(panel.list.attachMovie("optRow", "r" + i, i), d, i);
    for (var j = 0; j < OPT_ROWS; j++)
        panel.list["r" + j]._y = -76 + j * 38 + (j == OPT_ROWS - 1 ? 8 : 0);
    optHover[d] = -1;
    panel._alpha = 0;
    sound("ui.confirm");
}

// A row the pointer presses (its whole pill: hitArea): on its ‹ or › the value steps, elsewhere the row is picked
// (Done closes). The ‹ › show under the pointer and while the drum edits the row.
function optPressable(r, d, i) {
    r.hit._visible = false;
    r.hitArea = r.hit;
    r.onRollOver = function() { optHover[d] = i; };
    r.onRollOut = function() { if (optHover[d] == i) optHover[d] = -1; };
    r.onRelease = function() {
        wake();
        if (!optOpen[d]) return;
        if (i >= OPT_KEYS.length) {
            optOpen[d] = false;
            sound("ui.back");
            return;
        }
        // The value is right-aligned to x 116: › its last 22 px, ‹ the first 22 px of what it shows.
        var x = r._xmouse;
        var left = 116 - r.value.textWidth;
        var step = x > 94 ? 1 : x > left - 10 && x < left + 22 ? -1 : 0;
        if (step != 0) {
            Wd.request("options.step", OPT_KEYS[i], step, d + 1);
            sound("ui.move");
        } else if (optRow[d] != i) {
            sound("ui.move");
        }
        optRow[d] = i;
        optEditing[d] = false;
    };
}

function optionsHit(d, side, part) {
    var row = optRow[d];
    if (optEditing[d]) {
        // In a row: the rims change its value, DON leaves it.
        if (part == "ka") {
            Wd.request("options.step", OPT_KEYS[row], side == "left" ? -1 : 1, d + 1);
            sound("ui.move");
        } else {
            optEditing[d] = false;
            sound("ui.back");
        }
    } else if (part == "ka") {
        // The rims move up and down, as in the settings menu.
        var next = Math.max(0, Math.min(OPT_ROWS - 1, row + (side == "left" ? -1 : 1)));
        if (next != row) {
            optRow[d] = next;
            sound("ui.move");
        }
    } else if (row < OPT_KEYS.length) {
        optEditing[d] = true;
        sound("ui.step");
    } else {
        optOpen[d] = false;
        sound("ui.back");
    }
}

// Each frame: the wrench crest beside the back crest (course mode), and the open panels.
function drawOptions(shownIn) {
    var tool = self.tool;
    var solo = soloDrum();
    var lit = mode == "course" && (two() ? picks[0] == TOOL || picks[1] == TOOL : choice == TOOL);
    tint(tool.disc, SURFACE);
    // Gold, apart from the back crest's grey: the options' colour (changed values are gold in the panel too).
    tint(tool.ring, GOLD_RGB, lit ? 1 : 0.55);
    tint(tool.halo, GOLD_RGB, lit ? 0.3 : 0);
    tint(tool.icon, lit ? GOLD_RGB : MUTED);
    setText(tool.level, two() ? "" : optSummary(solo));
    tint(tool.level, GOLD_RGB);
    var toolSize = mode == "course" && !two() && choice == TOOL ? 100 : 82;
    tool.size = tool.size == undefined ? toolSize : tool.size + (toolSize - tool.size) * 0.3;
    panelPart(tool, 952, 250, tool.size);
    tool._alpha += ((mode == "course" ? 100 : 0) - tool._alpha) * 0.3;
    // The leaderboard crest beside the online ranks (one player, course mode).
    var board = self.board;
    var boardLit = mode == "course" && !two() && choice == BOARD;
    tint(board.disc, SURFACE);
    tint(board.ring, WHITE, boardLit ? 1 : 0.3);
    tint(board.halo, WHITE, boardLit ? 0.25 : 0);
    tint(board.icon, boardLit ? WHITE : MUTED);
    var boardSize = boardLit ? 80 : 62;
    board.size = board.size == undefined ? boardSize : board.size + (boardSize - board.size) * 0.3;
    // Without the online ranks (a big interface size) it ends the course's row, right of the level pips.
    panelPart(board, 1212, compactPanel ? 346 : 446, board.size);
    board._alpha += ((mode == "course" && !two() && !DAN ? 100 : 0) - board._alpha) * 0.3;
    var both = two();
    for (var d = 0; d < 2; d++) {
        var panel = self["opt" + (d + 1)];
        var open = optOpen[d] && mode == "course" && !started;
        if (!open) optOpen[d] = false;
        panel._alpha += ((open ? 100 : 0) - panel._alpha) * 0.35;
        panel._visible = panel._alpha > 1;
        if (!panel._visible) continue;
        // Two players: side by side in the column, smaller.
        // Over its player's name board: 1P's at the bottom left, 2P's at the bottom right (anchored in movie.json).
        var colour = rgb("player." + (d + 1));
        setText(panel.head, (d + 1) + "P  ·  Play options");
        for (var i = 0; i < OPT_ROWS; i++) {
            var r = panel.list["r" + i];
            if (r == undefined) continue;
            var here = i == optRow[d];
            var editing = here && optEditing[d];
            if (i < OPT_KEYS.length) {
                setText(r.label, OPT_LABELS[i]);
                var shown = optText(OPT_KEYS[i], d);
                setText(r.value, editing || optHover[d] == i ? "‹  " + shown + "  ›" : shown);
                tint(r.value, optDefault(OPT_KEYS[i], d) || editing ? WHITE : GOLD_RGB);
            } else {
                setText(r.label, "Done");
                setText(r.value, "");
            }
            r.hi._visible = here;
            tint(r.hi, colour, editing ? 1 : 0.45);
            tint(r.label, WHITE);
        }
    }
}

// No songs at all (no game data, nothing added yet): the whole screen says where songs go, per device
// (app.platform, songs.folder). DON opens the settings, a rim goes back.
function empty() {
    return !DAN && Wd.get("songs.total") == 0;
}

function drawEmpty(shownIn) {
    var on = empty();
    self.emptyBg._alpha = on ? 96 * shownIn : 0;
    self.noSongs._visible = on;
    if (!on) {
        return;
    }
    var box = self.noSongs;
    box._alpha = 100 * shownIn;
    var platform = Wd.get("app.platform");
    var folder = Wd.get("songs.folder");
    var body, alt;
    if (platform == "android") {
        body = "Copy TJA charts into this folder, one folder per song (a file manager, or a PC over USB):";
        alt = "Or mirror a PC's library: Settings › Network › Devices. Taiko Green: Settings › System.";
    } else if (platform == "ios") {
        body = "Copy TJA charts into Custom Songs in the Files app, one folder per song:";
        folder = "Files › On My iPhone › Waddamburo › Custom Songs";
        alt = "Or mirror a PC's library: Settings › Network › Devices. Taiko Green: Settings › System.";
    } else if (platform == "switch") {
        body = "Copy TJA charts to this folder on the SD card, one folder per song:";
        alt = "Or mirror a PC's library: Settings › Network › Devices. Taiko Green: Settings › System.";
    } else {
        body = "Put TJA charts in this folder, one folder per song:";
        alt = "Or add an osu! install in Settings › Libraries. Taiko Green: Settings › System.";
    }
    setText(box.body, body);
    setText(box.path, folder == undefined ? "" : folder);
    setText(box.alt, alt + " Then restart the game.");
}

function hints() {
    var kind = Wd.get("selected.kind");
    // Too cramped (a narrow stage for the interface size): the grown name boards at the bar's ends would cover them,
    // and they are the drum's keys (a touch screen taps).
    self.hintRow._visible = stageWidth / ui >= 1100;
    if (empty()) {
        setText(self.hintRow.kaText, "Ka · back");
        setText(self.hintRow.donText, "Don · settings");
    } else if (mode == "confirm") {
        setText(self.hintRow.kaText, "Ka · back");
        setText(self.hintRow.donText, "Don · start the exam");
    } else if (DAN && kind == "course") {
        setText(self.hintRow.kaText, "Ka · turn");
        setText(self.hintRow.donText, "Don · choose");
    } else if (optOpen[0] || optOpen[1]) {
        var e = optEditing[0] || optEditing[1];
        setText(self.hintRow.kaText, e ? "Ka · change" : "Ka · up / down");
        setText(self.hintRow.donText, e ? "Don · done" : "Don · choose");
    } else if (mode == "course" && two()) {
        setText(self.hintRow.kaText, "Ka · your course");
        setText(self.hintRow.donText, "Don · ready (both start it)");
    } else if (mode == "course") {
        setText(self.hintRow.kaText, "Ka · course");
        setText(self.hintRow.donText, choice == -1 ? "Don · back" : choice == TOOL ? "Don · play options"
            : choice == BOARD ? "Don · leaderboard" : "Don · play");
    } else {
        setText(self.hintRow.kaText, "Ka · turn");
        setText(self.hintRow.donText, kind == "song" ? "Don · choose course" : kind == "back" ? "Don · close" : kind == "folder"
            ? (Wd.get("row.opened", Wd.get("selected.row")) == true ? "Don · close" : "Don · open") : "Don · play");
    }
}

// The intro's clock: the frames since the screen opened, or, going back to the entry, running down to 0.
var introAt = 0;
var joining = -1;           // the drum (0 left, 1 right) joining from here: the wheel folds back to the entry's drum
var joinAsked = false;
var LEAVE_STEP = 1.6;       // intro frames a frame on the way back (about 26 frames)

// The drum not playing hits: everything folds back into the entry's drum, then the engine opens who's playing?.
function leaveForJoin(d) {
    joining = d;
    introAt = Math.min(frame, INTRO);
    FROM_X = 640;
    FROM_Y = 280;
    FROM_HEAD = 120;
    FROM_RIM = 170;
    FROM_ENTRY = true;
    for (var k = 0; k < RINGS.length; k++) {
        RINGS[k].from = ENTRY_RINGS[k][0];
        RINGS[k].fromA = ENTRY_RINGS[k][1];
    }
    sound("ui.confirm");
}

// ---- the pointer (mouse, touch) -------------------------------------------------------------------------------------
// A tap on a spoke brings it under the cursor; a folder also opens (or closes) at once, a song goes to its crests on a
// second tap. A crest picks its course, a second tap plays it; 戻 goes back to the wheel. In the dojo a course's
// question (danAsk) is answered by a tap on it or on the course again. One player only: two choose their courses with their drums.

function pointerFree() {
    return !started && joining < 0 && !optOpen[0] && !optOpen[1] && mode != "confirm";
}

function tapRow(p) {
    wake();
    if (p.row == undefined || p.dying || dragged) {
        return;
    }
    // The dojo asking to confirm a course: that course again plays it, another one is a step back first.
    if (mode == "confirm" && !started) {
        if (p.row == Wd.get("selected.row")) {
            startCourse();
            return;
        }
        mode = "browse";
    }
    if (!pointerFree()) {
        return;
    }
    if (mode != "browse") {
        mode = "browse";
        locked = [false, false];
    }
    // The engine moves the cursor by the next frame: DON once it is there (onEnterFrame).
    if (p.row == Wd.get("selected.row")) {
        decide();
    } else {
        // A folder opens at once (no step sound: the open sound plays in a moment). A song (a dojo course) is only
        // brought under the cursor, so clicking around and scrolling keep browsing; a second click goes to its courses.
        var tapped = Wd.get("row.kind", p.row);
        if (tapped == "song" || tapped == "chart" || tapped == "course") {
            show(p.row);
            return;
        }
        Wd.request("select.row", p.row);
        tapOpen = {row: p.row, until: frame + 10};
    }
}

var tapOpen = undefined; // a tapped row to open once the cursor reaches it (given up after 10 frames)

function tapOpened() {
    if (tapOpen == undefined) {
        return;
    }
    if (Wd.get("selected.row") == tapOpen.row && mode == "browse") {
        tapOpen = undefined;
        decide();
    } else if (frame > tapOpen.until) {
        tapOpen = undefined;
    }
}

function tapCrest(i) {
    wake();
    var j = crestFirst + i;
    if (!pointerFree() || two() || Wd.get("selected.kind") != "song" || i >= crestShown || j >= chartCount()) {
        return;
    }
    if (mode == "course" && choice == j) {
        playChoice();
        return;
    }
    sound(mode == "course" ? "ui.move" : "course.lock");
    mode = "course";
    choice = j;
    picks = [j, j];
    showChart(j);
}

function crestTap(i) {
    return function() { tapCrest(i); };
}

for (var i = 0; i < CRESTS; i++) {
    self["c" + i].onRelease = crestTap(i);
}
// The wheel turns what the drum's rims turn (the list, the crests, an options panel): up is the left rim.
var wheel = new Object();
wheel.onMouseWheel = function(delta) {
    wake();
    if (delta != 0) {
        hit(soloDrum(), delta > 0 ? "left" : "right", "ka");
    }
};
Mouse.addListener(wheel);
// The wrench crest: the play options (one player; two open theirs with their drums). A press beside an open panel
// closes it.
self.tool.onRelease = function() {
    wake();
    if (mode == "course" && !two() && !started && !optOpen[0] && !optOpen[1]) {
        choice = TOOL;
        openOptions(soloDrum());
    }
};
var optClose = new Object();
optClose.onMouseDown = function() {
    wake();
    for (var d = 0; d < 2; d++)
        if (optOpen[d] && !self["opt" + (d + 1)].box.hitTest(_root._xmouse, _root._ymouse, true)) {
            optOpen[d] = false;
            sound("ui.back");
        }
};
Mouse.addListener(optClose);

// Dragging the wheel: it follows the finger (wheelShift, added to every row's place in layout()); as a row passes
// the middle the cursor goes to it (the shift taken back by that row's distance, so nothing jumps). Let go moving, it
// runs on and slows (a fling); then the shift eases back to 0: the wheel settles on the cursor's row. A drag is no tap:
// the spoke under the release is not picked.
var drag = undefined;   // {y, last, v}: the pointer held down on the wheel
var dragged = false;
var fling = 0;
var wheelRaw = 0;       // how far the finger (or the fling) has moved the wheel, arc length
var wheelTaken = 0;     // what the cursor's moves took back of it
var wheelShift = 0;     // wheelRaw - wheelTaken while it moves, else 0
var wheelMove = undefined; // {row, by}: a cursor move asked for, taken back once the engine has made it
var dragger = new Object();
dragger.onMouseDown = function() {
    wake();
    fling = 0;
    dragged = false;
    // On the courses (one player) too: a drag backs out to the list first.
    drag = pointerFree() && (mode == "browse" || mode == "course" && !two()) && _root._xmouse < 760
        ? {y: _root._ymouse, last: _root._ymouse, v: 0} : undefined;
    if (drag != undefined) {
        wheelRaw = wheelShift;
        wheelTaken = 0;
    }
};
dragger.onMouseMove = function() {
    if (drag == undefined) return;
    wake();
    var y = _root._ymouse;
    drag.v = drag.v * 0.5 + (y - drag.last) * 0.5;
    drag.last = y;
    if (!dragged && Math.abs(y - drag.y) < 12) return;
    if (!dragged) drag.y = y; // no jump by the dead zone
    dragged = true;
    if (mode == "course") {
        mode = "browse";
        locked = [false, false];
        sound("ui.back");
    }
    wheelRaw += y - drag.y;
    drag.y = y;
};
dragger.onMouseUp = function() {
    wake();
    if (drag != undefined && dragged && Math.abs(drag.v) > 4) fling = drag.v;
    drag = undefined;
};
Mouse.addListener(dragger);

// Each frame, before layout(): the fling moves on; the cursor follows the shift (one row a frame at most).
function flingTick() {
    if (!pointerFree() || mode != "browse") {
        fling = 0;
        drag = undefined;
    }
    if (fling != 0) {
        wheelRaw += fling;
        fling *= 0.93;
        if (Math.abs(fling) < 1.5) fling = 0;
    }
    var moving = drag != undefined || fling != 0;
    var cur = Wd.get("selected.row");
    if (wheelMove != undefined) {
        if (cur == wheelMove.row) {
            wheelTaken -= wheelMove.by;
            wheelMove = undefined;
        } else if (frame > wheelMove.until) {
            wheelMove = undefined;  // refused (an end of the list): nothing taken back
        }
    }
    if (!moving) {
        wheelRaw = wheelTaken = 0;
        wheelShift = 0;
        return;
    }
    var count = Wd.get("rows.count");
    var pulled = wheelRaw - wheelTaken;
    // Past the list's ends it pulls ever harder (a rubber band) and a fling stops; let go, it springs back.
    var end = cur != undefined && count != undefined && (cur == 0 && pulled > 0 || cur == count - 1 && pulled < 0);
    if (end) {
        var most = 80 * ui;
        wheelShift = (pulled > 0 ? 1 : -1) * most * (1 - Math.exp(-Math.abs(pulled) / (most * 1.5)));
        fling = 0;
    } else {
        // The cursor moves a row per engine round trip: a faster finger or fling would carry the rows off the screen
        // (nothing left when it stops). The shift stays within a row and a half of it; the rest is dropped.
        // ponytail: caps fling speed at a row per round trip; jump several rows per select.row if that feels slow
        var lead = 1.5 * (44 * ui + GAP);
        if (Math.abs(pulled) > lead) {
            pulled = pulled > 0 ? lead : -lead;
            wheelRaw = wheelTaken + pulled;
        }
        wheelShift = pulled;
    }
    if (wheelMove != undefined || cur == undefined || count == undefined || end) return;
    var t = targets(cur, count);
    // The finger up (shift < 0): the rows below come up, the next one past halfway takes the cursor.
    if (cur + 1 < count && t[cur + 1] != undefined && wheelShift < -t[cur + 1] / 2) {
        wheelMove = {row: cur + 1, by: t[cur + 1], until: frame + 10};
        hit(soloDrum(), "right", "ka");
    } else if (cur > 0 && t[cur - 1] != undefined && wheelShift > -t[cur - 1] / 2) {
        wheelMove = {row: cur - 1, by: t[cur - 1], until: frame + 10};
        hit(soloDrum(), "left", "ka");
    }
}

// The bell left of the pause button: the notices panel (notices.open); a red dot while there are notices.
var bellButton = self.bellButton;
tint(bellButton.disc, SURFACE);
tint(bellButton.ring, WHITE, 0.3);
tint(bellButton.icon, MUTED);
tint(bellButton.badge, rgb("red"));
bellButton.onRelease = function() { Wd.request("notices.open"); };
bellButton.onRollOver = function() { tint(bellButton.ring, WHITE, 0.8); tint(bellButton.icon, WHITE); };
bellButton.onRollOut = function() { tint(bellButton.ring, WHITE, 0.3); tint(bellButton.icon, MUTED); };
Wd.on("notices.count", function(count) { bellButton.badge._visible = count > 0; });
bellButton.badge._visible = Wd.get("notices.count") > 0;

// The heart left of the bell: the song under the cursor's favourite mark (favourite.toggle, as P); red while it is one.
// Hidden where there are no favourites (a cabinet).
var heartButton = self.heartButton;
tint(heartButton.disc, SURFACE);
tint(heartButton.ring, WHITE, 0.3);
var heartHover = false;
function showHeart() {
    var marked = Wd.get("song.favourite");
    heartButton._visible = marked != undefined && !DAN;
    tint(heartButton.icon, marked ? rgb("red") : heartHover ? WHITE : MUTED);
}
heartButton.onRelease = function() {
    sound(Wd.request("favourite.toggle") ? "ui.confirm" : "ui.error");
};
heartButton.onRollOver = function() { heartHover = true; tint(heartButton.ring, WHITE, 0.8); showHeart(); };
heartButton.onRollOut = function() { heartHover = false; tint(heartButton.ring, WHITE, 0.3); showHeart(); };
Wd.on("song.favourite", showHeart);
showHeart();

// The pause button left of the search one: Escape (app.back), the screen's pause menu.
var pauseButton = self.pauseButton;
tint(pauseButton.disc, SURFACE);
tint(pauseButton.ring, WHITE, 0.3);
tint(pauseButton.icon, MUTED);
pauseButton.onRelease = function() { Wd.request("app.back"); };
pauseButton.onRollOver = function() { tint(pauseButton.ring, WHITE, 0.8); tint(pauseButton.icon, WHITE); };
pauseButton.onRollOut = function() { tint(pauseButton.ring, WHITE, 0.3); tint(pauseButton.icon, MUTED); };

// The search button beside the server's status (top right): the song search (search.open), as Tab.
var searchButton = self.searchButton;
tint(searchButton.disc, SURFACE);
tint(searchButton.ring, WHITE, 0.3);
tint(searchButton.icon, MUTED);
searchButton.onRelease = function() {
    if (!started && joining < 0) {
        sound(Wd.request("search.open") ? "ui.confirm" : "ui.error");
    }
};
searchButton.onRollOver = function() { tint(searchButton.ring, WHITE, 0.8); tint(searchButton.icon, WHITE); };
searchButton.onRollOut = function() { tint(searchButton.ring, WHITE, 0.3); tint(searchButton.icon, MUTED); };
searchButton._visible = !DAN;

// The leaderboard crest beside the online ranks (one player, in the course choice).
self.board.onRelease = function() {
    wake();
    if (pointerFree() && mode == "course" && !two() && !DAN) {
        choice = BOARD;
        sound(Wd.request("scores.show") ? "ui.confirm" : "ui.error");
    }
};
// The dojo's question: a tap on it plays the course.
self.danAsk.onRelease = function() {
    wake();
    if (mode == "confirm" && !started) {
        startCourse();
    }
};
self.back.onRelease = function() {
    wake();
    if (pointerFree() && mode == "course" && !two()) {
        mode = "browse";
        sound("ui.back");
    }
};

self.hintRow.gap._alpha = 0;
self.danInfo._visible = self.danAsk._visible = false;
if (DAN) {
    setText(self.crumb.heading, "Dan dojo");
    setText(self.crumb.mark.badgeGlyph, "段");
} // only room between the ka and the don hints (the row lays it out)

// The wheel and the panel are redrawn only while something changes: anything the engine tells this movie
// (Wd.changes()), the screen's own state, an input (wake()), then SETTLE frames more for their eases to come to rest.
// Still, they cost nothing (a song select tick was mostly these two, every frame).
var SETTLE = 90;
var awakeUntil = SETTLE;
var lastSig = "";

var wakes = 0;               // inputs so far: details() redraws after each

function wake() {
    awakeUntil = frame + SETTLE;
    wakes++;
}

function stateSig() {
    return Wd.changes() + "|" + mode + "|" + choice + "|" + picks[0] + "|" + picks[1] + "|" + locked[0] + "|" + locked[1]
        + "|" + lastPick + "|" + course + "|" + optOpen[0] + "|" + optOpen[1] + "|" + wheelShift + "|" + joining + "|" + started
        + "|" + look + "|" + stageWidth + "|" + ui + "|" + inward + "|" + Math.min(introAt, INTRO * 2)
        + "|" + (opened != undefined) + "|" + (pending != undefined);
}

this.onEnterFrame = function() {
    frame++;
    tapOpened();
    flingTick();
    if (joining >= 0) {
        introAt = Math.max(0, introAt - LEAVE_STEP);
        if (introAt == 0 && !joinAsked) {
            joinAsked = true;
            // Refused (not home, a song starting): the wheel comes back out.
            if (!Wd.request("select.join", joining + 1)) {
                joining = -1;
                joinAsked = false;
            }
        }
    } else {
        introAt = Math.min(introAt + 1, Math.max(frame, introAt));
    }
    readStage();
    placePanel();
    // The breadcrumb's folder names end before the bell (at x 960 from the right edge; both grow with the interface
    // size, the breadcrumb from the left edge): its box narrows, long names end in "…" (_width: the box, not the text).
    self.crumb.genre._width = Math.min(560, Math.max(120, stageWidth / ui - 388 - self.crumb.genre._x));
    if (!courseTold) {
        courseTold = DAN || Wd.request("select.course", COURSES[course]);
    }
    var count = Wd.get("rows.count");
    if (pending != undefined && count != undefined && count != pending.count) {
        shift(pending, count);
        var then = pending.then;
        pending = undefined;
        if (then != undefined) {
            // The close kept the cursor on the row that asked to open (its index moved with the closed rows).
            var row = Wd.get("selected.row");
            pending = {row: row, open: true, count: count, until: frame + 10};
            Wd.request("row.open", row);
        }
    } else if (pending != undefined && frame > pending.until) {
        pending = undefined;     // refused (a choice folder takes over, or nothing to open)
    }
    var cur = Wd.get("selected.row");
    if (cur != undefined) {
        var first = Math.max(0, cur - WINDOW);
        if (first != windowFirst || Wd.get("row.kind", cur) == undefined) {
            windowFirst = first;
            Wd.request("rows.window", first, WINDOW * 2);
        }
    }
    if (mode == "course" && Wd.get("selected.kind") != "song" || mode == "confirm" && Wd.get("selected.kind") != "course") {
        mode = "browse";
    }
    if (!started && Wd.get("select.timeLeft") == 0) {
        pickForThePlayer();
    }
    drum();
    var sig = stateSig();
    if (sig != lastSig) {
        lastSig = sig;
        wake();
    }
    if (frame <= awakeUntil) {
        layout();
        details();
    }
    hints();
    var left = Wd.get("select.timeLeft");
    setText(self.timer, left == undefined ? "" : "" + left);
    self.timer._alpha = left != undefined && left <= 10 ? 70 + 30 * Math.sin(frame / 5) : 100;
};

detail._alpha = 0;
this.back._alpha = 0;
this.tool._alpha = 0;
this.opt1._alpha = this.opt2._alpha = 0;
this.opt1._visible = this.opt2._visible = false;
readStage();
drum();
stop();
