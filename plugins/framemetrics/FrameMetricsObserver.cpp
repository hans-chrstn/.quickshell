#include "FrameMetricsObserver.h"
#include "FramePacket.h"
#include <QDir>
#include <QStandardPaths>
#include <algorithm>
#include <cerrno>
#include <cstring>
#include <sys/socket.h>
#include <sys/stat.h>
#include <sys/un.h>
#include <unistd.h>

FrameMetricsObserver::FrameMetricsObserver(QObject *parent) : QObject(parent) {
    m_expiry.setSingleShot(true);
    m_expiry.setInterval(1500);
    connect(&m_expiry, &QTimer::timeout, this, &FrameMetricsObserver::expire);
    m_bindRetry.setSingleShot(true);
    m_bindRetry.setInterval(250);
    connect(&m_bindRetry, &QTimer::timeout, this, &FrameMetricsObserver::start);
}

FrameMetricsObserver::~FrameMetricsObserver() {
    stop();
}

bool FrameMetricsObserver::enabled() const {
    return m_enabled;
}
int FrameMetricsObserver::targetPid() const {
    return m_targetPid;
}
bool FrameMetricsObserver::available() const {
    return m_available;
}
double FrameMetricsObserver::fps() const {
    return m_fps;
}
double FrameMetricsObserver::presentIntervalMs() const {
    return m_presentIntervalMs;
}
double FrameMetricsObserver::longestPresentIntervalMs() const {
    return m_longestPresentIntervalMs;
}
QString FrameMetricsObserver::error() const {
    return m_error;
}

void FrameMetricsObserver::setEnabled(bool enabled) {
    if (m_enabled == enabled)
        return;
    m_enabled = enabled;
    if (enabled)
        start();
    else
        stop();
    emit enabledChanged();
}

void FrameMetricsObserver::setTargetPid(int pid) {
    const int next = std::max(0, pid);
    if (m_targetPid == next)
        return;
    m_targetPid = next;
    clearMetrics();
    emit targetPidChanged();
}

void FrameMetricsObserver::setError(const QString &error) {
    if (m_error == error)
        return;
    m_error = error;
    emit errorChanged();
}

void FrameMetricsObserver::clearMetrics() {
    m_expiry.stop();
    m_available = false;
    m_fps = 0;
    m_presentIntervalMs = 0;
    m_longestPresentIntervalMs = 0;
    emit metricsChanged();
}

void FrameMetricsObserver::start() {
    if (m_socket >= 0)
        return;
    const QString runtime = QStandardPaths::writableLocation(QStandardPaths::RuntimeLocation);
    if (runtime.isEmpty() || !QDir(runtime).exists()) {
        setError(QStringLiteral("Runtime directory unavailable"));
        return;
    }
    m_path = qEnvironmentVariable("QS_FRAME_METRICS_SOCKET");
    if (m_path.isEmpty())
        m_path = runtime + QStringLiteral("/inspire-frame-metrics.sock");
    if (!m_path.startsWith(runtime + QLatin1Char('/'))) {
        setError(QStringLiteral("Frame metrics socket must be in the runtime directory"));
        return;
    }
    const QByteArray path = m_path.toLocal8Bit();
    if (path.size() >= static_cast<int>(sizeof(sockaddr_un::sun_path))) {
        setError(QStringLiteral("Frame metrics socket path is too long"));
        return;
    }
    m_socket = socket(AF_UNIX, SOCK_DGRAM | SOCK_NONBLOCK | SOCK_CLOEXEC, 0);
    if (m_socket < 0) {
        setError(QString::fromLocal8Bit(std::strerror(errno)));
        return;
    }
    const int credentials = 1;
    if (setsockopt(m_socket, SOL_SOCKET, SO_PASSCRED, &credentials, sizeof(credentials)) < 0) {
        setError(QString::fromLocal8Bit(std::strerror(errno)));
        close(m_socket);
        m_socket = -1;
        return;
    }
    sockaddr_un address{};
    address.sun_family = AF_UNIX;
    std::memcpy(address.sun_path, path.constData(), static_cast<std::size_t>(path.size() + 1));
    int bindResult = bind(m_socket, reinterpret_cast<const sockaddr *>(&address), sizeof(address));
    if (bindResult < 0 && errno == EADDRINUSE) {
        struct stat existing{};
        const int probe = socket(AF_UNIX, SOCK_DGRAM | SOCK_CLOEXEC, 0);
        const bool stale = lstat(path.constData(), &existing) == 0 && S_ISSOCK(existing.st_mode) &&
                           existing.st_uid == getuid() && probe >= 0 &&
                           ::connect(probe, reinterpret_cast<const sockaddr *>(&address), sizeof(address)) < 0 &&
                           errno == ECONNREFUSED;
        if (probe >= 0)
            close(probe);
        if (stale && unlink(path.constData()) == 0)
            bindResult = bind(m_socket, reinterpret_cast<const sockaddr *>(&address), sizeof(address));
    }
    if (bindResult < 0) {
        const int bindError = errno;
        setError(QString::fromLocal8Bit(std::strerror(bindError)));
        const bool retry = bindError == EADDRINUSE && m_enabled && m_bindAttempts < 12;
        close(m_socket);
        m_socket = -1;
        if (retry) {
            ++m_bindAttempts;
            m_bindRetry.start();
        }
        return;
    }
    m_bindRetry.stop();
    m_bindAttempts = 0;
    chmod(path.constData(), 0600);
    m_notifier = std::make_unique<QSocketNotifier>(m_socket, QSocketNotifier::Read, this);
    connect(m_notifier.get(), &QSocketNotifier::activated, this, [this] { receive(); });
    setError({});
}

void FrameMetricsObserver::stop() {
    m_bindRetry.stop();
    m_bindAttempts = 0;
    m_notifier.reset();
    if (m_socket >= 0) {
        close(m_socket);
        m_socket = -1;
        if (!m_path.isEmpty())
            unlink(m_path.toLocal8Bit().constData());
    }
    clearMetrics();
}

void FrameMetricsObserver::receive() {
    for (int index = 0; index < 32; ++index) {
        FrameMetrics::Packet packet{};
        char control[CMSG_SPACE(sizeof(ucred))]{};
        iovec payload{&packet, sizeof(packet)};
        msghdr message{};
        message.msg_iov = &payload;
        message.msg_iovlen = 1;
        message.msg_control = control;
        message.msg_controllen = sizeof(control);
        const ssize_t received = recvmsg(m_socket, &message, MSG_DONTWAIT);
        if (received < 0) {
            if (errno != EAGAIN && errno != EWOULDBLOCK)
                setError(QString::fromLocal8Bit(std::strerror(errno)));
            return;
        }
        const auto *credentialHeader = CMSG_FIRSTHDR(&message);
        const auto *sender = credentialHeader && credentialHeader->cmsg_level == SOL_SOCKET &&
                                     credentialHeader->cmsg_type == SCM_CREDENTIALS
                                 ? reinterpret_cast<const ucred *>(CMSG_DATA(credentialHeader))
                                 : nullptr;
        if (!sender || sender->uid != getuid() || sender->pid < 0 ||
            static_cast<std::uint32_t>(sender->pid) != packet.pid || (message.msg_flags & MSG_TRUNC) ||
            received != sizeof(packet) || packet.magic != FrameMetrics::magic ||
            packet.version != FrameMetrics::version || packet.size != sizeof(packet) ||
            packet.pid != static_cast<std::uint32_t>(m_targetPid) || packet.intervalNs < 100000000 ||
            packet.intervalNs > 5000000000ULL || packet.presentCount == 0)
            continue;
        const double intervalSeconds = static_cast<double>(packet.intervalNs) / 1000000000.0;
        m_fps = packet.presentCount / intervalSeconds;
        m_presentIntervalMs = static_cast<double>(packet.intervalNs) / packet.presentCount / 1000000.0;
        m_longestPresentIntervalMs = packet.longestIntervalUs / 1000.0;
        m_available = true;
        m_expiry.start();
        emit metricsChanged();
    }
}

void FrameMetricsObserver::expire() {
    clearMetrics();
}
