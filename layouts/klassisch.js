// Layout "Klassisch" – für 5120x1440 (32:9)
// Eine Leiste unten über die volle Breite, wie der Plasma-Standard.
// Anwenden: scripts/apply-layout.sh klassisch
// START_ICON wird auf MikOS durch das MikOS-Logo ersetzt (apply-layout.sh).

// Icon des Startknopfs
var START_ICON = "start-here-kde-symbolic";

panels().forEach(function (p) { p.remove(); });

var bar = new Panel;
bar.location = "bottom";
bar.height = 44;
bar.lengthMode = "fill";
bar.hiding = "none";
bar.floating = true;

var menu = bar.addWidget("org.kde.plasma.kickoff");
menu.currentConfigGroup = ["General"];
menu.writeConfig("icon", START_ICON);
bar.addWidget("org.kde.plasma.pager");

var tasks = bar.addWidget("org.kde.plasma.icontasks");
tasks.currentConfigGroup = ["General"];
tasks.writeConfig("launchers", "preferred://filemanager,preferred://browser,applications:org.kde.konsole.desktop,applications:systemsettings.desktop");

bar.addWidget("org.kde.plasma.marginsseparator");
bar.addWidget("org.kde.plasma.systemtray");
bar.addWidget("org.kde.plasma.digitalclock");
bar.addWidget("org.kde.plasma.showdesktop");
