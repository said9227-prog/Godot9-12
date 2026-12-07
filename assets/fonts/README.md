# Fonts

The HUD is Arabic-first. Godot's bundled default font has limited Arabic coverage,
so for release place a licensed Arabic-capable font here:

    assets/fonts/NotoSansArabic-Regular.ttf
    assets/fonts/NotoSansArabic-Bold.ttf

Then create a `Theme` resource that sets these as the default font (and the bold
variant for headings) and assign it to the root Control of
`scenes/main_menu.tscn` and `scenes/hud.tscn`.

Without this step the interface still works and the Arabic strings are correct,
but glyph coverage depends on the bundled fallback font.
