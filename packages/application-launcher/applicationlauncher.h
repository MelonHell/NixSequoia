#pragma once

#include <QObject>
#include <QStringList>
#include <QUrl>
#include <QVariantList>
#include <QtQml/qqmlregistration.h>

class ApplicationLauncher : public QObject
{
    Q_OBJECT
    QML_ELEMENT
    QML_SINGLETON

public:
    using QObject::QObject;

    Q_INVOKABLE bool launch(const QString &desktopId, const QString &actionId = {});
    Q_INVOKABLE void run(const QString &program, const QStringList &arguments = {});
    Q_INVOKABLE void open(const QUrl &url, const QString &requestId = {});
    Q_INVOKABLE void forceQuitWindows(const QVariantList &windows);
    Q_INVOKABLE bool isDirectory(const QUrl &url) const;
    Q_INVOKABLE QString desktopIdForUrl(const QUrl &url) const;

Q_SIGNALS:
    void openFinished(const QString &requestId, bool success, const QString &error);
};
