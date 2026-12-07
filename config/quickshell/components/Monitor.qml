import QtQuick

Item {
  id: root

  required property string icon
  property real value: 0
  property string text: `${Math.round(value)}%`
  property real warnAt: Colors.warnAt
  property real critAt: Colors.critAt
  property bool lowIsBad: false
  property var history: []

  property var styles: ["graph", "text", "circle"]
  property string style: styles[0]

  readonly property bool isGraph: style === "graph"
  readonly property bool isCircle: style === "circle"
  readonly property bool showsInlineText: style === "text"
  readonly property bool tipEnabled: !showsInlineText

  readonly property int maxSamples: 40
  readonly property int fadePx: 64
  readonly property int graphWidth: 84

  readonly property string level: root.lowIsBad
    ? Colors.levelLow(value, warnAt, critAt)
    : Colors.level(value, warnAt, critAt)
  readonly property color textColor: showsInlineText
    ? Colors.foreground(level)
    : Colors.get("primary", "#ffffff")
  readonly property color plotColor: Colors.accent(level)

  implicitWidth: isGraph
    ? graphWidth
    : isCircle ? circleMetric.implicitWidth : textRow.implicitWidth
  implicitHeight: 40

  function pushSample(v) {
    root.value = v;
    const next = root.history.concat([v]);
    root.history = next.length > maxSamples ? next.slice(next.length - maxSamples) : next;
    if (isGraph)
      graph.requestPaint();
  }

  function cycleStyle() {
    const i = Math.max(0, styles.indexOf(style));
    style = styles[(i + 1) % styles.length];
  }

  onStyleChanged: if (isGraph) graph.requestPaint()
  onPlotColorChanged: if (isGraph) graph.requestPaint()

  Pill {
    id: graphPill
    visible: root.isGraph
    anchors.fill: parent
    icon: root.icon
    value: root.value
    warnAt: root.warnAt
    critAt: root.critAt
    lowIsBad: root.lowIsBad
    tint: Colors.accent(root.level)

    Canvas {
      id: graph
      parent: graphPill.contentItem
      anchors.fill: parent

      onPaint: {
        const ctx = getContext("2d");
        ctx.reset();
        const samples = root.history;
        if (samples.length === 0)
          return;

        const w = width;
        const h = height;
        const n = root.maxSamples;
        const c = Qt.color(root.plotColor);
        const fadePx = Math.min(root.fadePx, w);
        const xAt = i => (i / (n - 1)) * w;
        const yAt = v => h - (Math.min(100, Math.max(0, v)) / 100) * h;

        const makeFade = maxAlpha => {
          const grad = ctx.createLinearGradient(0, 0, fadePx, 0);
          for (let i = 0; i <= 10; i++) {
            const t = i / 10;
            const eased = t * t * (3 - 2 * t);
            grad.addColorStop(t, Qt.rgba(c.r, c.g, c.b, eased * maxAlpha));
          }
          return grad;
        };

        ctx.beginPath();
        ctx.moveTo(xAt(0), h);
        for (let i = 0; i < samples.length; i++)
          ctx.lineTo(xAt(i), yAt(samples[i]));
        ctx.lineTo(xAt(samples.length - 1), h);
        ctx.closePath();
        ctx.fillStyle = makeFade(0.5);
        ctx.fill();

        ctx.beginPath();
        ctx.moveTo(xAt(0), yAt(samples[0]));
        for (let i = 1; i < samples.length; i++)
          ctx.lineTo(xAt(i), yAt(samples[i]));
        ctx.strokeStyle = makeFade(0.8);
        ctx.lineWidth = 1.5;
        ctx.lineJoin = "round";
        ctx.lineCap = "round";
        ctx.stroke();
      }
    }
  }

  CircleMetric {
    id: circleMetric
    visible: root.isCircle
    anchors.left: parent.left
    anchors.verticalCenter: parent.verticalCenter
    icon: root.icon
    value: root.value
    color: root.plotColor
    iconColor: root.textColor
  }

  Row {
    id: textRow
    visible: root.style === "text"
    spacing: 8
    height: parent.height
    opacity: 0.75

    BarText {
      anchors.verticalCenter: parent.verticalCenter
      topPadding: 0.5
      text: root.icon
      color: root.textColor
    }
    BarText {
      anchors.verticalCenter: parent.verticalCenter
      text: root.text
      color: root.textColor
    }
  }

  MouseArea {
    anchors.left: parent.left
    width: 28
    height: parent.height
    z: 2
    cursorShape: Qt.PointingHandCursor
    onClicked: root.cycleStyle()
  }

  HoverHandler {
    id: hover
    target: root
  }

  Rectangle {
    visible: hover.hovered && root.tipEnabled
    anchors.horizontalCenter: parent.horizontalCenter
    anchors.top: parent.bottom
    anchors.topMargin: 4
    z: 5
    radius: 5
    color: Qt.rgba(0, 0, 0, 0.75)
    border.width: 2
    border.color: {
      const c = Qt.color(root.plotColor);
      return Qt.rgba(c.r, c.g, c.b, 0.4);
    }
    width: tipText.implicitWidth + 14
    height: tipText.implicitHeight + 6

    BarText {
      id: tipText
      anchors.centerIn: parent
      text: root.text
      color: Qt.rgba(1, 1, 1, 0.9)
    }
  }
}
