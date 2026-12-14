## 0.1.0

* First release.
* `RtlRadar` debug overlay: highlights RTL problems on the live screen, shows the source `file:line`, a copyable fix, a "flip direction" button and a console report.
* `RtlRadarController` to drive the overlay from code.
* `RtlScanner` for widget tests and CI.
* 8 built-in rules: directional insets, alignment, borders, `Positioned`, `TextAlign`, non-mirroring arrow icons, bidi text and hard-coded directions.
* `BidiAnalyzer` and `BidiFix` for bidirectional text.
