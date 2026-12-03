// Quorzant Linux: paneles y widgets de escritorio (se aplica una vez por usuario).
// Se ejecuta con org.kde.PlasmaShell.evaluateScript desde /usr/libexec/quorzant-look.

// Quitar los paneles por defecto
var ps = panels();
for (var i = 0; i < ps.length; i++) {
    ps[i].remove();
}

// Barra superior: flotante, fina, translucida (escritorios | reloj | bandeja)
var top = new Panel;
top.location = 'top';
top.height = 32;
top.floating = true;
top.opacity = 'translucent';
top.addWidget('org.kde.plasma.pager');
top.addWidget('org.kde.plasma.panelspacer');
top.addWidget('org.kde.plasma.digitalclock');
top.addWidget('org.kde.plasma.panelspacer');
top.addWidget('org.kde.plasma.systemtray');
top.addWidget('luisbocanegra.panel.colorizer');

// Dock: flotante, centrado, ajustado a su contenido (sin reloj ni bandeja)
var dock = new Panel;
dock.location = 'bottom';
dock.floating = true;
dock.alignment = 'center';
dock.lengthMode = 'fit';
dock.opacity = 'translucent';
dock.height = 56;
dock.addWidget('org.kde.plasma.kickerdash');
var tasks = dock.addWidget('org.kde.plasma.icontasks');
tasks.currentConfigGroup = ['General'];
tasks.writeConfig('launchers', 'applications:org.kde.konsole.desktop,preferred://filemanager,preferred://browser,applications:org.kde.discover.desktop,applications:systemsettings.desktop');

// Widgets de escritorio: reloj grande, musica, CPU y memoria
var desk = desktopForScreen(0);
var clock = desk.addWidget('org.kde.plasma.digitalclock', 70, 90, 560, 240);
clock.currentConfigGroup = ['Appearance'];
clock.writeConfig('autoFontAndSize', false);
clock.writeConfig('fontSize', 110);
clock.writeConfig('showDate', true);
desk.addWidget('org.kde.plasma.mediacontroller', 70, 360, 380, 140);
desk.addWidget('org.kde.plasma.systemmonitor.cpu', 70, 520, 190, 140);
desk.addWidget('org.kde.plasma.systemmonitor.memory', 270, 520, 190, 140);
