// The song column: title and subtitle, the course with its stars, time played of the chart's length with a bar, and
// this play's GOOD / OK / BAD and roll hits. ponytail: one column for the screen; 2P shows the first lane's counts.
var self = this;
var COURSE_EN = { easy: "Easy", normal: "Normal", hard: "Hard", oni: "Oni", ura: "Ura" };
var COURSE_GLYPH = { easy: "易", normal: "普", hard: "難", oni: "鬼", ura: "裏" };
var COURSE_RGB = { easy: [240, 138, 42], normal: [124, 191, 58], hard: [74, 143, 214], oni: [224, 54, 122], ura: [138, 82, 217] };
// Genre colours as on the song wheel: a word in the genre's name picks one.
var GENRES = [
    { words: ["vocaloid", "ボーカロイド", "ボカロ"], rgb: [47, 181, 172] },
    { words: ["anime", "アニメ"], rgb: [240, 122, 58] },
    { words: ["pop", "ポップ"], rgb: [224, 80, 122] },
    { words: ["child", "kids", "folk", "どうよう", "童謡"], rgb: [74, 155, 224] },
    { words: ["variety", "バラエティ"], rgb: [107, 191, 74] },
    { words: ["classic", "クラシック"], rgb: [176, 138, 90] },
    { words: ["game", "ゲーム"], rgb: [122, 106, 224] },
    { words: ["namco", "ナムコ"], rgb: [217, 166, 46] }
];
// (Not named course or time: the timeline's text fields have those names.)
var shownCourse = undefined, stars = undefined, played = undefined, length = undefined, rolls = 0, balloons = 0;

function tint(clip, rgb) {
    clip.transform.colorTransform = new flash.geom.ColorTransform(rgb[0] / 255, rgb[1] / 255, rgb[2] / 255, 1, 0, 0, 0, 0);
}

function clock(seconds) {
    var s = Math.max(0, Math.floor(seconds));
    var r = s % 60;
    return Math.floor(s / 60) + ":" + (r < 10 ? "0" : "") + r;
}

function showCourse() {
    self.crest._visible = shownCourse != undefined;
    if (shownCourse == undefined) {
        self.course.text = "";
        return;
    }
    self.crest.glyph.text = COURSE_GLYPH[shownCourse];
    tint(self.crest.disc, COURSE_RGB[shownCourse]);
    self.course.text = COURSE_EN[shownCourse] + (stars != undefined ? "  ★" + stars : "");
}

function showTime() {
    self.time.text = played == undefined || length == undefined ? "" : clock(played) + " / " + clock(length);
}

Wd.on("song.title", function(title) {
    self.title.text = title == undefined ? "" : title;
});
Wd.on("song.subtitle", function(subtitle) {
    self.subtitle.text = subtitle == undefined ? "" : subtitle;
});
Wd.on("song.genre", function(genre) {
    var name = genre == undefined ? "" : ("" + genre).toLowerCase();
    var rgb = [243, 235, 232];
    for (var i = 0; i < GENRES.length; i++)
        for (var w = 0; w < GENRES[i].words.length; w++)
            if (name.indexOf(GENRES[i].words[w]) >= 0) rgb = GENRES[i].rgb;
    tint(self.bar, rgb);
});
Wd.on("play.course", function(value) { shownCourse = value; showCourse(); });
Wd.on("play.level", function(value) { stars = value; showCourse(); });
Wd.on("play.time", function(value) { played = value; showTime(); });
Wd.on("play.duration", function(value) { length = value; showTime(); });
Wd.on("play.progress", function(value) {
    self.bar._xscale = value == undefined ? 0 : Math.max(0, Math.min(1, value)) * 100;
});
Wd.on("play.good", function(value) { self.good.text = value == undefined ? "0" : "" + value; });
Wd.on("play.ok", function(value) { self.ok.text = value == undefined ? "0" : "" + value; });
Wd.on("play.bad", function(value) { self.bad.text = value == undefined ? "0" : "" + value; });
Wd.on("play.rollHits", function(value) { rolls = value == undefined ? 0 : value; self.roll.text = "" + (rolls + balloons); });
Wd.on("play.balloonHits", function(value) { balloons = value == undefined ? 0 : value; self.roll.text = "" + (rolls + balloons); });
self.bar._xscale = 0;
showCourse();

stop();
