#include "networkmanager.h"

#include <QEventLoop>
#include <QJsonDocument>
#include <QNetworkAccessManager>
#include <QNetworkReply>
#include <QNetworkRequest>
#include <QPointer>
#include <QSettings>
#include <QStringList>
#include <QUrlQuery>
#include <QJsonObject>

namespace {

constexpr int kForecastDays = 7;
constexpr auto kAmapApiKeySetting = "amap/apiKey";

QSettings createSettings()
{
    return QSettings(QStringLiteral("http_demo"), QStringLiteral("http_demo"));
}

QString variantToJoinedString(const QVariant &value)
{
    if (value.metaType().id() == QMetaType::QString) {
        return value.toString().trimmed();
    }

    const QVariantList values = value.toList();
    QStringList parts;
    for (const QVariant &part : values) {
        const QString text = part.toString().trimmed();
        if (!text.isEmpty()) {
            parts.append(text);
        }
    }
    return parts.join(QString());
}

QString buildDisplayName(const QVariantMap &geoCode)
{
    const QString cityName = geoCode.value(QStringLiteral("name")).toString();
    const QString admin1 = geoCode.value(QStringLiteral("admin1")).toString();
    const QString district = geoCode.value(QStringLiteral("district")).toString();

    QStringList parts;
    if (!cityName.isEmpty()) {
        parts.append(cityName);
    }
    if (!admin1.isEmpty() && admin1 != cityName) {
        parts.append(admin1);
    }
    if (!district.isEmpty() && district != admin1 && district != cityName) {
        parts.append(district);
    }
    return parts.join(QStringLiteral(" · "));
}

} // namespace

WeatherWorker::WeatherWorker(QObject *parent)
    : QObject(parent)
{
}

void WeatherWorker::requestWeatherForCity(const QString &cityName)
{
    const QString trimmedCityName = cityName.trimmed();
    if (trimmedCityName.isEmpty()) {
        emit requestFailed(QStringLiteral(u"\u8BF7\u8F93\u5165\u57CE\u5E02\u540D\u79F0\u3002"));
        return;
    }

    QString apiKey = qEnvironmentVariable("AMAP_API_KEY").trimmed();
    if (apiKey.isEmpty()) {
        QSettings settings = createSettings();
        apiKey = settings.value(QLatin1StringView(kAmapApiKeySetting)).toString().trimmed();
    }
    if (apiKey.isEmpty()) {
        emit requestFailed(QStringLiteral(u"\u672A\u914D\u7F6E\u9AD8\u5FB7 API Key\uFF0C\u8BF7\u5148\u5728\u754C\u9762\u4E2D\u4FDD\u5B58 Key \u6216\u8BBE\u7F6E\u73AF\u5883\u53D8\u91CF AMAP_API_KEY\u3002"));
        return;
    }

    QUrl geoUrl(QStringLiteral("https://restapi.amap.com/v3/geocode/geo"));
    QUrlQuery geoQuery;
    geoQuery.addQueryItem(QStringLiteral("address"), trimmedCityName);
    geoQuery.addQueryItem(QStringLiteral("key"), apiKey);
    geoUrl.setQuery(geoQuery);

    QString errorMessage;
    const QVariantMap geoResponse = requestJsonObject(geoUrl, errorMessage);
    if (!errorMessage.isEmpty()) {
        emit requestFailed(errorMessage);
        return;
    }

    if (geoResponse.value(QStringLiteral("status")).toString() != QStringLiteral("1")) {
        const QString info = geoResponse.value(QStringLiteral("info")).toString();
        emit requestFailed(info.isEmpty()
                               ? QStringLiteral(u"\u9AD8\u5FB7\u5730\u7406\u7F16\u7801\u8BF7\u6C42\u5931\u8D25\u3002")
                               : QStringLiteral(u"\u9AD8\u5FB7\u5730\u7406\u7F16\u7801\u8BF7\u6C42\u5931\u8D25\uFF1A%1").arg(info));
        return;
    }

    const QVariantList geoResults = geoResponse.value(QStringLiteral("geocodes")).toList();
    if (geoResults.isEmpty()) {
        emit requestFailed(QStringLiteral(u"\u672A\u627E\u5230\u8BE5\u57CE\u5E02\uFF0C\u8BF7\u68C0\u67E5\u8F93\u5165\u662F\u5426\u6B63\u786E\u3002"));
        return;
    }

    const QVariantList options = buildGeocodingOptions(geoResults, trimmedCityName);
    if (options.isEmpty()) {
        emit requestFailed(QStringLiteral(u"\u672A\u627E\u5230\u5408\u9002\u7684\u57CE\u5E02\u7ED3\u679C\uFF0C\u8BF7\u5C1D\u8BD5\u8F93\u5165\u66F4\u5B8C\u6574\u7684\u5730\u540D\u3002"));
        return;
    }

    if (options.size() == 1) {
        requestForecastForLocation(options.first().toMap());
        return;
    }

    emit geocodingOptionsReady(options);
}

void WeatherWorker::requestForecastForLocation(const QVariantMap &geoResult)
{
    const double latitude = geoResult.value(QStringLiteral("latitude")).toDouble();
    const double longitude = geoResult.value(QStringLiteral("longitude")).toDouble();

    QString errorMessage;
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
        errorMessage = QStringLiteral(u"\u7F51\u7EDC\u8BF7\u6C42\u5DF2\u4E2D\u65AD\u3002");
        return {};
    }

    if (reply->error() != QNetworkReply::NoError) {
        errorMessage = QStringLiteral(u"\u7F51\u7EDC\u8BF7\u6C42\u5931\u8D25\uFF1A%1").arg(reply->errorString());
        reply->deleteLater();
        return {};
    }

    const QJsonDocument document = QJsonDocument::fromJson(reply->readAll());
    reply->deleteLater();
    if (!document.isObject()) {
        errorMessage = QStringLiteral(u"\u670D\u52A1\u8FD4\u56DE\u7684\u6570\u636E\u65E0\u6CD5\u89E3\u6790\u3002");
        return {};
    }

    return document.object().toVariantMap();
}

QVariantList WeatherWorker::buildGeocodingOptions(const QVariantList &geoResults, const QString &cityName) const
{
    Q_UNUSED(cityName);

    QVariantList options;
    QStringList seenLocations;

    for (const QVariant &candidate : geoResults) {
        const QVariantMap geoCode = candidate.toMap();
        const QString location = geoCode.value(QStringLiteral("location")).toString();
        const QStringList parts = location.split(QStringLiteral(","));
        if (parts.size() != 2 || seenLocations.contains(location)) {
            continue;
        }

        bool longitudeOk = false;
        bool latitudeOk = false;
        const double longitude = parts.at(0).toDouble(&longitudeOk);
        const double latitude = parts.at(1).toDouble(&latitudeOk);
        if (!longitudeOk || !latitudeOk) {
            continue;
        }

        QVariantMap option;
        option.insert(QStringLiteral("name"), geoCode.value(QStringLiteral("formatted_address")).toString().isEmpty()
                                               ? cityName
                                               : cityName);
        option.insert(QStringLiteral("city"), cityName);
        option.insert(QStringLiteral("admin1"), variantToJoinedString(geoCode.value(QStringLiteral("province"))));
        option.insert(QStringLiteral("district"), variantToJoinedString(geoCode.value(QStringLiteral("district"))));
        option.insert(QStringLiteral("country"), QStringLiteral(u"\u4E2D\u56FD"));
        option.insert(QStringLiteral("latitude"), latitude);
        option.insert(QStringLiteral("longitude"), longitude);
        option.insert(QStringLiteral("displayName"), buildDisplayName(option));

        options.append(option);
        seenLocations.append(location);
        if (options.size() >= 6) {
            break;
        }
    }

    return options;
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
        errorMessage = QStringLiteral(u"\u5929\u6C14\u6570\u636E\u4E0D\u5B8C\u6574\uFF0C\u8BF7\u7A0D\u540E\u91CD\u8BD5\u3002");
        return {};
    }

    const int dayCount = qMin(qMin(dates.size(), weatherCodes.size()), qMin(qMin(tempMaxList.size(), tempMinList.size()), kForecastDays));
    if (dayCount <= 0) {
        errorMessage = QStringLiteral(u"\u672A\u83B7\u53D6\u5230\u6709\u6548\u5929\u6C14\u6570\u636E\u3002");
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
    result.insert(QStringLiteral("city"), geoResult.value(QStringLiteral("city")).toString().isEmpty()
                                           ? geoResult.value(QStringLiteral("name"))
                                           : geoResult.value(QStringLiteral("city")));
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
        return QStringLiteral(u"\u6674\u6717");
    }
    if (weatherCode >= 1 && weatherCode <= 3) {
        return QStringLiteral(u"\u591A\u4E91");
    }
    if (weatherCode == 45 || weatherCode == 48) {
        return QStringLiteral(u"\u96FE");
    }
    if ((weatherCode >= 51 && weatherCode <= 57) || (weatherCode >= 61 && weatherCode <= 67) || (weatherCode >= 80 && weatherCode <= 82)) {
        return QStringLiteral(u"\u964D\u96E8");
    }
    if ((weatherCode >= 71 && weatherCode <= 77) || weatherCode == 85 || weatherCode == 86) {
        return QStringLiteral(u"\u964D\u96EA");
    }
    if (weatherCode >= 95) {
        return QStringLiteral(u"\u96F7\u66B4");
    }
    return QStringLiteral(u"\u672A\u77E5");
}

NetworkManager::NetworkManager(QObject *parent)
    : QObject(parent)
    , m_worker(new WeatherWorker)
    , m_loading(false)
    , m_apiKeyConfigured(false)
{
    QSettings settings = createSettings();
    m_apiKeyConfigured = !settings.value(QLatin1StringView(kAmapApiKeySetting)).toString().trimmed().isEmpty()
        || !qEnvironmentVariable("AMAP_API_KEY").trimmed().isEmpty();

    m_worker->moveToThread(&m_workerThread);
    connect(&m_workerThread, &QThread::finished, m_worker, &QObject::deleteLater);
    connect(this, &NetworkManager::requestWeather, m_worker, &WeatherWorker::requestWeatherForCity, Qt::QueuedConnection);
    connect(this, &NetworkManager::requestWeatherForLocation, m_worker, &WeatherWorker::requestForecastForLocation, Qt::QueuedConnection);
    connect(m_worker, &WeatherWorker::weatherReady, this, &NetworkManager::handleWeatherReady, Qt::QueuedConnection);
    connect(m_worker, &WeatherWorker::geocodingOptionsReady, this, &NetworkManager::handleGeocodingOptionsReady, Qt::QueuedConnection);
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

bool NetworkManager::apiKeyConfigured() const
{
    return m_apiKeyConfigured;
}

void NetworkManager::fetchWeather(const QString &cityName)
{
    setErrorMessage(QString());
    setLoading(true);
    emit requestWeather(cityName);
}

void NetworkManager::fetchWeatherForLocation(const QVariantMap &location)
{
    setErrorMessage(QString());
    setLoading(true);
    emit requestWeatherForLocation(location);
}

void NetworkManager::saveApiKey(const QString &apiKey)
{
    const QString trimmedKey = apiKey.trimmed();
    QSettings settings = createSettings();
    settings.setValue(QLatin1StringView(kAmapApiKeySetting), trimmedKey);
    settings.sync();
    qputenv("AMAP_API_KEY", trimmedKey.toUtf8());

    const bool configured = !trimmedKey.isEmpty();
    if (m_apiKeyConfigured != configured) {
        m_apiKeyConfigured = configured;
        emit apiKeyConfiguredChanged();
    }

    if (configured) {
        setErrorMessage(QString());
    }
}

void NetworkManager::handleWeatherReady(const QVariantMap &weatherData)
{
    setLoading(false);
    emit weatherDataReady(weatherData);
}

void NetworkManager::handleGeocodingOptionsReady(const QVariantList &options)
{
    setLoading(false);
    emit geocodingOptionsReady(options);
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
