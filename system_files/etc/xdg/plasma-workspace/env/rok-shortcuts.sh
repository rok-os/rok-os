# ROK OS: Ctrl+Alt+Del opens the ROK security screen (Lock, Switch user, Sign out, Change a password,
# Task Manager), as on Windows. Sourced by startplasma before kglobalaccel starts.
# kglobalaccel ignores /etc/xdg/kglobalshortcutsrc for a component that registers its own default
# (ksmserver's "Log Out" = Ctrl+Alt+Del), so the user's file is set once here. The marker is our own
# [services] entry: once it exists the user's later changes are left alone.
rok_ksc="${XDG_CONFIG_HOME:-$HOME/.config}/kglobalshortcutsrc"
if ! grep -q '^\[services\]\[org.rokos.SecurityScreen.desktop\]' "$rok_ksc" 2>/dev/null; then
    kwriteconfig6 --file kglobalshortcutsrc --group ksmserver --key "Log Out" "none,Ctrl+Alt+Del,Show Logout Screen"
    kwriteconfig6 --file kglobalshortcutsrc --group services --group org.rokos.SecurityScreen.desktop --key _launch "Ctrl+Alt+Del"
fi
unset rok_ksc
