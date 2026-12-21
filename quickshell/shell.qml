import Quickshell
import Quickshell.Io
import QtQuick

// Cleamshin island entry point.
ShellRoot {
    Variants {
        model: Quickshell.screens

        Wallpaper {
            property var modelData
            screen: modelData
        }
    }

    Variants {
        model: Quickshell.screens

        Bar {
            property var modelData
            screen: modelData
        }
    }

    Variants {
        model: Quickshell.screens

        Dock {
            property var modelData
            screen: modelData
        }
    }

    Variants {
        model: Quickshell.screens

        UnlockFade {
            property var modelData
            screen: modelData
        }
    }

    Variants {
        model: Quickshell.screens

        Osd {
            property var modelData
            screen: modelData
        }
    }

    SettingsWindow {
        id: settingsWindow
    }

    IpcHandler {
        target: "cleamshin"

        function toggleSettings(): void {
            settingsWindow.settingsOpen = !settingsWindow.settingsOpen;
        }

        function openSettings(page: string): void {
            settingsWindow.settingsOpen = true;
            settingsWindow.page = page;
        }

        function openIsland(page: string): void {
            Theme.requestIslandPage(page);
        }

        function toggleMenu(): void {
            Theme.requestMenuToggle();
        }

        function toggleDock(): void {
            Theme.setDockEnabled(!Theme.dockEnabled);
        }
    }
}
