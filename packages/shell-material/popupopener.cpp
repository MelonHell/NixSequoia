#include "popupopener.h"

#include <QCoreApplication>
#include <QMouseEvent>
#include <QQuickWindow>
#include <QRectF>

bool PopupOpener::active() const
{
    return m_active;
}

void PopupOpener::setActive(bool active)
{
    if (m_active == active) {
        return;
    }
    m_active = active;
    if (auto *app = QCoreApplication::instance()) {
        if (active) {
            app->installEventFilter(this);
        } else {
            app->removeEventFilter(this);
        }
    }
    emit activeChanged();
}

bool PopupOpener::eventFilter(QObject *watched, QEvent *event)
{
    if (!m_opener || !m_opener->window() || !m_opener->isVisible() || !window() || window()->type() != Qt::Popup
        || (event->type() != QEvent::MouseButtonPress && event->type() != QEvent::MouseButtonDblClick)) {
        return false;
    }
    const auto *mouse = static_cast<QMouseEvent *>(event);
    if (mouse->button() != Qt::LeftButton) {
        return false;
    }
    // Never hijack clicks inside the popup itself if Wayland slid the popup over its opener.
    if (watched == window() && QRectF(QPointF(), window()->size()).contains(mouse->position())) {
        return false;
    }
    if (!m_opener->contains(m_opener->mapFromGlobal(mouse->globalPosition()))) {
        return false;
    }

    // A submenu gets the press first when it has the active popup grab.
    for (auto *target = qobject_cast<QWindow *>(watched); target; target = target->transientParent()) {
        if (target == window()) {
            event->accept();
            emit pressed();
            return true;
        }
    }
    return false;
}
