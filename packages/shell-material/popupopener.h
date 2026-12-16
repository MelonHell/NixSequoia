#pragma once

#include <QPointer>
#include <QQuickItem>
#include <qqmlintegration.h>

class PopupOpener : public QQuickItem
{
    Q_OBJECT
    QML_ELEMENT
    Q_PROPERTY(QQuickItem *opener MEMBER m_opener FINAL)
    Q_PROPERTY(bool active READ active WRITE setActive NOTIFY activeChanged FINAL)

public:
    using QQuickItem::QQuickItem;
    bool active() const;
    void setActive(bool active);

signals:
    void activeChanged();
    void pressed();

protected:
    bool eventFilter(QObject *watched, QEvent *event) override;

private:
    QPointer<QQuickItem> m_opener;
    bool m_active = false;
};
