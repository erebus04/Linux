// Layout "COSMIC-Stil" – für 5120x1440 (32:9)
// Leiste oben mit Arbeitsflächen links, Uhr mittig, Tray rechts; Dock unten mittig, weicht Fenstern aus.
// Anwenden: scripts/apply-layout.sh cosmic
// START_ICON wird auf MikOS durch das MikOS-Logo ersetzt (apply-layout.sh).

// Icon des Startknopfs
var START_ICON = "view-app-grid-symbolic";

panels().forEach(function (p) { p.remove(); });

var top = new Panel;
top.location = "top";
top.height = 34;
top.hiding = "none";
top.floating = true;

top.addWidget("org.kde.plasma.pager");
top.addWidget("org.kde.plasma.panelspacer");

var clock = top.addWidget("org.kde.plasma.digitalclock");
clock.currentConfigGroup = ["Appearance"];
clock.writeConfig("showDate", "true");

top.addWidget("org.kde.plasma.panelspacer");
top.addWidget("org.kde.plasma.systemtray");

var dock = new Panel;
dock.location = "bottom";
dock.height = 60;
dock.lengthMode = "fit";
dock.alignment = "center";
dock.hiding = "dodgewindows";
dock.floating = true;

var menu = dock.addWidget("org.kde.plasma.kickerdash");
menu.currentConfigGroup = ["General"];
menu.writeConfig("icon", START_ICON);

dock.addWidget("org.kde.plasma.marginsseparator");

var tasks = dock.addWidget("org.kde.plasma.icontasks");
tasks.currentConfigGroup = ["General"];
tasks.writeConfig("launchers", "preferred://filemanager,preferred://browser,applications:org.kde.konsole.desktop,applications:systemsettings.desktop");
