// ROK OS taskbar (ROK Glass, owner 2026-12-15: "as close to Windows as possible, more futuristic").
// Replaces Plasma's default panel template (plasma-desktop), see build_files/25-desktop.sh.
//   [Start][pinned + open apps .......................] [weather][tray][clock][show desktop]
// A glass bar across the bottom edge (owner 2026-12-16, after trying centred and compact: Start on
// the left like Windows 10; a compact bar looked odd under maximised windows). The open apps take the
// free width. It sits on the screen edge like Windows; "Floating" stays a choice in Edit Mode.
var panel = new Panel
panel.location = "bottom"
panel.height = 48
// Attached to the bottom edge (owner 2026-12-16: floating is the user's choice, Edit Mode > Floating).
panel.floating = false
// Full width, set explicitly: new panels here default to "fit content".
panel.lengthMode = "fill"

// Restrict horizontal panel to a maximum size of a 21:9 monitor (kept from Plasma's template).
const maximumAspectRatio = 21 / 9;
const geo = screenGeometry(panel.screen);
const maximumWidth = Math.ceil(geo.height * maximumAspectRatio);
if (geo.width > maximumWidth) {
    panel.alignment = "center";
    panel.minimumLength = maximumWidth;
    panel.maximumLength = maximumWidth;
}

// ROK Start (our Start menu, /usr/share/plasma/plasmoids/org.rokos.start): search, Pinned, All apps,
// Recommended, power. KDE's Kickoff stays installed for anyone who prefers it.
panel.addWidget("org.rokos.start")

const tasks = panel.addWidget("org.kde.plasma.icontasks")
tasks.currentConfigGroup = ["General"]
// Takes the free width, so open apps have room and the tray stays at the right.
tasks.writeConfig("fill", true)
tasks.writeConfig("launchers", [
    "preferred://browser",
    "preferred://filemanager",
    "applications:io.github.kolunmi.Bazaar.desktop",
    "applications:systemsettings.desktop"
])

// Weather next to the tray. Our widget (KDE's shows no temperature at exactly 0 °C); the city is set
// by "Welcome to ROK OS" (rok-welcome) or the widget's "Change city…".
panel.addWidget("org.rokos.weather")

// Input method panel only for languages that need one (kept from Plasma's template).
var langIds = ["as", "bn", "bo", "brx", "doi", "gu", "hi", "ja", "kn", "ko", "kok", "ks", "lep", "mai",
               "ml", "mni", "mr", "ne", "or", "pa", "sa", "sat", "sd", "si", "ta", "te", "th", "ur",
               "vi", "zh_CN", "zh_TW"]
if (langIds.indexOf(languageId) != -1) {
    panel.addWidget("org.kde.plasma.kimpanel");
}

panel.addWidget("org.kde.plasma.systemtray")
const clock = panel.addWidget("org.kde.plasma.digitalclock")
clock.currentConfigGroup = ["Appearance"]
clock.writeConfig("showDate", true)
// Time above the date, like Windows.
clock.writeConfig("dateDisplayFormat", 2)
panel.addWidget("org.kde.plasma.showdesktop")
