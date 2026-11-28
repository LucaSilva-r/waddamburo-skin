// A balloon: its head alone, ringed like a balloon; the engine places it, note.length is how far its window runs.
var self = this;

Wd.on("note.length", function(length) {
    if (length == undefined)
        return;
    // ponytail: the window is not drawn (a balloon is its head); note.length is kept for a skin that draws it.
});
// Each hit swells the head, which settles back.
Wd.on("note.hit", function(part) {
    self.head._xscale = 115;
    self.head._yscale = 115;
});
this.onEnterFrame = function() {
    if (self.head._xscale > 100) {
        self.head._xscale = Math.max(100, self.head._xscale - 3);
        self.head._yscale = self.head._xscale;
    }
};

stop();
