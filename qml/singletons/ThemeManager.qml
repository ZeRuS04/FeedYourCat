pragma Singleton

import QtQuick
import QtCore

QtObject {
    id: root

    readonly property var defaultTheme: __darkTheme
    readonly property var currentTheme: {
        switch (currentThemeIndex) {
            case 0: return __lightTheme;
            case 1: return __darkTheme;
            default: return __darkTheme;
        }
    }
    // 0 = follow the system color scheme, 1 = light, 2 = dark
    property int themeMode: 0
    readonly property bool followsSystem: themeMode === 0
    readonly property bool systemIsDark: Qt.styleHints.colorScheme === Qt.ColorScheme.Dark
    // 0 = light, 1 = dark; updates live when the system scheme changes
    readonly property int currentThemeIndex: followsSystem ? (systemIsDark ? 1 : 0)
                                                           : (themeMode === 2 ? 1 : 0)
    property var __lightTheme: null
    property var __darkTheme: null

    property Settings settings: Settings {
        property alias themeMode: root.themeMode
    }

    property ListModel themesModel: ListModel {
        ListElement {
            text: qsTr("Light Theme")
            value: "Light_Theme"
        }
        ListElement {
            text: qsTr("Dark Theme")
            value: "Dark_Theme"
        }
    }

    function init() {
        loadLightTheme();
        loadDarkSpaceTheme();
    }

    function loadLightTheme() {
        var component = Qt.createComponent("../themes/LightTheme.qml");
        if (component.status === Component.Ready) {
            root.__lightTheme = component.createObject(root);
        } else {
            console.error('Default theme loading error', component.errorString())
        }
    }

    function loadDarkSpaceTheme() {
        var component = Qt.createComponent("../themes/DarkTheme.qml");
        if (component.status === Component.Ready) {
            root.__darkTheme = component.createObject(root);
        } else {
            console.error('Dark Space theme loading error', component.errorString())
        }
    }

    Component.onCompleted: init()

}

