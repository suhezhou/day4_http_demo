#ifndef NETWORKMANAGER_H
#define NETWORKMANAGER_H

#include <QObject>
#include <QNetworkAccessManager>
#include <QNetworkReply>
#include <QJsonArray>

class NetworkManager : public QObject
{
    Q_OBJECT
public:
    explicit NetworkManager(QObject *parent = nullptr);

signals:
    // 数据准备完成信号，传递 JSON 数组给 QML
    void dataReady(const QJsonArray &data);
    // 错误信号
    void requestError(const QString &errorMsg);

public slots:
    // 发起 GET 请求
    void requestData();

private slots:
    // 请求完成处理
    void onReplyFinished(QNetworkReply *reply);

private:
    // 网络管理核心对象
    QNetworkAccessManager *m_nam;
};

#endif // NETWORKMANAGER_H
