// Layout "Deepin-Stil" – für 5120x1440 (32:9)
// Ein einziges schwebendes Dock unten mittig: Starter, Programme, Tray und Uhr.
// Anwenden: scripts/apply-layout.sh deepin

panels().forEach(function (p) { p.remove(); });

var dock = new Panel;
dock.location = "bottom";
dock.height = 60;
dock.lengthMode = "fit";
dock.alignment = "center";
dock.hiding = "dodgewindows";
dock.floating = true;

var menu = dock.addWidget("org.kde.plasma.kickerdash");
menu.currentConfigGroup = ["General"];
menu.writeConfig("icon", "view-app-grid-symbolic");

dock.addWidget("org.kde.plasma.marginsseparator");

var tasks = dock.addWidget("org.kde.plasma.icontasks");
tasks.currentConfigGroup = ["General"];
tasks.writeConfig("launchers", "preferred://filemanager,preferred://browser,applications:org.kde.konsole.desktop,applications:systemsettings.desktop");

dock.addWidget("org.kde.plasma.marginsseparator");
dock.addWidget("org.kde.plasma.systemtray");

var clock = dock.addWidget("org.kde.plasma.digitalclock");
clock.currentConfigGroup = ["Appearance"];
clock.writeConfig("showDate", "true");

dock.addWidget("org.kde.plasma.showdesktop");
