// The soul gauge, read from the provider: red up to the clear line, gold past it, the soul crest lit when full.
var self = this;
var WIDTH = 776;
var gauge = 0;
var line = undefined;

function show() {
    var split = line == undefined ? 1 : line;
    self.bar._xscale = Math.min(gauge, split) * 100;
    self.over._x = 252 + split * WIDTH;
    self.over._xscale = Math.max(0, gauge - split) * 100;
    self.soulOn._visible = gauge >= 1;
    self.soulOff._visible = gauge < 1;
}

Wd.on("play.gauge", function(value) {
    gauge = value == undefined ? 0 : value;
    show();
});
Wd.on("play.gaugeClearLine", function(value) {
    line = value;
    self.mark._visible = value != undefined;
    if (value != undefined) self.mark._x = 252 + value * WIDTH;
    show();
});
show();

stop();
