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

void NetworkManager::request7Days(double lat, double lon)
{
    QUrl url("https://api.open-meteo.com/v1/forecast");
    QUrlQuery query;
    query.addQueryItem("latitude", QString::number(lat));
    query.addQueryItem("longitude", QString::number(lon));
    query.addQueryItem("daily", "temperature_2m_max,weathercode");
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
        emit requestError("解析失败");
        return;
    }

    QJsonObject root = doc.object();
    QJsonObject daily = root["daily"].toObject();

    QJsonArray times = daily["time"].toArray();
    QJsonArray temps = daily["temperature_2m_max"].toArray();
    QJsonArray codes = daily["weathercode"].toArray();

    QJsonArray result;
    for (int i = 0; i < 7; ++i) {
        QJsonObject item;
        item["day"] = times[i].toString();
        item["temp"] = temps[i].toDouble();
        item["code"] = codes[i].toInt();
        result.append(item);
    }

    emit dailyDataReady(result);
}
