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
    void dataReady(const QJsonArray &data);
    void requestError(const QString &errorMsg);

public slots:
    void requestData(double lat, double lon);  // 改成传入经纬度

private slots:
    void onReplyFinished(QNetworkReply *reply);

private:
    QNetworkAccessManager *m_nam;
};

#endif // NETWORKMANAGER_H
