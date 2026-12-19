#include "popupblur.h"

#include <algorithm>
#include <cmath>
#include <KWindowEffects>
#include <QPointer>
#include <QQuickWindow>
#include <QRegion>
#include <QSet>

class WindowBlur : public QObject {
    Q_OBJECT

public:
    explicit WindowBlur(QQuickWindow *window)
        : QObject(window)
        , m_window(window)
    {
        connect(window, &QWindow::visibleChanged, this, [this](bool visible) {
            if (!visible) applyRegion({});
            else scheduleUpdate();
        });
        connect(window, &QWindow::widthChanged, this, &WindowBlur::scheduleUpdate);
        connect(window, &QWindow::heightChanged, this, &WindowBlur::scheduleUpdate);
    }

    void add(PopupBlur *item)
    {
        if (!m_window) return;
        if (m_items.isEmpty()) {
            // Assemble the region after Qt has laid out the frame. This also sees
            // ancestor movements during Flickable scrolling without polling.
            m_frame = connect(m_window, &QQuickWindow::afterAnimating, this, &WindowBlur::updateRegion);
        }
        m_items.insert(item);
        m_window->update();
    }

    void remove(PopupBlur *item)
    {
        m_items.remove(item);
        if (m_items.isEmpty()) {
            disconnect(m_frame);
            applyRegion({});
        } else if (m_window && m_window->isVisible()) {
            m_window->update();
        }
    }

private:
    void scheduleUpdate()
    {
        if (m_window && m_window->isVisible() && !m_items.isEmpty()) {
            updateRegion();
            m_window->update();
        }
    }

    void updateRegion()
    {
        if (!m_window || !m_window->isVisible()) return;

        QRegion combined;
        const QRect bounds(QPoint(), m_window->size());
        for (const auto *item : std::as_const(m_items)) {
            combined |= item->visibleRegion(bounds);
        }
        applyRegion(combined);
    }

    void applyRegion(const QRegion &region)
    {
        if (region == m_region) return;

        m_region = region;
        if (!m_window) return;
        // An enabled empty region means whole-window blur in KWindowEffects.
        KWindowEffects::enableBlurBehind(m_window, !region.isEmpty(), region);
    }

    QPointer<QQuickWindow> m_window;
    QSet<PopupBlur *> m_items;
    QMetaObject::Connection m_frame;
    QRegion m_region;
};

PopupBlur::PopupBlur(QQuickItem *parent)
    : QQuickItem(parent)
{
    connect(this, &QQuickItem::windowChanged, this, &PopupBlur::updateWindow);
    connect(this, &QQuickItem::visibleChanged, this, &PopupBlur::updateWindow);
    connect(this, &PopupBlur::popupOnlyChanged, this, &PopupBlur::updateWindow);
    connect(this, &PopupBlur::radiusChanged, this, [this] {
        if (m_windowBlur && window()) window()->update();
    });
    updateWindow();
}

PopupBlur::~PopupBlur()
{
    if (m_windowBlur) m_windowBlur->remove(this);
}

void PopupBlur::updateWindow()
{
    auto *scene = window();
    // Menu backgrounds can be temporarily parented to the main window.
    // They should only affect their own popup.
    WindowBlur *next = nullptr;
    if (scene && isVisible() && (!m_popupOnly || scene->type() == Qt::Popup)) {
        next = scene->findChild<WindowBlur *>(Qt::FindDirectChildrenOnly);
        if (!next) next = new WindowBlur(scene);
    }

    if (next == m_windowBlur) return;
    if (m_windowBlur) m_windowBlur->remove(this);
    m_windowBlur = next;
    if (m_windowBlur) m_windowBlur->add(this);
}

static QRegion mapRegion(const QQuickItem *item, QPolygonF polygon)
{
    for (auto &point : polygon) {
        point = item->mapToScene(point);
    }
    return QRegion(polygon.toPolygon());
}

QRegion PopupBlur::visibleRegion(const QRect &windowBounds) const
{
    if (!isVisible() || opacity() <= 0 || boundingRect().isEmpty()) return {};

    QRegion clip(windowBounds);
    const auto bounds = mapRectToScene(boundingRect()).toAlignedRect();
    for (auto *ancestor = parentItem(); ancestor; ancestor = ancestor->parentItem()) {
        if (ancestor->opacity() <= 0) return {};
        if (ancestor->clip()) {
            clip &= mapRegion(ancestor, QPolygonF(ancestor->boundingRect()));
            if (!clip.intersects(bounds)) return {};
        }
    }
    if (!clip.intersects(bounds)) return {};

    const QRectF sceneRect = mapRectToScene(boundingRect()).adjusted(0.5, 0.5, -0.5, -0.5);
    const QRect rect = sceneRect.toRect();
    if (rect.isEmpty()) return {};

    const qreal r = std::min<qreal>(std::max<qreal>(0.0, m_radius), std::min(rect.width(), rect.height()) * 0.5);
    if (r <= 0.5) return QRegion(rect) & clip;

    const int cornerRows = std::min(rect.height() / 2, static_cast<int>(std::ceil(r)));
    QRegion rounded;
    if (rect.height() > 2 * cornerRows) {
        rounded |= QRect(rect.left(), rect.top() + cornerRows, rect.width(), rect.height() - 2 * cornerRows);
    }
    for (int i = 0; i < cornerRows; ++i) {
        const qreal dy = r - (i + 0.25);
        const qreal dx = dy > 0.0 ? std::sqrt(std::max<qreal>(0.0, r * r - dy * dy)) : r;
        const int inset = static_cast<int>(std::ceil(r - dx));
        const int w = rect.width() - 2 * inset;
        if (w <= 0) continue;
        rounded |= QRect(rect.left() + inset, rect.top() + i, w, 1);
        rounded |= QRect(rect.left() + inset, rect.bottom() - i, w, 1);
    }
    return rounded & clip;
}

#include "popupblur.moc"
