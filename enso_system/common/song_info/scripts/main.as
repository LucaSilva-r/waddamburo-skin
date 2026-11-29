// The song's progress bar (shown with two players, movie.json "show"): the first lane's progress.
var self = this;
Wd.on("play.progress", function(value) {
    self.progress._xscale = value == undefined ? 0 : Math.max(0, Math.min(1, value)) * 100;
}, 1);
stop();
