// The song's title and subtitle top right, and this play's GOOD / OK / BAD and roll hits under the lane.
// ponytail: one column for the screen; 2P shows the first lane's counts.
var self = this;
var rolls = 0, balloons = 0;

Wd.on("song.title", function(title) {
    self.title.text = title == undefined ? "" : title;
});
Wd.on("song.subtitle", function(subtitle) {
    self.subtitle.text = subtitle == undefined ? "" : subtitle;
});
Wd.on("play.good", function(value) { self.good.text = value == undefined ? "0" : "" + value; });
Wd.on("play.ok", function(value) { self.ok.text = value == undefined ? "0" : "" + value; });
Wd.on("play.bad", function(value) { self.bad.text = value == undefined ? "0" : "" + value; });
Wd.on("play.rollHits", function(value) { rolls = value == undefined ? 0 : value; self.roll.text = "" + (rolls + balloons); });
Wd.on("play.balloonHits", function(value) { balloons = value == undefined ? 0 : value; self.roll.text = "" + (rolls + balloons); });

stop();
