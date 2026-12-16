#pragma once

#include <QPointer>
#include <QQuickItem>
#include <qqmlintegration.h>

class WindowBlur;

class PopupBlur : public QQuickItem {
    Q_OBJECT
    QML_ELEMENT
    Q_PROPERTY(int radius MEMBER m_radius NOTIFY radiusChanged)
    Q_PROPERTY(bool popupOnly MEMBER m_popupOnly NOTIFY popupOnlyChanged)
public:
    explicit PopupBlur(QQuickItem *parent = nullptr);
    ~PopupBlur() override;

signals:
    void radiusChanged();
    void popupOnlyChanged();

private:
    friend class WindowBlur;
    void updateWindow();
    QRegion visibleRegion(const QRect &windowBounds) const;

    QPointer<WindowBlur> m_windowBlur;
    int m_radius = 0;
    bool m_popupOnly = true;
};
