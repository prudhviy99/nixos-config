import QtQuick
import ".."

// Nerd Font glyph, vertically centered in the bar
Text {
    height: Theme.barHeight
    color: Theme.text
    font.family: Theme.font
    font.pixelSize: Theme.iconSize
    verticalAlignment: Text.AlignVCenter
    horizontalAlignment: Text.AlignHCenter
}
