// The board. Score and combo are read from the provider.
var self = this;
// 1234567 as "1,234,567".
function grouped(n) {
    var s = "" + n;
    var out = "";
    while (s.length > 3) {
        out = "," + s.substr(s.length - 3) + out;
        s = s.substr(0, s.length - 3);
    }
    return s + out;
}

Wd.on("play.score", function(score) {
    self.score.text = score == undefined ? "" : grouped(score);
});
// The drum lights up where it was struck: side is left or right, part is don (the face) or ka (the rim).
Wd.on("drum.hit", function(side, part) {
    // Frames count from 1 in a script: 2 is the first lit frame (1 is the rest, which stops).
    self[part + "_" + side].gotoAndPlay(2);
});
Wd.on("play.combo", function(combo) {
    // (undefined >= 10 is true in ActionScript 2: asked for outright.)
    self.combo.text = combo != undefined && combo >= 10 ? "" + combo : "";
    self.comboLabel.text = self.combo.text == "" ? "" : "combo";
});

// The course top left, the song's progress under the score and the drum (in the genre's colour).
var COURSE_EN = { easy: "Easy", normal: "Normal", hard: "Hard", oni: "Oni", ura: "Ura" };
var COURSE_GLYPH = { easy: "易", normal: "普", hard: "難", oni: "鬼", ura: "裏" };
var COURSE_RGB = { easy: [240, 138, 42], normal: [124, 191, 58], hard: [74, 143, 214], oni: [224, 54, 122], ura: [138, 82, 217] };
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
// (Not named course: the timeline's text field has that name.)
var shownCourse = undefined, stars = undefined;

function tint(clip, rgb) {
    clip.transform.colorTransform = new flash.geom.ColorTransform(rgb[0] / 255, rgb[1] / 255, rgb[2] / 255, 1, 0, 0, 0, 0);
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

Wd.on("play.course", function(value) { shownCourse = value; showCourse(); });
Wd.on("play.level", function(value) { stars = value; showCourse(); });
Wd.on("play.progress", function(value) {
    self.progress._xscale = value == undefined ? 0 : Math.max(0, Math.min(1, value)) * 100;
});
Wd.on("song.genre", function(genre) {
    var name = genre == undefined ? "" : ("" + genre).toLowerCase();
    var rgb = [243, 235, 232];
    for (var i = 0; i < GENRES.length; i++)
        for (var w = 0; w < GENRES[i].words.length; w++)
            if (name.indexOf(GENRES[i].words[w]) >= 0) rgb = GENRES[i].rgb;
    tint(self.progress, rgb);
});
self.progress._xscale = 0;
showCourse();

stop();
