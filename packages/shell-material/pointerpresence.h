#pragma once

#include <QPointer>
#include <QQuickItem>
#include <qqmlintegration.h>

class QQuickWindow;

class PointerPresence : public QQuickItem
{
    Q_OBJECT
    QML_ELEMENT
    Q_PROPERTY(bool hovered READ hovered NOTIFY hoveredChanged FINAL)

public:
    explicit PointerPresence(QQuickItem *parent = nullptr);
    ~PointerPresence() override;
    bool hovered() const;
    Q_INVOKABLE void retainHover();

signals:
    void hoveredChanged();

protected:
    bool eventFilter(QObject *watched, QEvent *event) override;

private:
    void trackWindow(QQuickWindow *window);
    void setHovered(bool hovered);

    QPointer<QQuickWindow> m_window;
    QMetaObject::Connection m_windowDestroyed;
    bool m_hovered = false;
};
