// ROK OS taskbar pins. Same file name as Bazzite's so it replaces theirs (Steam, Lutris and the
// Bazzite portal are not pinned: they arrive with the Games pack). Only fills an empty list, so a
// user's own pins are never touched.
const allPanels = panels();
for (let i = 0; i < allPanels.length; ++i) {
    const widgets = allPanels[i].widgets();
    for (let j = 0; j < widgets.length; ++j) {
        const widget = widgets[j];
        if (widget.type !== "org.kde.plasma.icontasks") continue;
        widget.currentConfigGroup = ["General"];
        const current = widget.readConfig("launchers", "");
        if (!current || current.toString().trim() === "") {
            widget.writeConfig("launchers", [
                "preferred://browser",
                "preferred://filemanager",
                "applications:io.github.kolunmi.Bazaar.desktop",
                "applications:systemsettings.desktop"
            ]);
            widget.reloadConfig();
        }
    }
}
