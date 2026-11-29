// The points just scored under the score, heard from the provider: held most of a second, then fading as they rise.
var self = this;
var TOP = 300; // where the popup starts: under the score, rising toward it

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
