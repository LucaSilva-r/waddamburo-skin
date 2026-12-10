// Off in the skin's settings ("comboSigns"): none shown.
this._visible = Wd.setting("comboSigns") != false;
// The sign at every hundredth combo, heard from the provider.
var self = this;
var left = 0; // frames the sign still shows

// Where the sign shows (it is centred at x 249, over the drum): one lane, under the drum and its course (the score is
// above it at 4:3); two lanes, above the top drum and under the bottom one, past each lane's stacked score at 4:3.
function place() {
    var width = Wd.get("stage.width");
    var narrow = width != undefined && width < 1280;
    var two = Wd.get("play.lanes") == 2, bottom = Wd.get("play.lane") == 1;
    self.word._y = !two ? 385 : bottom ? (narrow ? 449 : 342) : narrow ? 74 : 168;
}
Wd.on("stage.width", place);
Wd.on("play.lanes", place);
Wd.on("play.lane", place);
place();

Wd.on("combo.milestone", function(combo) {
    self.word.text = combo + " combo";
    left = 90;
});
this.onEnterFrame = function() {
    if (left > 0 && --left == 0) self.word.text = "";
};

stop();
