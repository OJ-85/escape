# Photo mode

Opened from the pause menu. The game stays paused, and the player frames what was on the screen.

- `PhotoScreen` is the screen, with a camera of its own. Closing it makes the player's camera current again and shows the figure, whatever was chosen.
- `PhotoView` holds zoom, tilt and position. It never leaves what was on the screen at the pause: sight, light and weather are only prepared for that part, and it must not be a way to look around corners. So it only goes closer, and a tilt goes closer by itself.
- `PhotoLook` and `photo.gdshader` lay the look, the light, the dark edges and the frame over the picture. A new look is one line in `PhotoLook.LOOKS` and a text `photo.look.<name>`.
- `PhotoAlbum` saves: into `Escape` in the system's folder for pictures, or `user://photos` if that fails. In the browser, `window.escapePicture` in `tools/web/shell.html` downloads it, or shows it on the page to be saved by hand.
- Controls: the right stick or the movement keys move, the triggers, the wheel or two buttons zoom, and dragging moves too. `interact` takes the picture and `use_tool` puts the panel away.
- Numbers: `content/tuning/photo.json`. Sandbox: `game/photo/sandbox/photo.tscn`.
