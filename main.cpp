#include <QGuiApplication>
#include <QQmlApplicationEngine>

#include "networkmanager.h"

int main(int argc, char *argv[])
{
    QGuiApplication app(argc, argv);
    QCoreApplication::setOrganizationName("http_demo");
    QCoreApplication::setApplicationName("http_demo");

    qmlRegisterType<NetworkManager>("HttpModule", 1, 0, "NetworkManager");

    QQmlApplicationEngine engine;
    QObject::connect(
        &engine,
        &QQmlApplicationEngine::objectCreationFailed,
        &app,
        []() { QCoreApplication::exit(-1); },
        Qt::QueuedConnection);
    engine.loadFromModule("http_demo", "Main");

    return app.exec();
}
