import QtQuick
import QtQuick.Shapes

// A concave corner, like the ones the shell's frame uses. Unrotated it fills
// the top-left corner of its box.
Shape {
    id: root

    property real size: 18
    property color color: "black"

    width: size
    height: size
    preferredRendererType: Shape.CurveRenderer

    ShapePath {
        strokeWidth: -1
        fillColor: root.color

        PathLine { x: root.size; y: 0 }
        PathArc {
            x: 0
            y: root.size
            radiusX: root.size
            radiusY: root.size
            direction: PathArc.Counterclockwise
        }
        PathLine { x: 0; y: 0 }
    }
}
