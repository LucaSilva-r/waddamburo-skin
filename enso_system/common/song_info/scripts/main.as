// The roll hits under the lane: drumrolls and balloons together (the title, subtitle and GOOD / OK / BAD are bound
// fields in movie.json). ponytail: one column for the screen; 2P shows the first lane's counts.
var self = this;
var rolls = 0, balloons = 0;

Wd.on("play.rollHits", function(value) { rolls = value == undefined ? 0 : value; self.roll.text = "" + (rolls + balloons); });
Wd.on("play.balloonHits", function(value) { balloons = value == undefined ? 0 : value; self.roll.text = "" + (rolls + balloons); });

stop();
