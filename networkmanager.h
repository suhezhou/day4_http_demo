#ifndef NETWORKMANAGER_H
#define NETWORKMANAGER_H

#include <QObject>
#include <QThread>
#include <QUrl>
#include <QVariantMap>

class WeatherWorker : public QObject
{
    Q_OBJECT

public:
    explicit WeatherWorker(QObject *parent = nullptr);

public slots:
    void requestWeatherForCity(const QString &cityName);
    void requestForecastForLocation(const QVariantMap &geoResult);

signals:
    void weatherReady(const QVariantMap &weatherData);
    void geocodingOptionsReady(const QVariantList &options);
    void requestFailed(const QString &errorMessage);

private:
    QVariantMap requestJsonObject(const QUrl &url, QString &errorMessage);
    QVariantList buildGeocodingOptions(const QVariantList &geoResults, const QString &cityName) const;
    QVariantMap buildWeatherResult(const QVariantMap &geoResult, const QVariantMap &forecastResult, QString &errorMessage) const;
    QString weatherDescription(int weatherCode) const;
};

class NetworkManager : public QObject
{
    Q_OBJECT
    Q_PROPERTY(bool loading READ loading NOTIFY loadingChanged)
    Q_PROPERTY(QString errorMessage READ errorMessage NOTIFY errorMessageChanged)
    Q_PROPERTY(bool apiKeyConfigured READ apiKeyConfigured NOTIFY apiKeyConfiguredChanged)

public:
    explicit NetworkManager(QObject *parent = nullptr);
    ~NetworkManager() override;

    bool loading() const;
    QString errorMessage() const;
    bool apiKeyConfigured() const;

signals:
    void loadingChanged();
    void errorMessageChanged();
    void apiKeyConfiguredChanged();
    void weatherDataReady(const QVariantMap &weatherData);
    void geocodingOptionsReady(const QVariantList &options);
    void requestWeather(const QString &cityName);
    void requestWeatherForLocation(const QVariantMap &location);

public slots:
    void fetchWeather(const QString &cityName);
    void fetchWeatherForLocation(const QVariantMap &location);
    void saveApiKey(const QString &apiKey);

private slots:
    void handleWeatherReady(const QVariantMap &weatherData);
    void handleGeocodingOptionsReady(const QVariantList &options);
    void handleRequestFailed(const QString &errorMessage);

private:
    void setLoading(bool loading);
    void setErrorMessage(const QString &errorMessage);

    QThread m_workerThread;
    WeatherWorker *m_worker;
    bool m_loading;
    bool m_apiKeyConfigured;
    QString m_errorMessage;
};

#endif
