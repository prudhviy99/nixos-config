//@ pragma UseQApplication
import QtQuick
import Quickshell

// Entry point: one bar per monitor. Run with `qs -p ~/.config/quickshell`.
ShellRoot {
    Variants {
        model: Quickshell.screens
        Bar {}
    }
}
