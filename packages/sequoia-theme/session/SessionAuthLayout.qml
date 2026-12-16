import QtQml

QtObject {
    id: layout

    required property real screenHeight
    required property real bottomEdge
    readonly property real gap: 8
    readonly property real authCenter: Math.min(Math.round(screenHeight * SessionStyle.layout.authCenter),
        bottomEdge - gap - SessionStyle.layout.authHeight / 2)
    readonly property real nameCenter: Math.min(Math.round(screenHeight * SessionStyle.layout.accountNameCenter), authCenter)
    readonly property real avatarCenter: Math.min(Math.round(screenHeight * SessionStyle.layout.avatarCenter),
        Math.min(nameCenter - SessionStyle.layout.accountNameSize / 2, authCenter - SessionStyle.layout.authHeight / 2)
            - gap - SessionStyle.layout.avatarSize / 2)

    function centerIn(item, form) {
        let center = item.height / 2;
        for (let child = item; child && child !== form; child = child.parent) {
            center += child.y;
        }
        return center;
    }
}
