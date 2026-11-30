#!/bin/zsh
exec /bin/zsh -ilc 'cd -- "$1" && exec python3 Tools/ContentStudio/studio.py' magicpaper-studio "${0:A:h}"
