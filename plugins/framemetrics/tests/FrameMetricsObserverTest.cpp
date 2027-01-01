#include "../FrameMetricsObserver.h"
#include "../FrameLaunchTracker.h"
#include "../FramePacket.h"
#include <QProcess>
#include <QProcessEnvironment>
#include <QSignalSpy>
#include <QStandardPaths>
#include <QTemporaryDir>
#include <QtTest>
#include <cstdint>
#include <cstring>
#include <sys/socket.h>
#include <sys/un.h>
#include <unistd.h>

class FrameMetricsObserverTest : public QObject {
    Q_OBJECT

  private:
    QTemporaryDir m_runtime;

    QByteArray socketPath() const {
        const QByteArray configured = qgetenv("QS_FRAME_METRICS_SOCKET");
        if (!configured.isEmpty())
            return configured;
        return (m_runtime.path() + QStringLiteral("/inspire-frame-metrics.sock")).toLocal8Bit();
    }

    void sendPacket(const FrameMetrics::Packet &packet, std::size_t size = sizeof(FrameMetrics::Packet)) {
        const int sender = socket(AF_UNIX, SOCK_DGRAM | SOCK_CLOEXEC, 0);
        QVERIFY(sender >= 0);
        sockaddr_un address{};
        address.sun_family = AF_UNIX;
        const QByteArray path = socketPath();
        QVERIFY(path.size() < static_cast<int>(sizeof(address.sun_path)));
        std::memcpy(address.sun_path, path.constData(), static_cast<std::size_t>(path.size() + 1));
        QCOMPARE(sendto(sender, &packet, size, 0, reinterpret_cast<const sockaddr *>(&address), sizeof(address)),
                 static_cast<ssize_t>(size));
        close(sender);
    }

    FrameMetrics::Packet validPacket() const {
        return {FrameMetrics::magic,
                FrameMetrics::version,
                sizeof(FrameMetrics::Packet),
                static_cast<std::uint32_t>(getpid()),
                0,
                2000000000ULL,
                500000000ULL,
                30,
                25000};
    }

  private slots:
    void initTestCase() {
        QVERIFY(m_runtime.isValid());
        qputenv("XDG_RUNTIME_DIR", m_runtime.path().toLocal8Bit());
    }

    void acceptsSelectedProcessAndExpires() {
        FrameMetricsObserver observer;
        observer.setTargetPid(getpid());
        observer.setEnabled(true);
        QVERIFY(observer.error().isEmpty());
        sendPacket(validPacket());
        QTRY_VERIFY(observer.available());
        QCOMPARE(observer.fps(), 60.0);
        QCOMPARE(observer.presentIntervalMs(), 500.0 / 30.0);
        QCOMPARE(observer.longestPresentIntervalMs(), 25.0);
        observer.setTargetPid(getpid() + 1);
        QVERIFY(!observer.available());
        sendPacket(validPacket());
        QTest::qWait(20);
        QVERIFY(!observer.available());
        observer.setTargetPid(getpid());
        sendPacket(validPacket());
        QTRY_VERIFY(observer.available());
        QTRY_VERIFY_WITH_TIMEOUT(!observer.available(), 2200);
        observer.setEnabled(false);
        QVERIFY(access(socketPath().constData(), F_OK) != 0);
    }

    void rejectsInvalidPackets() {
        FrameMetricsObserver observer;
        observer.setTargetPid(getpid());
        observer.setEnabled(true);
        auto packet = validPacket();
        sendPacket(packet, sizeof(packet) - 1);
        packet.magic = 0;
        sendPacket(packet);
        packet = validPacket();
        packet.version += 1;
        sendPacket(packet);
        packet = validPacket();
        packet.presentCount = 0;
        sendPacket(packet);
        packet = validPacket();
        packet.pid = static_cast<std::uint32_t>(getpid() + 1);
        observer.setTargetPid(getpid() + 1);
        sendPacket(packet);
        QTest::qWait(30);
        QVERIFY(!observer.available());
        observer.setEnabled(false);
    }

    void recoversStaleSocketWithoutReplacingLiveObserver() {
        const int stale = socket(AF_UNIX, SOCK_DGRAM | SOCK_CLOEXEC, 0);
        QVERIFY(stale >= 0);
        sockaddr_un address{};
        address.sun_family = AF_UNIX;
        const QByteArray path = socketPath();
        std::memcpy(address.sun_path, path.constData(), static_cast<std::size_t>(path.size() + 1));
        QCOMPARE(bind(stale, reinterpret_cast<const sockaddr *>(&address), sizeof(address)), 0);
        close(stale);

        FrameMetricsObserver primary;
        primary.setTargetPid(getpid());
        primary.setEnabled(true);
        QVERIFY(primary.error().isEmpty());

        FrameMetricsObserver secondary;
        secondary.setEnabled(true);
        QVERIFY(!secondary.error().isEmpty());
        secondary.setEnabled(false);

        sendPacket(validPacket());
        QTRY_VERIFY(primary.available());
        primary.setEnabled(false);
    }

    void retriesWhenPreviousObserverReleasesSocket() {
        FrameMetricsObserver primary;
        primary.setEnabled(true);
        QVERIFY(primary.error().isEmpty());

        FrameMetricsObserver replacement;
        replacement.setTargetPid(getpid());
        replacement.setEnabled(true);
        QVERIFY(!replacement.error().isEmpty());

        primary.setEnabled(false);
        QTRY_VERIFY_WITH_TIMEOUT(replacement.error().isEmpty(), 2000);
        sendPacket(validPacket());
        QTRY_VERIFY(replacement.available());
        replacement.setEnabled(false);
    }

    void observesCustomRuntimeSocket() {
        const QByteArray path = (m_runtime.path() + QStringLiteral("/custom-frame-metrics.sock")).toLocal8Bit();
        qputenv("QS_FRAME_METRICS_SOCKET", path);
        FrameMetricsObserver observer;
        observer.setTargetPid(getpid());
        observer.setEnabled(true);
        QVERIFY(observer.error().isEmpty());
        sendPacket(validPacket());
        QTRY_VERIFY(observer.available());
        observer.setEnabled(false);
        QVERIFY(access(path.constData(), F_OK) != 0);
        qunsetenv("QS_FRAME_METRICS_SOCKET");
    }

    void matchesOnlyTheLaunchedProcessToken() {
        const QString executable = QStandardPaths::findExecutable(QStringLiteral("sleep"));
        QVERIFY(!executable.isEmpty());
        const QString token = QStringLiteral("0123456789abcdef0123456789abcdef");
        QProcess child;
        QProcessEnvironment environment = QProcessEnvironment::systemEnvironment();
        environment.insert(QStringLiteral("QS_FRAME_METRICS_LAUNCH_TOKEN"), token);
        child.setProcessEnvironment(environment);
        child.start(executable, {QStringLiteral("5")});
        QVERIFY(child.waitForStarted());
        FrameLaunchTracker tracker;
        QTRY_VERIFY(tracker.matches(static_cast<int>(child.processId()), token));
        QVERIFY(
            !tracker.matches(static_cast<int>(child.processId()), QStringLiteral("ffffffffffffffffffffffffffffffff")));
        QVERIFY(!tracker.matches(static_cast<int>(child.processId()), QStringLiteral("invalid")));
        QVERIFY(!tracker.matches(-1, token));
        child.kill();
        QVERIFY(child.waitForFinished());
        QVERIFY(!tracker.matches(static_cast<int>(child.processId()), token));
    }
};

QTEST_GUILESS_MAIN(FrameMetricsObserverTest)
#include "FrameMetricsObserverTest.moc"
