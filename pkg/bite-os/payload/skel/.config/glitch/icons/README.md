# icons

glitch-fetch picks one of these at random every time a terminal opens.

The prefix decides the layout:

- `sq_*` square, uses `templates/centered.jsonc`
- `wd_*` wide, uses `templates/side-by-side.jsonc`
- `tl_*` tall, uses `templates/vertical.jsonc`

e.g. `sq_skull.png`, `wd_neon_grid.png`, `tl_tower.png`

It goes by the filename instead of checking the image size because running `identify` on every terminal launch was noticeably slower.
