#include "applicationlauncher.h"

#include <KIO/ApplicationLauncherJob>
#include <KIO/CommandLauncherJob>
#include <KIO/OpenUrlJob>
#include <KService>
#include <KServiceAction>
#include <QCoreApplication>
#include <QDBusConnection>
#include <QDBusConnectionInterface>
#include <QDBusMessage>
#include <QDBusPendingCallWatcher>
#include <QDBusPendingReply>
#include <QDebug>
#include <QFileInfo>
#include <QHash>
#include <QUuid>

#include <cerrno>
#include <csignal>
#include <cstring>
#include <memory>
#include <unistd.h>

extern "C" {
#include <sys/pidfd.h>
}

namespace
{
QString toolPath(const QString &program)
{
    static const QHash<QString, QString> tools{
        {QStringLiteral("ktrash6"), QString::fromUtf8(KTRASH6_PATH)},
        {QStringLiteral("kioclient"), QString::fromUtf8(KIOCLIENT_PATH)},
        {QStringLiteral("kcmshell6"), QString::fromUtf8(KCMSHELL6_PATH)},
        {QStringLiteral("dolphin"), QString::fromUtf8(DOLPHIN_PATH)},
    };
    return tools.value(program, program);
}

void startJob(KJob *job, const QString &target)
{
    QObject::connect(job, &KJob::result, job, [target](KJob *finished) {
        if (finished->error()) {
            qWarning().noquote() << "Could not launch" << target << finished->errorString();
        }
    });
    job->start();
}

struct ProcessHandle {
    explicit ProcessHandle(int pid) : fd(pidfd_open(pid, 0)) {}
    ~ProcessHandle() { if (fd >= 0) close(fd); }
    ProcessHandle(const ProcessHandle &) = delete;
    ProcessHandle &operator=(const ProcessHandle &) = delete;
    ProcessHandle(ProcessHandle &&) = delete;
    ProcessHandle &operator=(ProcessHandle &&) = delete;

    const int fd;
    bool signaled = false;
};
}

bool ApplicationLauncher::launch(const QString &desktopId, const QString &actionId)
{
    const auto service = KService::serviceByStorageId(
        desktopId.endsWith(QStringLiteral(".desktop")) ? desktopId : desktopId + QStringLiteral(".desktop"));
    if (!service) {
        qWarning().noquote() << "Desktop entry not found:" << desktopId;
        return false;
    }

    if (actionId.isEmpty()) {
        startJob(new KIO::ApplicationLauncherJob(service), desktopId);
        return true;
    }

    for (const auto &action : service->actions()) {
        if (action.name() == actionId) {
            startJob(new KIO::ApplicationLauncherJob(action), desktopId + u':' + actionId);
            return true;
        }
    }
    qWarning().noquote() << "Desktop action not found:" << desktopId << actionId;
    return false;
}

void ApplicationLauncher::run(const QString &program, const QStringList &arguments)
{
    startJob(new KIO::CommandLauncherJob(toolPath(program), arguments), program);
}

void ApplicationLauncher::open(const QUrl &url, const QString &requestId)
{
    const auto target = url.isRelative() ? QUrl::fromLocalFile(url.toString()) : url;
    auto *job = new KIO::OpenUrlJob(target);
    job->setRunExecutables(false);
    if (!requestId.isEmpty()) {
        connect(job, &KJob::result, this, [this, requestId](KJob *finished) {
            Q_EMIT openFinished(requestId, !finished->error(), finished->errorString());
        });
    }
    startJob(job, target.toDisplayString());
}

void ApplicationLauncher::forceQuitWindows(const QVariantList &windows)
{
    const auto bus = QDBusConnection::sessionBus();
    auto *services = bus.interface();
    if (!services) {
        return;
    }

    const auto compositor = services->serviceOwner(QStringLiteral("org.kde.KWin"));
    if (!compositor.isValid()) {
        return;
    }
    const auto compositorPid = services->servicePid(compositor.value());
    if (!compositorPid.isValid()) {
        return;
    }
    const auto plasmaPid = services->servicePid(QStringLiteral("org.kde.plasmashell"));
    QHash<int, std::shared_ptr<ProcessHandle>> processes;

    for (const auto &candidate : windows) {
        const auto window = candidate.toMap();
        const QUuid uuid(window.value(QStringLiteral("uuid")).toString());
        const int pid = window.value(QStringLiteral("pid")).toInt();
        if (uuid.isNull() || pid <= 1 || pid == QCoreApplication::applicationPid()
            || pid == compositorPid.value() || (plasmaPid.isValid() && pid == plasmaPid.value())) {
            continue;
        }

        // Keep the process identity stable while KWin checks that the window still belongs to it.
        auto &process = processes[pid];
        if (!process) {
            process = std::make_shared<ProcessHandle>(pid);
        }
        if (process->fd < 0) {
            continue;
        }
        auto request = QDBusMessage::createMethodCall(compositor.value(), QStringLiteral("/KWin"),
            QStringLiteral("org.kde.KWin"), QStringLiteral("getWindowInfo"));
        request << uuid.toString();
        auto *watcher = new QDBusPendingCallWatcher(bus.asyncCall(request, 1000), this);
        connect(watcher, &QDBusPendingCallWatcher::finished, this, [process, pid, uuid](QDBusPendingCallWatcher *call) {
            const QDBusPendingReply<QVariantMap> reply = *call;
            call->deleteLater();
            if (process->signaled || reply.isError()) {
                return;
            }
            const auto info = reply.value();
            if (QUuid(info.value(QStringLiteral("uuid")).toString()) != uuid
                || !info.value(QStringLiteral("localhost")).toBool()
                || info.value(QStringLiteral("pid")).toInt() != pid) {
                return;
            }
            if (pidfd_send_signal(process->fd, SIGKILL, nullptr, 0) == 0 || errno == ESRCH) {
                process->signaled = true;
            } else {
                qWarning() << "Could not force quit window" << uuid << "with PID" << pid << ":" << strerror(errno);
            }
        });
    }
}

bool ApplicationLauncher::isDirectory(const QUrl &url) const
{
    return url.isLocalFile() && QFileInfo(url.toLocalFile()).isDir();
}

QString ApplicationLauncher::desktopIdForUrl(const QUrl &url) const
{
    if (url.scheme() == QStringLiteral("applications")) {
        QString id = url.path();
        while (id.startsWith(u'/')) {
            id.remove(0, 1);
        }
        if (id.endsWith(QStringLiteral(".desktop"))) {
            id.chop(8);
        }
        return id;
    }
    if (!url.isLocalFile()) {
        return {};
    }
    const QString path = url.toLocalFile();
    if (!path.endsWith(QStringLiteral(".desktop"), Qt::CaseInsensitive)) {
        return {};
    }
    const QFileInfo info(path);
    if (!info.isFile()) {
        return {};
    }
    const auto service = KService::serviceByDesktopPath(info.canonicalFilePath());
    if (service && service->isApplication()) {
        QString id = service->storageId();
        if (id.endsWith(QStringLiteral(".desktop"))) {
            id.chop(8);
        }
        return id;
    }
    KService fallback(info.canonicalFilePath());
    if (fallback.isValid() && fallback.isApplication()) {
        QString id = fallback.storageId();
        if (id.endsWith(QStringLiteral(".desktop"))) {
            id.chop(8);
        }
        return id;
    }
    return {};
}
