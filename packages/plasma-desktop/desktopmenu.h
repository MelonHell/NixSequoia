#pragma once

#include <QObject>
#include <QPointer>
#include <QSet>
#include <QSharedPointer>
#include <QVariantList>

class DesktopMenuQml;
class QMenu;
class QQuickItem;

// Plasma owns the actions and constructs their menus. Present them in the
// desktop window using the same Qt Quick controls as the Quickshell menu bar.
class DesktopMenu : public QObject
{
    Q_OBJECT
public:
    ~DesktopMenu() override;
    static bool open(QMenu *menu, QQuickItem *parent, const QPoint &globalPos);
    Q_INVOKABLE QVariantList actions(QObject *menu);
    Q_INVOKABLE QObject *submenu(QObject *action) const;
    Q_INVOKABLE bool separator(QObject *action) const;
    Q_INVOKABLE QString shortcut(QObject *action) const;
    Q_INVOKABLE void prepare(QObject *menu);
    Q_INVOKABLE void closed(QObject *menu);

Q_SIGNALS:
    void itemsChanged(QObject *menu);

private:
    explicit DesktopMenu(QMenu *root, QObject *parent);
    bool eventFilter(QObject *watched, QEvent *event) override;
    QPointer<QMenu> m_root;
    QPointer<QObject> m_popup;
    QSet<QObject *> m_queued;
    QSharedPointer<DesktopMenuQml> m_qml;
};
