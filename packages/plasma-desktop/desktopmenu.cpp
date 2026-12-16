#include "desktopmenu.h"

#include <QAction>
#include <QCoreApplication>
#include <QEvent>
#include <QFileInfo>
#include <QMenu>
#include <QQmlComponent>
#include <QQmlContext>
#include <QQmlEngine>
#include <QQuickItem>
#include <QQuickWindow>

class DesktopMenuQml
{
public:
    explicit DesktopMenuQml(const QString &path)
        : component(&engine, QUrl::fromLocalFile(path))
    {
    }

    QQmlEngine engine;
    QQmlComponent component;
};

DesktopMenu::DesktopMenu(QMenu *root, QObject *parent)
    : QObject(parent), m_root(root)
{
}

DesktopMenu::~DesktopMenu()
{
    if (m_popup) {
        auto *popup = m_popup.data();
        m_popup.clear();
        delete popup; // Destroy the controls while their QML engine is still alive.
        if (m_root) { // The desktop window can disappear with a menu still open.
            auto *root = m_root.data();
            m_root.clear();
            root->removeEventFilter(this);
            Q_EMIT root->aboutToHide();
        }
    }
}

bool DesktopMenu::open(QMenu *menu, QQuickItem *parent, const QPoint &globalPos)
{
    if (!parent || !parent->window() || menu->isEmpty())
        return false;

    const QString path = QFileInfo(
        QStringLiteral("/etc/xdg/quickshell/sequoia-shell/modules/desktop/PlasmaMenu.qml")).canonicalFilePath();
    if (path.isEmpty())
        return false;

    // The packaged entry is immutable. Develop against a fresh engine on each click.
    static QSharedPointer<DesktopMenuQml> cached;
    static QPointer<QQmlEngine> owner;
    static bool quitHookInstalled = false;
    if (!quitHookInstalled) {
        if (auto *app = QCoreApplication::instance()) {
            quitHookInstalled = true;
            connect(app, &QCoreApplication::aboutToQuit, app, [] {
                cached.clear();
                owner.clear();
            });
        }
    }
    auto *desktopEngine = qmlEngine(parent);
    QSharedPointer<DesktopMenuQml> qml;
    if (desktopEngine && path.startsWith(QStringLiteral("/nix/store/"))) {
        if (owner != desktopEngine) {
            owner = desktopEngine;
            cached.clear();
            connect(desktopEngine, &QObject::destroyed, desktopEngine, [desktopEngine] {
                if (!owner || owner == desktopEngine)
                    cached.clear();
            });
        }
        if (!cached || cached->component.url() != QUrl::fromLocalFile(path))
            cached = QSharedPointer<DesktopMenuQml>::create(path);
        qml = cached;
    } else {
        qml = QSharedPointer<DesktopMenuQml>::create(path);
    }

    if (!qml->component.isReady()) {
        qWarning() << "Cannot load desktop context menu:" << qml->component.errors();
        return false;
    }

    auto *session = new DesktopMenu(menu, parent->window());
    session->m_qml = qml; // Open instances keep their component and engine alive.
    auto *anchor = new QQuickItem(parent->window()->contentItem());
    anchor->setParent(session);
    anchor->setPosition(anchor->parentItem()->mapFromGlobal(globalPos));
    anchor->setSize(QSizeF(1, 1)); // Wayland positions a popup relative to its parent item.
    QQmlEngine::setObjectOwnership(menu, QQmlEngine::CppOwnership);
    QObject *popup = qml->component.createWithInitialProperties({
        {QStringLiteral("parent"), QVariant::fromValue(anchor)},
        {QStringLiteral("presenter"), QVariant::fromValue(session)},
        {QStringLiteral("nativeMenu"), QVariant::fromValue(menu)},
    });
    if (!popup) {
        qWarning() << "Cannot create desktop context menu:" << qml->component.errors();
        delete session;
        return false;
    }
    session->m_popup = popup;
    if (QMetaObject::invokeMethod(popup, "open"))
        return true;

    session->m_root.clear();
    delete session;
    return false;
}

QVariantList DesktopMenu::actions(QObject *object)
{
    QVariantList result;
    auto *menu = qobject_cast<QMenu *>(object);
    if (!menu)
        return result;
    QAction *divider = nullptr;
    for (QAction *action : menu->actions()) {
        if (!action->isVisible())
            continue;
        QQmlEngine::setObjectOwnership(action, QQmlEngine::CppOwnership);
        if (action->isSeparator() && action->text().isEmpty()) {
            divider = action;
            continue;
        }
        if (divider && !result.isEmpty())
            result.append(QVariant::fromValue(divider));
        divider = nullptr;
        result.append(QVariant::fromValue(action));
    }
    return result;
}

QObject *DesktopMenu::submenu(QObject *object) const
{
    auto *action = qobject_cast<QAction *>(object);
    QMenu *menu = action ? action->menu() : nullptr;
    if (menu)
        QQmlEngine::setObjectOwnership(menu, QQmlEngine::CppOwnership);
    return menu;
}

bool DesktopMenu::separator(QObject *object) const
{
    auto *action = qobject_cast<QAction *>(object);
    return action && action->isSeparator();
}

QString DesktopMenu::shortcut(QObject *object) const
{
    auto *action = qobject_cast<QAction *>(object);
    return action ? action->shortcut().toString(QKeySequence::NativeText) : QString();
}

void DesktopMenu::prepare(QObject *object)
{
    if (auto *menu = qobject_cast<QMenu *>(object)) {
        menu->installEventFilter(this);
        Q_EMIT menu->aboutToShow();
    }
}

void DesktopMenu::closed(QObject *object)
{
    if (auto *menu = qobject_cast<QMenu *>(object)) {
        menu->removeEventFilter(this);
        if (menu == m_root) {
            m_root.clear();
            deleteLater();
        }
        Q_EMIT menu->aboutToHide();
    }
}

bool DesktopMenu::eventFilter(QObject *watched, QEvent *event)
{
    if ((event->type() == QEvent::ActionAdded || event->type() == QEvent::ActionRemoved
         || event->type() == QEvent::ActionChanged) && !m_queued.contains(watched)) {
        m_queued.insert(watched);
        QMetaObject::invokeMethod(this, [this, watched, menu = QPointer<QObject>(watched)] {
            m_queued.remove(watched);
            if (menu)
                Q_EMIT itemsChanged(menu);
        }, Qt::QueuedConnection);
    }
    return false;
}
