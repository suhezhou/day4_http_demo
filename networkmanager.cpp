#include "networkmanager.h"
#include <QNetworkRequest>
#include <QJsonDocument>
#include <QJsonObject>
#include <QUrlQuery>

NetworkManager::NetworkManager(QObject *parent)
    : QObject{parent}
{
    m_nam = new QNetworkAccessManager(this);
    connect(m_nam, &QNetworkAccessManager::finished,
            this, &NetworkManager::onReplyFinished);
}

void NetworkManager::requestData(double lat, double lon)
{
    QUrl url("https://api.open-meteo.com/v1/forecast");
    QUrlQuery query;
    query.addQueryItem("latitude", QString::number(lat));
    query.addQueryItem("longitude", QString::number(lon));
    query.addQueryItem("current_weather", "true");
    query.addQueryItem("timezone", "Asia/Shanghai");
    url.setQuery(query);

    QNetworkRequest request(url);
    m_nam->get(request);
}

void NetworkManager::onReplyFinished(QNetworkReply *reply)
{
    if (reply->error() != QNetworkReply::NoError) {
        emit requestError("网络错误：" + reply->errorString());
        reply->deleteLater();
        return;
    }

    QByteArray data = reply->readAll();
    reply->deleteLater();

    QJsonDocument doc = QJsonDocument::fromJson(data);
    if (!doc.isObject()) {
        emit requestError("JSON 解析失败");
        return;
    }

    QJsonObject root = doc.object();
    QJsonObject weather = root["current_weather"].toObject();

    int code = weather["weathercode"].toInt();
    QString status;

    if (code == 0)
        status = "晴天";
    else if (code >= 1 && code <= 3)
        status = "多云/阴天";
    else if (code == 45 || code == 48)
        status = "雾";
    else if (code >= 51 && code <= 67)
        status = "下雨";
    else if (code >= 70 && code <= 79)
        status = "下雪";
    else if (code >= 80 && code <= 82)
        status = "阵雨";
    else
        status = "未知天气";

    QJsonObject obj;
    obj["temp"] = weather["temperature"];
    obj["wind"] = weather["windspeed"];
    obj["time"] = weather["time"];
    obj["status"] = status;

    QJsonArray arr;
    arr.append(obj);
    emit dataReady(arr);
}
