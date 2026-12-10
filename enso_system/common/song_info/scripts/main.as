// The song's progress bar under the title.
var self = this;
Wd.on("song.progress", function(value) {
    self.progress._xscale = value == undefined ? 0 : Math.max(0, Math.min(1, value)) * 100;
});
// The title (centred on y 40, level with the name plate and pause button; it and the plate grow with ui.scale from the
// top corners) ends at the right (x 1240) and starts no further left than the plate's end and a gap: 421 on the stage
// (pause 40 + 11, the board with its course badge 306, from x 40; then 24). One line, cut with "…" when longer
// (movie.json "fit": "ellipsis"). A script's _width keeps the box's right edge (the text is right-aligned).
function fit() {
    var width = Wd.get("stage.width"), ui = Wd.get("ui.scale");
    self.title._width = Math.min(600, (width == undefined ? 1280 : width) / (ui == undefined ? 1 : ui) - 40 - 421);
}
Wd.on("stage.width", fit);
Wd.on("ui.scale", fit);
fit();
stop();
