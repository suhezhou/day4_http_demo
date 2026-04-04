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

signals:
    void weatherReady(const QVariantMap &weatherData);
    void requestFailed(const QString &errorMessage);

private:
    QVariantMap requestJsonObject(const QUrl &url, QString &errorMessage);
    QVariantMap buildWeatherResult(const QVariantMap &geoResult, const QVariantMap &forecastResult, QString &errorMessage) const;
    QString weatherDescription(int weatherCode) const;
};

class NetworkManager : public QObject
{
    Q_OBJECT
    Q_PROPERTY(bool loading READ loading NOTIFY loadingChanged)
    Q_PROPERTY(QString errorMessage READ errorMessage NOTIFY errorMessageChanged)

public:
    explicit NetworkManager(QObject *parent = nullptr);
    ~NetworkManager() override;

    bool loading() const;
    QString errorMessage() const;

signals:
    void loadingChanged();
    void errorMessageChanged();
    void weatherDataReady(const QVariantMap &weatherData);
    void requestWeather(const QString &cityName);

public slots:
    void fetchWeather(const QString &cityName);

private slots:
    void handleWeatherReady(const QVariantMap &weatherData);
    void handleRequestFailed(const QString &errorMessage);

private:
    void setLoading(bool loading);
    void setErrorMessage(const QString &errorMessage);

    QThread m_workerThread;
    WeatherWorker *m_worker;
    bool m_loading;
    QString m_errorMessage;
};

#endif
