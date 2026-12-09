// Off in the skin's settings ("popups"): none shown.
this._visible = Wd.setting("popups") != false;
// The sign at every hundredth combo, heard from the provider.
var self = this;
var left = 0; // frames the sign still shows

Wd.on("combo.milestone", function(combo) {
    self.word.text = combo + " combo";
    left = 90;
});
this.onEnterFrame = function() {
    if (left > 0 && --left == 0) self.word.text = "";
};

stop();
