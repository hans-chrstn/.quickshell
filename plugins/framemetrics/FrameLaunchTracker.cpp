#include "FrameLaunchTracker.h"
#include <QFile>

FrameLaunchTracker::FrameLaunchTracker(QObject *parent) : QObject(parent) {}

bool FrameLaunchTracker::matches(int pid, const QString &token) const {
    if (pid <= 0 || token.size() != 32)
        return false;
    for (const QChar character : token)
        if ((character < QLatin1Char('0') || character > QLatin1Char('9')) &&
            (character < QLatin1Char('a') || character > QLatin1Char('f')))
            return false;
    QFile environment(QStringLiteral("/proc/%1/environ").arg(pid));
    if (!environment.open(QIODevice::ReadOnly))
        return false;
    const QByteArray expected = QByteArrayLiteral("QS_FRAME_METRICS_LAUNCH_TOKEN=") + token.toLatin1();
    const QByteArray bytes = environment.read(1024 * 1024);
    qsizetype start = 0;
    while (start < bytes.size()) {
        const qsizetype end = bytes.indexOf('\0', start);
        const qsizetype length = (end < 0 ? bytes.size() : end) - start;
        if (length == expected.size() && bytes.mid(start, length) == expected)
            return true;
        if (end < 0)
            break;
        start = end + 1;
    }
    return false;
}
