import QtQuick
import ".."

// Bar text, vertically centered so it lines up with icons
Text {
    height: Theme.barHeight
    color: Theme.text
    font.family: Theme.font
    font.pixelSize: Theme.fontSize
    verticalAlignment: Text.AlignVCenter
}
