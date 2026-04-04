#include <QGuiApplication>
#include <QQmlApplicationEngine>

#include "networkmanager.h"

int main(int argc, char *argv[])
{
    QGuiApplication app(argc, argv);

    // 注册 C++ 类型，供 QML 调用网络请求。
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
