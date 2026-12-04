// Imagen con esquinas redondeadas (o circulo) que funciona tambien con el renderizado por software:
// se tapa el sobrante de las esquinas con un anillo del color del fondo.
import QtQuick

Item {
    id: r
    property alias source: img.source
    property real radiusPx: 10
    property color ring: "#07060d"
    property color outline: "transparent"
    property real outlineW: 0
    readonly property real b: Math.max(1, radiusPx * 0.55)

    Image {
        id: img
        anchors.fill: parent
        fillMode: Image.PreserveAspectCrop
        smooth: true
        asynchronous: true
        sourceSize.width: 256
        sourceSize.height: 256
    }
    Rectangle {
        anchors.centerIn: parent
        width: r.width + 2 * r.b
        height: r.height + 2 * r.b
        radius: r.radiusPx + r.b
        color: "transparent"
        border.width: r.b
        border.color: r.ring
    }
    Rectangle {
        anchors.fill: parent
        radius: r.radiusPx
        color: "transparent"
        border.width: r.outlineW
        border.color: r.outline
    }
}
