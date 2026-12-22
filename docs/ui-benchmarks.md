# UI benchmarks

Checked for version 0.5.0 on 320, 360, 390 and 820 px wide screens and in landscape. Check them again for every change to a screen.

| # | Benchmark | Status | How |
| --- | --- | --- | --- |
| 1 | Fewer alignment lines | Met | Content starts 20 px from the edge on every screen; names in the crease table are indented for the striker's bat |
| 2 | Meta tags and preview image | Partly | Web title, description, theme colour and icons are set. No wide preview image: the web build is only for testing |
| 3 | 24 fps or more | Met by design | No blur and no shadows; only transforms and opacity move. Not measured on a phone |
| 4 | All shades the same hue | Met | Every neutral is a tint of the scoreboard navy (`AppColors`) |
| 5 | Buttons on one line | Met | Key labels scale down instead of wrapping |
| 6 | Eased gradients | Does not apply | There are no gradients |
| 7 | Slashed zeros in code | Does not apply | No codes are shown |
| 8 | Fade overlaps as a group | Met | Four, Six and Out fade as one piece |
| 9 | Highlights stick out | Met | Solid chips, a bar under the current tab, a bat beside the striker |
| 10 | Use the design system | Met | Colours come from `AppColors`, radii from `AppRadius`; chart colours are in `charts.dart` |
| 11 | Keep the focus ring | Partly | Fields get a 2 px ring; buttons use Flutter's focus tint |
| 12 | Nothing scrolls sideways | Met | Only the tabs, a long over and the run-out fielder list do |
| 13 | No thin small text | Met | 13 px or more; `app_test.dart` checks 4.5:1 contrast for every colour pair |
| 14 | Urgency in words | Met | Live, Free hit, Super over, and what is needed to win |
| 15 | Full screens in svh | Does not apply | Native layout with safe areas |
| 16 | Tint shadows | Does not apply | There are no shadows |
| 17 | Hang the quote marks | Does not apply | There are no quotes |
