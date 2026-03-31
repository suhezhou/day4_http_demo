#include "networkmanager.h"
#include <QNetworkRequest>
#include <QJsonDocument>
#include <QJsonObject>

NetworkManager::NetworkManager(QObject *parent)
    : QObject{parent}
{
    m_nam = new QNetworkAccessManager(this);
    connect(m_nam, &QNetworkAccessManager::finished,
            this, &NetworkManager::onReplyFinished);
}

void NetworkManager::requestData()
{
    // 长沙经纬度
    QUrl url("https://api.open-meteo.com/v1/forecast?latitude=28.1941&longitude=112.9798&current_weather=true&timezone=Asia/Shanghai");
    QNetworkRequest request(url);
    m_nam->get(request);
}

void NetworkManager::onReplyFinished(QNetworkReply *reply)
{
    // 网络错误
    if (reply->error() != QNetworkReply::NoError) {
        emit requestError("网络错误：" + reply->errorString());
        reply->deleteLater();
        return;
    }

    // 读取数据
    QByteArray jsonData = reply->readAll();
    reply->deleteLater();

    // 解析 JSON
    QJsonDocument doc = QJsonDocument::fromJson(jsonData);
    if (!doc.isObject()) {
        emit requestError("JSON 解析失败");
        return;
    }

    // 取出数据
    QJsonObject root = doc.object();
    QJsonObject weather = root["current_weather"].toObject();

    // 天气代码 => 中文天气
    int code = weather["weathercode"].toInt();
    QString status;

    if (code == 0) status = "晴天";
    else if (code >=1 && code <=3) status = "多云/阴天";
    else if (code ==45 || code ==48) status = "雾";
    else if (code >=51 && code <=67) status = "下雨";
    else if (code >=70 && code <=79) status = "下雪";
    else if (code >=80 && code <=82) status = "阵雨";
    else status = "未知";

    // 组装数据
    QJsonObject result;
    result["temperature"] = weather["temperature"];
    result["windspeed"] = weather["windspeed"];
    result["time"] = weather["time"];
    result["status"] = status;

    // 发送给 QML
    QJsonArray arr;
    arr.append(result);
    emit dataReady(arr);
}
