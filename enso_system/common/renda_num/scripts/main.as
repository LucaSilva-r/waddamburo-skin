// The drumroll's count in a disc above the target (where a balloon's count shows). Read from the provider.
var self = this;

// No value while no roll is under way.
Wd.on("play.roll", function(hits) {
    self.count.text = hits > 0 ? "" + hits : "";
    self.disc._visible = hits > 0;
});
self.disc._visible = false;

stop();
