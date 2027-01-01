#pragma once

#include <QObject>
#include <QSocketNotifier>
#include <QTimer>
#include <QtQml/qqmlregistration.h>
#include <memory>

class FrameMetricsObserver : public QObject {
    Q_OBJECT
    QML_ELEMENT
    Q_PROPERTY(bool enabled READ enabled WRITE setEnabled NOTIFY enabledChanged)
    Q_PROPERTY(int targetPid READ targetPid WRITE setTargetPid NOTIFY targetPidChanged)
    Q_PROPERTY(bool available READ available NOTIFY metricsChanged)
    Q_PROPERTY(double fps READ fps NOTIFY metricsChanged)
    Q_PROPERTY(double presentIntervalMs READ presentIntervalMs NOTIFY metricsChanged)
    Q_PROPERTY(double longestPresentIntervalMs READ longestPresentIntervalMs NOTIFY metricsChanged)
    Q_PROPERTY(QString error READ error NOTIFY errorChanged)

  public:
    explicit FrameMetricsObserver(QObject *parent = nullptr);
    ~FrameMetricsObserver() override;
    bool enabled() const;
    void setEnabled(bool enabled);
    int targetPid() const;
    void setTargetPid(int pid);
    bool available() const;
    double fps() const;
    double presentIntervalMs() const;
    double longestPresentIntervalMs() const;
    QString error() const;

  signals:
    void enabledChanged();
    void targetPidChanged();
    void metricsChanged();
    void errorChanged();

  private:
    void start();
    void stop();
    void receive();
    void expire();
    void clearMetrics();
    void setError(const QString &error);

    bool m_enabled = false;
    int m_targetPid = 0;
    int m_socket = -1;
    std::unique_ptr<QSocketNotifier> m_notifier;
    QTimer m_expiry;
    QTimer m_bindRetry;
    int m_bindAttempts = 0;
    QString m_path;
    QString m_error;
    double m_fps = 0;
    double m_presentIntervalMs = 0;
    double m_longestPresentIntervalMs = 0;
    bool m_available = false;
};
