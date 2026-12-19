import os

app = os.path.abspath("MacRuler.app")
files = [app]
symlinks = {"Applications": "/Applications"}
icon = os.path.join(app, "Contents/Resources/MacRuler.icns")
background = os.path.abspath("background.tiff")
window_rect = ((180, 150), (660, 400))
icon_size = 112
text_size = 14
icon_locations = {"MacRuler.app": (166, 182), "Applications": (494, 182)}
show_status_bar = False
show_toolbar = False
show_pathbar = False
show_sidebar = False
format = "UDZO"
