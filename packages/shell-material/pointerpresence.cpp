#include "pointerpresence.h"

#include <QEvent>
#include <QMouseEvent>
#include <QQuickWindow>

PointerPresence::PointerPresence(QQuickItem *parent)
    : QQuickItem(parent)
{
    connect(this, &QQuickItem::windowChanged, this, &PointerPresence::trackWindow);
    trackWindow(window());
}

PointerPresence::~PointerPresence()
{
    disconnect(this, &QQuickItem::windowChanged, this, &PointerPresence::trackWindow);
    disconnect(m_windowDestroyed);
    if (m_window) {
        m_window->removeEventFilter(this);
    }
}

bool PointerPresence::hovered() const
{
    return m_hovered;
}

void PointerPresence::retainHover()
{
    setHovered(m_window && m_window->isVisible());
}

void PointerPresence::trackWindow(QQuickWindow *window)
{
    if (m_window == window) {
        return;
    }
    if (m_window) {
        m_window->removeEventFilter(this);
    }
    disconnect(m_windowDestroyed);
    setHovered(false);
    m_window = window;
    if (m_window) {
        m_window->installEventFilter(this);
        m_windowDestroyed = connect(m_window, &QObject::destroyed, this, [this] { setHovered(false); });
    }
}

void PointerPresence::setHovered(bool hovered)
{
    if (m_hovered != hovered) {
        m_hovered = hovered;
        emit hoveredChanged();
    }
}

bool PointerPresence::eventFilter(QObject *watched, QEvent *event)
{
    switch (event->type()) {
    case QEvent::Enter:
        setHovered(contains(mapFromScene(static_cast<QEnterEvent *>(event)->position())));
        break;
    case QEvent::MouseMove:
    case QEvent::MouseButtonPress:
    case QEvent::MouseButtonDblClick:
    case QEvent::MouseButtonRelease: {
        const auto *mouse = static_cast<QMouseEvent *>(event);
        if (mouse->pointingDevice()->pointerType() != QPointingDevice::PointerType::Finger) {
            setHovered(contains(mapFromScene(mouse->position())));
        }
        break;
    }
    case QEvent::Hide:
    case QEvent::Leave:
        setHovered(false);
        break;
    default:
        break;
    }
    return QQuickItem::eventFilter(watched, event);
}
