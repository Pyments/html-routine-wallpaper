// rotina-live-qt: exibe rotina.html ao vivo como papel de parede, usando Qt WebEngine (Chromium)
// numa superfície da camada "background" do Wayland (layer-shell-qt), uma por monitor.
//
// Uso: rotina-live-qt [caminho/do/rotina.html]
//   ROTINA_HASH=...  modo do HTML. Padrão: wide-live-fps15 (ondas a 15 passos/s, ~8% CPU).
//                    wide-live = ondas só mudam a cada minuto (~0%); wide-live-smooth = animação
//                    CSS na taxa do monitor (~22% a 165 Hz). Medido numa RTX 4060 com 2 monitores.
#include <QDir>
#include <QFileInfo>
#include <QFile>
#include <QFileSystemWatcher>
#include <QGuiApplication>
#include <QQmlApplicationEngine>
#include <QQmlContext>
#include <QScreen>
#include <QTimer>
#include <QUrl>
#include <QUrlQuery>
#include <QtWebEngineQuick/qtwebenginequickglobal.h>

// Uma janela por monitor. As propriedades LayerShell.Window.* são aplicadas antes de a
// superfície Wayland ser criada, por isso a configuração fica no QML.
static const char *QML = R"QML(
import QtQuick
import QtQml
import QtWebEngine
import org.kde.layershell as LayerShell

Instantiator {
    model: screens                 // lista de QScreen* vinda do C++
    delegate: Window {
        required property var modelData
        width: modelData.size.width     // o compositor ajusta pela ancoragem; isto é só o tamanho inicial
        height: modelData.size.height
        color: "#0d0d14"
        visible: true

        LayerShell.Window.scope: "rotina-wallpaper"
        LayerShell.Window.layer: LayerShell.Window.LayerBackground
        LayerShell.Window.anchors: LayerShell.Window.AnchorTop | LayerShell.Window.AnchorBottom
                                 | LayerShell.Window.AnchorLeft | LayerShell.Window.AnchorRight
        LayerShell.Window.exclusionZone: -1
        LayerShell.Window.keyboardInteractivity: LayerShell.Window.KeyboardInteractivityNone
        LayerShell.Window.wantsToBeOnActiveScreen: false
        LayerShell.Window.screen: modelData

        WebEngineView {
            anchors.fill: parent
            url: pageUrl
            enabled: false                 // não recebe mouse/teclado
            backgroundColor: "#0d0d14"
            settings.webGLEnabled: false
            settings.pluginsEnabled: false
            settings.showScrollBars: false
            settings.localContentCanAccessRemoteUrls: false
        }
    }
}
)QML";

int main(int argc, char **argv)
{
    qputenv("QT_QPA_PLATFORM", "wayland");                   // layer-shell só existe em Wayland nativo
    qputenv("QT_WAYLAND_SHELL_INTEGRATION", "layer-shell");  // nenhuma janela vira xdg-toplevel

    // NVIDIA com modeset: o Qt desliga o GBM por padrão e cada quadro do Chromium passa pela CPU.
    // Forçando o GBM, as texturas são compartilhadas direto na GPU (CPU cai ~40% na animação).
    // Para desativar: QTWEBENGINE_FORCE_USE_GBM=0.
    if (!qEnvironmentVariableIsSet("QTWEBENGINE_FORCE_USE_GBM")) {
        QFile modeset(QStringLiteral("/sys/module/nvidia_drm/parameters/modeset"));
        if (modeset.open(QIODevice::ReadOnly) && modeset.readAll().trimmed() == "Y")
            qputenv("QTWEBENGINE_FORCE_USE_GBM", "1");
    }

    // Num papel de parede o Chromium quase não roda o coletor de lixo por conta própria (o GC é
    // agendado no tempo ocioso entre quadros), e a memória crescia sem limite (~17 GB em 5 h).
    // Expõe gc() para a página coletar a cada minuto. Mantém flags que o usuário já tenha definido.
    QByteArray flags = qgetenv("QTWEBENGINE_CHROMIUM_FLAGS");
    if (!flags.contains("--js-flags"))
        flags += " --js-flags=--expose-gc";
    qputenv("QTWEBENGINE_CHROMIUM_FLAGS", flags.trimmed());

    QtWebEngineQuick::initialize();
    QGuiApplication app(argc, argv);
    app.setApplicationName(QStringLiteral("rotina-live-qt"));
    app.setQuitOnLastWindowClosed(false); // continua vivo mesmo sem monitores

    const QString html = QFileInfo(argc > 1 ? QString::fromLocal8Bit(argv[1])
                                            : QDir::homePath() + "/.local/share/rotina/rotina.html")
                             .absoluteFilePath();
    const QString hash = qEnvironmentVariable("ROTINA_HASH", QStringLiteral("wide-live-fps15"));
    int version = 0;
    auto pageUrl = [&] {
        QUrl u = QUrl::fromLocalFile(html);
        QUrlQuery q;
        q.addQueryItem(QStringLiteral("v"), QString::number(version)); // muda a URL => recarrega
        u.setQuery(q);
        u.setFragment(hash);
        return u;
    };

    QQmlApplicationEngine engine;
    engine.rootContext()->setContextProperty(QStringLiteral("pageUrl"), pageUrl());

    // Qt.application.screens entrega QQuickScreenInfo, que não serve para escolher o monitor;
    // passamos os QScreen* reais e atualizamos a lista quando um monitor entra ou sai.
    auto publishScreens = [&] {
        QList<QObject *> list;
        for (QScreen *sc : app.screens())
            list << sc;
        engine.rootContext()->setContextProperty(QStringLiteral("screens"), QVariant::fromValue(list));
    };
    publishScreens();
    QTimer screensChanged;
    screensChanged.setSingleShot(true);
    screensChanged.setInterval(500);
    QObject::connect(&screensChanged, &QTimer::timeout, publishScreens);
    QObject::connect(&app, &QGuiApplication::screenAdded, &screensChanged, qOverload<>(&QTimer::start));
    QObject::connect(&app, &QGuiApplication::screenRemoved, &screensChanged, qOverload<>(&QTimer::start));
    engine.loadData(QML);
    if (engine.rootObjects().isEmpty())
        return 1;

    // Recarrega quando o HTML muda (editores costumam substituir o arquivo: re-adiciona o caminho).
    QFileSystemWatcher watcher({html});
    QTimer debounce;
    debounce.setSingleShot(true);
    debounce.setInterval(300);
    QObject::connect(&watcher, &QFileSystemWatcher::fileChanged, &debounce, qOverload<>(&QTimer::start));
    QObject::connect(&debounce, &QTimer::timeout, [&] {
        if (!watcher.files().contains(html) && QFileInfo::exists(html))
            watcher.addPath(html);
        ++version;
        engine.rootContext()->setContextProperty(QStringLiteral("pageUrl"), pageUrl());
    });

    return app.exec();
}
