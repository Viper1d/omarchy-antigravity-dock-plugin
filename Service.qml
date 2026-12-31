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
  readonly property string stateDir: Quickshell.env("XDG_STATE_HOME") || (Commons.Color.home + "/.local/state")

  // Per-screen saved desktop button positions: { "<screenName>": { x, y, size } }
  property var savedPositions: ({})

  FileView {
    id: positionFile
    path: root.stateDir + "/omarchy/antigravity-dock-position.json"
    atomicWrites: true
    printErrors: false
    onLoaded: root.loadPositions(text())
    onLoadFailed: root.savedPositions = ({})
  }

  function loadPositions(raw) {
    try {
      var parsed = JSON.parse(raw || "{}")
      if (!parsed || typeof parsed !== "object" || Array.isArray(parsed)) {
        root.savedPositions = ({})
        return
      }
      var clean = {}
      var keys = Object.keys(parsed)
      for (var i = 0; i < keys.length && i < 16; i++) {
        var k = String(keys[i])
        var v = parsed[k]
        if (v && typeof v === "object" && typeof v.x === "number" && typeof v.y === "number" && isFinite(v.x) && isFinite(v.y)) {
          var entry = { x: Math.round(v.x), y: Math.round(v.y) }
          if (typeof v.size === "number" && isFinite(v.size) && v.size >= 16 && v.size <= 256) {
            entry.size = Math.round(v.size)
          }
          clean[k] = entry
        }
      }
      root.savedPositions = clean
    } catch (e) {
      root.savedPositions = ({})
    }
  }

  function savePosition(screenName, x, y, size) {
    if (!screenName) return
    var next = Object.assign({}, root.savedPositions)
    next[screenName] = { x: Math.round(x), y: Math.round(y), size: Math.round(size || 40) }
    root.savedPositions = next
    positionFile.setText(JSON.stringify(next) + "\n")
  }

  function resetPosition(screenName) {
    if (!screenName || !root.savedPositions[screenName]) return
    var next = Object.assign({}, root.savedPositions)
    delete next[screenName]
    root.savedPositions = next
    positionFile.setText(JSON.stringify(next) + "\n")
  }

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

  readonly property string instanceToken: String(Date.now()) + "-" + String(Math.floor(Math.random() * 1000000000))
  readonly property string teardownLua: 'local tok = "' + instanceToken + '"; _G._viper1d_antigravity_dock_revoked = _G._viper1d_antigravity_dock_revoked or {}; _G._viper1d_antigravity_dock_revoked[tok] = true; local st = _G._viper1d_antigravity_dock; if not st or st.token ~= tok then return end; st.active = false; if st.subs then for _, sub in ipairs(st.subs) do if sub and type(sub.remove) == "function" then pcall(sub.remove, sub) end end end; if st.esc_bind and tostring(st.esc_bind) ~= "HL.Keybind(expired)" then pcall(st.esc_bind.set_enabled, st.esc_bind, false) end; _G._viper1d_antigravity_dock = nil'

  function runAction(action) {
    if (action !== "toggle" && action !== "new" && action !== "close" && action !== "init-hypr") return
    Util.execArgv([root.scriptPath, action, root.instanceToken])
    if (action !== "init-hypr") root.refreshTicks = 8
  }

  Component.onCompleted: root.runAction("init-hypr")
  Component.onDestruction: Quickshell.execDetached(["hyprctl", "eval", root.teardownLua])

  Connections {
    target: Hyprland
    function onRawEvent(event) {
      if (event && event.name === "configreloaded") {
        root.runAction("init-hypr")
      }
    }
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

      readonly property string screenName: screen && screen.name ? String(screen.name) : "default"
      readonly property var monitor: Hyprland.monitorFor(screen)
      readonly property var workspace: monitor ? monitor.activeWorkspace : null
      readonly property int workspaceId: workspace ? workspace.id : -1
      readonly property string workspaceName: workspace ? String(workspace.name) : ""
      readonly property bool lightTheme: Commons.Color.background.hslLightness > 0.5

      readonly property var reservedEdges: monitor && monitor.lastIpcObject && monitor.lastIpcObject.reserved
        ? monitor.lastIpcObject.reserved : [0, 0, 0, 0]
      readonly property int barLeft: Math.max(0, Math.round(reservedEdges[0] || 0))
      readonly property int barTop: Math.max(0, Math.round(reservedEdges[1] || 0))
      readonly property int barRight: Math.max(0, Math.round(reservedEdges[2] || 0))
      readonly property int barBottom: Math.max(0, Math.round(reservedEdges[3] || 0))
      readonly property int monX: monitor ? Math.round(monitor.x) : 0
      readonly property int monY: monitor ? Math.round(monitor.y) : 0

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
      readonly property int ipcX: agyIpc && agyIpc.at ? Math.round(agyIpc.at[0]) - monX : 0
      readonly property int ipcY: agyIpc && agyIpc.at ? Math.round(agyIpc.at[1]) - monY : 0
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

      // Drag state for freely repositioning the desktop button with left-click drag.
      property bool dragging: false
      property real dragX: 0
      property real dragY: 0
      property real pressGlobalX: 0
      property real pressGlobalY: 0
      property real startBtnX: 0
      property real startBtnY: 0

      readonly property var savedPos: root.savedPositions[screenName] || null
      readonly property bool hasCustomPos: savedPos !== null

      readonly property real minBtnX: barLeft
      readonly property real maxBtnX: Math.max(barLeft, win.width - barRight - btnSize)
      readonly property real minBtnY: barTop
      readonly property real maxBtnY: Math.max(barTop, win.height - barBottom - btnSize)

      readonly property real desktopX: hasCustomPos
        ? Math.max(minBtnX, Math.min(maxBtnX, savedPos.x))
        : Math.max(minBtnX, Math.min(maxBtnX, win.width - barRight - edgeGap - btnSize))
      readonly property real desktopY: hasCustomPos
        ? Math.max(minBtnY, Math.min(maxBtnY, savedPos.y))
        : Math.max(minBtnY, Math.min(maxBtnY, barTop + edgeGap))

      readonly property real targetX: dragging
        ? dragX
        : (dockedInWindow
            ? Math.max(minBtnX, Math.min(maxBtnX, ipcX + ipcW - btnSize - innerInset))
            : desktopX)
      readonly property real targetY: dragging
        ? dragY
        : (dockedInWindow
            ? Math.max(minBtnY, Math.min(maxBtnY, ipcY + innerInset))
            : desktopY)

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
        y: Math.min(buttonCard.y, menuCard.y)
        width: Math.max(buttonCard.x + buttonCard.width, menuCard.x + menuCard.implicitWidth) - x
        height: Math.max(buttonCard.y + buttonCard.height, menuCard.y + menuCard.implicitHeight) - y
      }

      onVisibleChanged: if (!visible) { menuOpen = false; dragging = false }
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
        borderSpec: Border.none()

        color: win.dockedInWindow
          ? (btnMouse.pressed ? Style.pressedFill : (btnMouse.containsMouse ? Style.hoverFill : "transparent"))
          : Util.alpha(
              Commons.Color.background,
              btnMouse.pressed || win.dragging ? 0.92 : (btnMouse.containsMouse ? 0.86 : 0.72)
            )

        Behavior on x {
          enabled: !win.dragging
          NumberAnimation { duration: Style.duration(120); easing.type: Easing.OutCubic }
        }
        Behavior on y {
          enabled: !win.dragging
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
          scale: btnMouse.pressed && !win.dragging ? 0.88 : 1.0
          opacity: btnMouse.containsMouse || win.dragging ? 1.0 : (win.dockedInWindow ? 0.78 : 0.88)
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
          cursorShape: win.dragging ? Qt.ClosedHandCursor : Qt.PointingHandCursor

          property bool leftDown: false
          property bool movedBeyondThreshold: false

          onEntered: menuCloseTimer.stop()
          onExited: if (win.menuOpen) menuCloseTimer.restart()

          onPressed: function(mouse) {
            if (mouse.button === Qt.RightButton) {
              win.menuOpen = !win.menuOpen
              return
            }
            if (mouse.button === Qt.LeftButton) {
              leftDown = true
              movedBeyondThreshold = false
              var pt = mapToItem(win.contentItem, mouse.x, mouse.y)
              win.pressGlobalX = pt.x
              win.pressGlobalY = pt.y
              win.startBtnX = buttonCard.x
              win.startBtnY = buttonCard.y
            }
          }

          onPositionChanged: function(mouse) {
            if (!leftDown || win.dockedInWindow) return
            var pt = mapToItem(win.contentItem, mouse.x, mouse.y)
            var dx = pt.x - win.pressGlobalX
            var dy = pt.y - win.pressGlobalY
            if (!movedBeyondThreshold && (dx * dx + dy * dy) >= 25) {
              movedBeyondThreshold = true
              win.menuOpen = false
              win.dragging = true
            }
            if (movedBeyondThreshold) {
              win.dragX = Math.max(win.minBtnX, Math.min(win.maxBtnX, Math.round(win.startBtnX + dx)))
              win.dragY = Math.max(win.minBtnY, Math.min(win.maxBtnY, Math.round(win.startBtnY + dy)))
            }
          }

          onReleased: function(mouse) {
            if (mouse.button !== Qt.LeftButton || !leftDown) return
            leftDown = false
            if (movedBeyondThreshold) {
              var finalX = win.dragX
              var finalY = win.dragY
              win.dragging = false
              movedBeyondThreshold = false
              root.savePosition(win.screenName, finalX, finalY, win.btnSize)
            } else {
              win.menuOpen = false
              root.runAction("toggle")
            }
          }

          onCanceled: {
            leftDown = false
            movedBeyondThreshold = false
            win.dragging = false
          }
        }
      }

      BorderSurface {
        id: menuCard
        readonly property real minMenuX: win.barLeft + win.edgeGap
        readonly property real maxMenuX: Math.max(minMenuX, win.width - win.barRight - implicitWidth - win.edgeGap)
        readonly property real minMenuY: win.barTop + win.edgeGap
        readonly property real maxMenuY: Math.max(minMenuY, win.height - win.barBottom - implicitHeight - win.edgeGap)
        readonly property bool openAbove: (buttonCard.y + buttonCard.height + win.menuGap + implicitHeight) > (win.height - win.barBottom - win.edgeGap)
        x: Math.max(minMenuX, Math.min(maxMenuX, buttonCard.x + buttonCard.width - implicitWidth))
        y: openAbove
          ? Math.max(minMenuY, buttonCard.y - win.menuGap - implicitHeight)
          : Math.min(maxMenuY, buttonCard.y + buttonCard.height + win.menuGap)
        visible: win.menuOpen
        implicitWidth: menuCol.implicitWidth + Style.spacing.sm * 2 + borderLeft + borderRight
        implicitHeight: menuCol.implicitHeight + Style.spacing.sm * 2 + borderTop + borderBottom
        radius: Style.cornerRadius
        color: Commons.Color.popups.background
        borderSpec: Border.surfaceSpec("popups", "border", Commons.Color.popups.border, Style.normalBorderWidth)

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
              { label: strings.t("menu.close"), action: "close", enabled: win.agyRunning },
              { label: strings.t("menu.resetPos"), action: "resetPos", enabled: win.hasCustomPos && !win.dockedInWindow }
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
                  if (row.modelData.action === "resetPos") {
                    root.resetPosition(win.screenName)
                  } else {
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
}
