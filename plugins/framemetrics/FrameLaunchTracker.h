#pragma once

#include <QObject>
#include <QtQml/qqmlregistration.h>

class FrameLaunchTracker : public QObject {
    Q_OBJECT
    QML_ELEMENT

  public:
    explicit FrameLaunchTracker(QObject *parent = nullptr);
    Q_INVOKABLE bool matches(int pid, const QString &token) const;
};
