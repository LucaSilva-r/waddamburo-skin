// The points just scored under the score, heard from the provider.
var self = this;
var TOP = 300; // where the popup starts: under the score, rising toward it
var left = 0;  // frames the popup still shows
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

// Each hit's points (they grow with the combo and in Go-Go): held a second, then faded.
Wd.on("score.added", function(points) {
    self.word.text = "+" + grouped(points);
    self.word._y = TOP;
    self.word._alpha = 100;
    left = 60;
});
this.onEnterFrame = function() {
    if (left > 0) {
        --left;
        if (left < 15) {
            self.word._alpha = left / 15 * 100;
            self.word._y -= 0.6;
        }
        if (left == 0) self.word.text = "";
    }
};

stop();
