#!/bin/zsh
/bin/zsh -ilc 'cd -- "$1" && exec python3 Tools/ContentStudio/studio.py' magicpaper-studio "${0:A:h}"
panel_status=$?
if (( panel_status != 0 )) && [[ -t 0 ]]; then
  read -r 'ack?Panel açılamadı. Kapatmadan önce yukarıdaki hatayı kontrol et. Enter ile çık.'
fi
exit "$panel_status"
