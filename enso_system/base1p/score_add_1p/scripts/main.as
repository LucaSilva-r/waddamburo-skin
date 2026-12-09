// Off in the skin's settings ("popups"): none shown.
this._visible = Wd.setting("popups") != false;
// The points just scored under the score, heard from the provider: held most of a second, then fading as they rise.
var self = this;
var TOP = 300; // where the popup starts: under the score, rising toward it

// On a stage narrower than 1280 (4:3) the score is stacked by the drum (lane_obi): the points follow it, its right
// edge at the drum's. Under the score, as wide; over it for the top of two lanes (the drum is under the score there).
function place() {
    var width = Wd.get("stage.width");
    var stacked = width != undefined && width < 1280;
    var two = Wd.get("play.lanes") == 2;
    TOP = !stacked ? 300 : !two ? 405 : Wd.get("play.lane") != 1 ? 95 : 398;
    self.word._x = stacked ? 311 : 129;
}
Wd.on("stage.width", place);
Wd.on("play.lanes", place);
Wd.on("play.lane", place);
place();

Wd.on("score.added", function(points) {
    var word = self.word;
    word.text = Wd.format(points, "+{,}");
    word._y = TOP;
    word._alpha = 100;
    word.tween({ _alpha: 100 }, 45, "linear", function() {
        word.tween({ _alpha: 0, _y: TOP - 9 }, 15, "in", function() { word.text = ""; });
    });
});

stop();
