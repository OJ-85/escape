# Menus and controls

![Backpack and controls, previous on the left and current on the right](../../tools/artpaint/interface.jpg)

The theme keeps its original type and content margins. UiSkin draws the nine patches once using fixed local seeds. Pressed slots have a cut edge and two studs. Tape stays in the corners of panels. On a focused row, the first few pixels carry the diagonal stripe so that it stays out of long lines of text. High contrast switches back to solid styles, bright rims and monochrome button pictures.

![Keys, controller buttons and the arrow pointer](../../tools/artpaint/interface_keys.png)

The pictures follow the current binding. Steam Deck uses the Xbox face positions with L1 and R1 shoulders. Choose Steam Deck in Interface when a driver reports Xbox. Automatic selection uses the handheld flag and a Steam or missing controller name. The four rows are Godot controls with sample bindings. The pointer at upper right uses the same texture as the native cursor. These are software checks without physical handheld or controller testing.

![Confirmation opening, focus moving, slider percentage changing and the screen closing](../../tools/artpaint/interface_motion.jpg)

Read across the rows. A confirmation moves six units to the left on its first beat and comes to rest in 140 ms. Focus slides in 90 ms. The number above shows a 100 to 140 percent setting change over 120 ms. The setting and focus change immediately. Opening takes 120 ms by default. Closing gives input back on the same frame and fades the picture for 80 ms. Reduce menu motion in Accessibility skips these effects.

![At 1280 by 800 and 140 percent scale](../../tools/artpaint/interface_large.jpg)

I inspected all 45 UI, handheld and items cases with a 1280 by 800 viewport and 140 percent scale. The opening copy ran past the right edge and the calibration button fell below the screen. The text now wraps and the calibration picture shrinks in proportion. The menu scenario tests the bounds of both pages at the same logical dimensions. The list of bindings scrolls, with help and button prompts outside the scrolling area.
