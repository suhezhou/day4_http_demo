#include "networkmanager.h"

#include <QEventLoop>
#include <QJsonDocument>
#include <QJsonObject>
#include <QNetworkAccessManager>
#include <QNetworkReply>
#include <QNetworkRequest>
#include <QPointer>
#include <QUrlQuery>

namespace {

constexpr int kForecastDays = 7;

} // namespace

WeatherWorker::WeatherWorker(QObject *parent)
    : QObject(parent)
{
}

void WeatherWorker::requestWeatherForCity(const QString &cityName)
{
    const QString trimmedCityName = cityName.trimmed();
    if (trimmedCityName.isEmpty()) {
        emit requestFailed(QStringLiteral("请输入城市名称。"));
        return;
    }

    QUrl geoUrl(QStringLiteral("https://geocoding-api.open-meteo.com/v1/search"));
    QUrlQuery geoQuery;
    geoQuery.addQueryItem(QStringLiteral("name"), trimmedCityName);
    geoQuery.addQueryItem(QStringLiteral("count"), QStringLiteral("1"));
    geoQuery.addQueryItem(QStringLiteral("language"), QStringLiteral("zh"));
    geoQuery.addQueryItem(QStringLiteral("format"), QStringLiteral("json"));
    geoUrl.setQuery(geoQuery);

    QString errorMessage;
    const QVariantMap geoResponse = requestJsonObject(geoUrl, errorMessage);
    if (!errorMessage.isEmpty()) {
        emit requestFailed(errorMessage);
        return;
    }

    const QVariantList geoResults = geoResponse.value(QStringLiteral("results")).toList();
    if (geoResults.isEmpty()) {
        emit requestFailed(QStringLiteral("未找到该城市，请检查输入是否正确。"));
        return;
    }

    const QVariantMap geoResult = geoResults.first().toMap();
    const double latitude = geoResult.value(QStringLiteral("latitude")).toDouble();
    const double longitude = geoResult.value(QStringLiteral("longitude")).toDouble();

    QUrl forecastUrl(QStringLiteral("https://api.open-meteo.com/v1/forecast"));
    QUrlQuery forecastQuery;
    forecastQuery.addQueryItem(QStringLiteral("latitude"), QString::number(latitude, 'f', 4));
    forecastQuery.addQueryItem(QStringLiteral("longitude"), QString::number(longitude, 'f', 4));
    forecastQuery.addQueryItem(QStringLiteral("current"), QStringLiteral("temperature_2m,relative_humidity_2m,weather_code"));
    forecastQuery.addQueryItem(QStringLiteral("daily"), QStringLiteral("weather_code,temperature_2m_max,temperature_2m_min"));
    forecastQuery.addQueryItem(QStringLiteral("forecast_days"), QString::number(kForecastDays));
    forecastQuery.addQueryItem(QStringLiteral("timezone"), QStringLiteral("Asia/Shanghai"));
    forecastUrl.setQuery(forecastQuery);

    const QVariantMap forecastResponse = requestJsonObject(forecastUrl, errorMessage);
    if (!errorMessage.isEmpty()) {
        emit requestFailed(errorMessage);
        return;
    }

    const QVariantMap weatherData = buildWeatherResult(geoResult, forecastResponse, errorMessage);
    if (!errorMessage.isEmpty()) {
        emit requestFailed(errorMessage);
        return;
    }

    emit weatherReady(weatherData);
}

QVariantMap WeatherWorker::requestJsonObject(const QUrl &url, QString &errorMessage)
{
    QNetworkAccessManager networkAccessManager;
    QNetworkRequest request(url);
    QPointer<QNetworkReply> reply(networkAccessManager.get(request));
    QEventLoop eventLoop;

    connect(reply, &QNetworkReply::finished, &eventLoop, &QEventLoop::quit);
    eventLoop.exec();

    if (!reply) {
        errorMessage = QStringLiteral("网络请求已中断。");
        return {};
    }

    if (reply->error() != QNetworkReply::NoError) {
        errorMessage = QStringLiteral("网络请求失败：%1").arg(reply->errorString());
        reply->deleteLater();
        return {};
    }

    const QJsonDocument document = QJsonDocument::fromJson(reply->readAll());
    reply->deleteLater();
    if (!document.isObject()) {
        errorMessage = QStringLiteral("服务返回的数据无法解析。");
        return {};
    }

    return document.object().toVariantMap();
}

QVariantMap WeatherWorker::buildWeatherResult(const QVariantMap &geoResult, const QVariantMap &forecastResult, QString &errorMessage) const
{
    const QVariantMap current = forecastResult.value(QStringLiteral("current")).toMap();
    const QVariantMap daily = forecastResult.value(QStringLiteral("daily")).toMap();
    const QVariantList dates = daily.value(QStringLiteral("time")).toList();
    const QVariantList weatherCodes = daily.value(QStringLiteral("weather_code")).toList();
    const QVariantList tempMaxList = daily.value(QStringLiteral("temperature_2m_max")).toList();
    const QVariantList tempMinList = daily.value(QStringLiteral("temperature_2m_min")).toList();

    if (current.isEmpty() || dates.isEmpty() || weatherCodes.isEmpty() || tempMaxList.isEmpty() || tempMinList.isEmpty()) {
        errorMessage = QStringLiteral("天气数据不完整，请稍后重试。");
        return {};
    }

    const int dayCount = qMin(qMin(dates.size(), weatherCodes.size()), qMin(qMin(tempMaxList.size(), tempMinList.size()), kForecastDays));
    if (dayCount <= 0) {
        errorMessage = QStringLiteral("未获取到有效天气数据。");
        return {};
    }

    QVariantList dailyForecasts;
    dailyForecasts.reserve(dayCount);
    for (int i = 0; i < dayCount; ++i) {
        const int weatherCode = weatherCodes.at(i).toInt();
        QVariantMap dayItem;
        dayItem.insert(QStringLiteral("date"), dates.at(i));
        dayItem.insert(QStringLiteral("weatherCode"), weatherCode);
        dayItem.insert(QStringLiteral("weatherText"), weatherDescription(weatherCode));
        dayItem.insert(QStringLiteral("tempMax"), tempMaxList.at(i));
        dayItem.insert(QStringLiteral("tempMin"), tempMinList.at(i));
        dailyForecasts.append(dayItem);
    }

    const int currentWeatherCode = current.value(QStringLiteral("weather_code")).toInt();
    QVariantMap result;
    result.insert(QStringLiteral("city"), geoResult.value(QStringLiteral("name")));
    result.insert(QStringLiteral("country"), geoResult.value(QStringLiteral("country")));
    result.insert(QStringLiteral("admin1"), geoResult.value(QStringLiteral("admin1")));
    result.insert(QStringLiteral("latitude"), geoResult.value(QStringLiteral("latitude")));
    result.insert(QStringLiteral("longitude"), geoResult.value(QStringLiteral("longitude")));
    result.insert(QStringLiteral("temperature"), current.value(QStringLiteral("temperature_2m")));
    result.insert(QStringLiteral("humidity"), current.value(QStringLiteral("relative_humidity_2m")));
    result.insert(QStringLiteral("weatherCode"), currentWeatherCode);
    result.insert(QStringLiteral("weatherText"), weatherDescription(currentWeatherCode));
    result.insert(QStringLiteral("daily"), dailyForecasts);

    return result;
}

QString WeatherWorker::weatherDescription(int weatherCode) const
{
    if (weatherCode == 0) {
        return QStringLiteral("晴朗");
    }
    if (weatherCode >= 1 && weatherCode <= 3) {
        return QStringLiteral("多云");
    }
    if (weatherCode == 45 || weatherCode == 48) {
        return QStringLiteral("雾");
    }
    if ((weatherCode >= 51 && weatherCode <= 57) || (weatherCode >= 61 && weatherCode <= 67) || (weatherCode >= 80 && weatherCode <= 82)) {
        return QStringLiteral("降雨");
    }
    if ((weatherCode >= 71 && weatherCode <= 77) || weatherCode == 85 || weatherCode == 86) {
        return QStringLiteral("降雪");
    }
    if (weatherCode >= 95) {
        return QStringLiteral("雷暴");
    }
    return QStringLiteral("未知");
}

NetworkManager::NetworkManager(QObject *parent)
    : QObject(parent)
    , m_worker(new WeatherWorker)
    , m_loading(false)
{
    m_worker->moveToThread(&m_workerThread);
    connect(&m_workerThread, &QThread::finished, m_worker, &QObject::deleteLater);
    connect(this, &NetworkManager::requestWeather, m_worker, &WeatherWorker::requestWeatherForCity, Qt::QueuedConnection);
    connect(m_worker, &WeatherWorker::weatherReady, this, &NetworkManager::handleWeatherReady, Qt::QueuedConnection);
    connect(m_worker, &WeatherWorker::requestFailed, this, &NetworkManager::handleRequestFailed, Qt::QueuedConnection);
    m_workerThread.start();
}

NetworkManager::~NetworkManager()
{
    m_workerThread.quit();
    m_workerThread.wait();
}

bool NetworkManager::loading() const
{
    return m_loading;
}

QString NetworkManager::errorMessage() const
{
    return m_errorMessage;
}

void NetworkManager::fetchWeather(const QString &cityName)
{
    setErrorMessage(QString());
    setLoading(true);
    emit requestWeather(cityName);
}

void NetworkManager::handleWeatherReady(const QVariantMap &weatherData)
{
    setLoading(false);
    emit weatherDataReady(weatherData);
}

void NetworkManager::handleRequestFailed(const QString &errorMessage)
{
    setLoading(false);
    setErrorMessage(errorMessage);
}

void NetworkManager::setLoading(bool loading)
{
    if (m_loading == loading) {
        return;
    }

    m_loading = loading;
    emit loadingChanged();
}

void NetworkManager::setErrorMessage(const QString &errorMessage)
{
    if (m_errorMessage == errorMessage) {
        return;
    }

    m_errorMessage = errorMessage;
    emit errorMessageChanged();
}
