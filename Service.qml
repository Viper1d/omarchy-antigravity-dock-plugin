import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import qs.Commons
import qs.Commons as Commons
import qs.Ui

Item {
  id: root

  property var shell: null
  property var manifest: null

  readonly property string appId: "TUI.antigravity-dock"
  readonly property string scriptPath: decodeURIComponent(Qt.resolvedUrl("bin/toggle-agy").toString().replace(/^file:\/\//, ""))

  Commons.Translations {
    id: strings
    directory: Qt.resolvedUrl("i18n")
  }

  property int refreshTicks: 0
  Timer {
    id: postActionRefresh
    interval: 120
    repeat: true
    running: root.refreshTicks > 0
    onTriggered: {
      Hyprland.refreshToplevels()
      root.refreshTicks = Math.max(0, root.refreshTicks - 1)
    }
  }

  function runAction(action) {
    if (action !== "toggle" && action !== "new" && action !== "close") return
    Util.execArgv([root.scriptPath, action])
    root.refreshTicks = 8
  }

  IpcHandler {
    target: "viper1d.antigravity-dock"
    function toggle(): string {
      root.runAction("toggle")
      return "ok"
    }
    function newSession(): string {
      root.runAction("new")
      return "ok"
    }
    function close(): string {
      root.runAction("close")
      return "ok"
    }
  }

  Variants {
    model: Quickshell.screens

    delegate: PanelWindow {
      id: win
      required property var modelData
      screen: modelData

      Binding { target: win.contentItem; property: "LayoutMirroring.enabled"; value: Commons.I18n.rightToLeft }
      Binding { target: win.contentItem; property: "LayoutMirroring.childrenInherit"; value: true }

      readonly property var monitor: Hyprland.monitorFor(screen)
      readonly property var workspace: monitor ? monitor.activeWorkspace : null
      readonly property int workspaceId: workspace ? workspace.id : -1
      readonly property string workspaceName: workspace ? String(workspace.name) : ""
      readonly property bool lightTheme: Commons.Color.background.hslLightness > 0.5

      readonly property int barTop: {
        var r = monitor && monitor.lastIpcObject && monitor.lastIpcObject.reserved
          ? monitor.lastIpcObject.reserved : [0, 0, 0, 0]
        return r[1] || 0
      }

      readonly property int fullscreenMode: {
        var mode = 0
        var toplevels = Hyprland.toplevels.values
        for (var i = 0; i < toplevels.length; i++) {
          var tl = toplevels[i]
          if (!tl.workspace || tl.workspace.id !== workspaceId) continue
          var ipc = tl.lastIpcObject
          mode = Math.max(mode, ipc && ipc.fullscreen ? ipc.fullscreen : 0)
        }
        return mode
      }

      readonly property var agyToplevel: {
        var toplevels = Hyprland.toplevels.values
        for (var i = 0; i < toplevels.length; i++) {
          var ipc = toplevels[i].lastIpcObject
          if (ipc && ipc.class === root.appId) return toplevels[i]
        }
        return null
      }

      readonly property bool agyRunning: agyToplevel !== null

      readonly property bool agyVisible: {
        if (!agyToplevel) return false
        var ipc = agyToplevel.lastIpcObject
        if (ipc && ipc.workspace) {
          if (ipc.workspace.name !== undefined && String(ipc.workspace.name) === workspaceName) return true
          if (ipc.workspace.id !== undefined && ipc.workspace.id === workspaceId) return true
          return false
        }
        return agyToplevel.workspace && agyToplevel.workspace.id === workspaceId
      }

      readonly property var agyIpc: agyToplevel ? agyToplevel.lastIpcObject : null
      readonly property int ipcX: agyIpc && agyIpc.at ? Math.round(agyIpc.at[0]) : 0
      readonly property int ipcY: agyIpc && agyIpc.at ? Math.round(agyIpc.at[1]) : 0
      readonly property int ipcW: agyIpc && agyIpc.size ? Math.round(agyIpc.size[0]) : 0
      readonly property bool dockedInWindow: agyVisible && ipcW > 0

      // Track the prompt window's top-right corner while open so the docked
      // button follows moves and border resizes.
      Timer {
        interval: 120
        repeat: true
        running: win.agyVisible
        onTriggered: Hyprland.refreshToplevels()
      }

      readonly property int btnSize: dockedInWindow ? Style.space(28) : Style.space(34)
      readonly property int edgeGap: Style.space(10)
      readonly property int innerInset: Style.space(7)
      readonly property int menuGap: Style.spacing.sm
      property bool menuOpen: false

      readonly property real targetX: dockedInWindow
        ? Math.max(0, Math.min(win.width - btnSize, ipcX + ipcW - btnSize - innerInset))
        : Math.max(0, win.width - edgeGap - btnSize)
      readonly property real targetY: dockedInWindow
        ? Math.max(barTop, Math.min(win.height - btnSize, ipcY + innerInset))
        : (barTop + edgeGap)

      visible: fullscreenMode < 2
      color: "transparent"

      WlrLayershell.namespace: "omarchy-antigravity-dock"
      WlrLayershell.layer: WlrLayer.Top
      WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
      exclusionMode: ExclusionMode.Ignore
      exclusiveZone: 0

      anchors {
        top: true
        bottom: true
        left: true
        right: true
      }

      mask: Region {
        item: win.menuOpen ? panelBounds : buttonCard
      }

      Item {
        id: panelBounds
        x: Math.min(buttonCard.x, menuCard.x)
        y: buttonCard.y
        width: Math.max(buttonCard.width, menuCard.implicitWidth)
        height: buttonCard.height + win.menuGap + menuCard.implicitHeight
      }

      onVisibleChanged: if (!visible) menuOpen = false
      onWorkspaceIdChanged: menuOpen = false

      Timer {
        id: menuCloseTimer
        interval: 450
        onTriggered: {
          if (!btnMouse.containsMouse && !menuHover.hovered) win.menuOpen = false
        }
      }

      BorderSurface {
        id: buttonCard
        x: Math.round(win.targetX)
        y: Math.round(win.targetY)
        width: win.btnSize
        height: win.btnSize
        radius: win.dockedInWindow ? Math.max(0, Style.cornerRadius - 2) : Style.cornerRadius

        color: win.dockedInWindow
          ? (btnMouse.pressed ? Style.pressedFill : (btnMouse.containsMouse ? Style.hoverFill : "transparent"))
          : Util.alpha(
              Commons.Color.background,
              btnMouse.pressed ? 0.96 : (btnMouse.containsMouse ? 0.92 : 0.76)
            )

        borderSpec: win.dockedInWindow
          ? (btnMouse.containsMouse ? Border.flat(Util.alpha(Commons.Color.foreground, 0.25), Style.normalBorderWidth) : Border.none())
          : Border.flat(
              btnMouse.containsMouse ? Util.alpha(Commons.Color.foreground, 0.55) : Util.alpha(Commons.Color.foreground, 0.22),
              Style.normalBorderWidth
            )

        Behavior on x {
          NumberAnimation { duration: Style.duration(120); easing.type: Easing.OutCubic }
        }
        Behavior on y {
          NumberAnimation { duration: Style.duration(120); easing.type: Easing.OutCubic }
        }
        Behavior on width {
          NumberAnimation { duration: Style.duration(140); easing.type: Easing.OutCubic }
        }
        Behavior on height {
          NumberAnimation { duration: Style.duration(140); easing.type: Easing.OutCubic }
        }
        Behavior on color {
          ColorAnimation { duration: Style.duration(140); easing.type: Easing.OutCubic }
        }

        Image {
          id: icon
          anchors.centerIn: parent
          width: Math.round(buttonCard.width * (win.dockedInWindow ? 0.56 : 0.52))
          height: width
          source: Qt.resolvedUrl(win.lightTheme ? "assets/agy-light.svg" : "assets/agy.svg")
          sourceSize.width: Math.round(width * 2)
          sourceSize.height: Math.round(height * 2)
          fillMode: Image.PreserveAspectFit
          smooth: true
          scale: btnMouse.pressed ? 0.88 : 1.0
          opacity: btnMouse.containsMouse ? 1.0 : (win.dockedInWindow ? 0.78 : 0.86)
          Behavior on scale {
            NumberAnimation {
              duration: Style.duration(120)
              easing.type: Easing.Bezier
              easing.bezierCurve: Style.easeOut
            }
          }
          Behavior on opacity {
            NumberAnimation { duration: Style.duration(140); easing.type: Easing.OutCubic }
          }
        }

        // Accent indicator dot while a session is alive in the background.
        Rectangle {
          width: Style.space(5)
          height: width
          radius: width / 2
          anchors.right: parent.right
          anchors.bottom: parent.bottom
          anchors.margins: Style.space(4)
          visible: win.agyRunning && !win.dockedInWindow
          color: Commons.Color.accent
        }

        MouseArea {
          id: btnMouse
          anchors.fill: parent
          hoverEnabled: true
          acceptedButtons: Qt.LeftButton | Qt.RightButton
          cursorShape: Qt.PointingHandCursor
          onEntered: menuCloseTimer.stop()
          onExited: if (win.menuOpen) menuCloseTimer.restart()
          onClicked: function(mouse) {
            if (mouse.button === Qt.RightButton) {
              win.menuOpen = !win.menuOpen
            } else {
              win.menuOpen = false
              root.runAction("toggle")
            }
          }
        }
      }

      BorderSurface {
        id: menuCard
        anchors.top: buttonCard.bottom
        anchors.topMargin: win.menuGap
        anchors.right: buttonCard.right
        visible: win.menuOpen
        implicitWidth: menuCol.implicitWidth + Style.spacing.sm * 2 + borderLeft + borderRight
        implicitHeight: menuCol.implicitHeight + Style.spacing.sm * 2 + borderTop + borderBottom
        radius: Style.cornerRadius
        color: Util.alpha(Commons.Color.background, 0.94)
        borderSpec: Border.flat(Util.alpha(Commons.Color.foreground, 0.25), Style.normalBorderWidth)

        HoverHandler {
          id: menuHover
          onHoveredChanged: {
            if (hovered) menuCloseTimer.stop()
            else if (win.menuOpen) menuCloseTimer.restart()
          }
        }

        Column {
          id: menuCol
          anchors.centerIn: parent
          spacing: Style.spacing.xxs

          Repeater {
            model: [
              { label: win.agyVisible ? strings.t("menu.hide") : strings.t("menu.open"), action: "toggle", enabled: true },
              { label: strings.t("menu.new"), action: "new", enabled: true },
              { label: strings.t("menu.close"), action: "close", enabled: win.agyRunning }
            ]

            delegate: Rectangle {
              id: row
              required property var modelData
              visible: modelData.enabled
              width: Math.max(Style.space(132), rowLabel.implicitWidth + Style.spacing.xl * 2)
              height: visible ? Style.spacing.popupRowHeight : 0
              radius: Math.max(0, Style.cornerRadius - Style.spacing.xs)
              color: rowMouse.containsMouse ? Style.hoverFill : "transparent"

              PlainText {
                id: rowLabel
                anchors.verticalCenter: parent.verticalCenter
                anchors.left: parent.left
                anchors.leftMargin: Style.spacing.md
                text: row.modelData.label
                color: Commons.Color.popups.text
                font.family: Style.font.family
                font.pixelSize: Style.font.body
              }

              MouseArea {
                id: rowMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                  win.menuOpen = false
                  root.runAction(row.modelData.action)
                }
              }
            }
          }
        }
      }
    }
  }
}
