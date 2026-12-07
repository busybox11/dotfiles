import Quickshell.Services.Notifications
import QtQuick
import qs.components

Item {
  id: card

  required property var notif
  required property color accentColor
  required property int dismissMs
  required property int popupWidth

  signal focusRequested()
  signal dismissRequested()
  signal popupOnlyRemove()
  signal closed()
  signal replyActiveChanged(bool active)

  readonly property real swipeThreshold: popupWidth * 0.35

  property real offset: 0
  property real velocity: 0
  property bool dragging: false
  property bool dismissing: false
  property bool popupOnly: false
  property real baseOffset: 0
  property double lastSampleTime: 0
  property real lastSampleOffset: 0
  property double lastWheelTime: 0

  width: popupWidth
  height: cardBody.height

  function dismiss() {
    card.dismissRequested();
  }

  function hidePopup() {
    card.popupOnly = true;
    card.dismissing = false;
    card.velocity = 900;
    card.animateOut();
  }

  function restartTimer() {
    if (card.dismissMs > 0 && !hover.hovered && !card.dragging)
      autoTimer.restart();
  }

  function settle() {
    const decel = 1800;
    const predicted = card.offset + (card.velocity > 0 ? (card.velocity * card.velocity) / (2 * decel) : 0);
    if (predicted > card.swipeThreshold)
      card.animateOut();
    else
      card.slideBack();
  }

  function animateOut() {
    if (card.dismissing)
      return;
    card.dismissing = true;
    const remaining = card.popupWidth + 80 - card.offset;
    const v = Math.max(600, Math.abs(card.velocity));
    outAnim.duration = Math.max(120, Math.min(300, Math.round((remaining / v) * 1000)));
    outAnim.start();
  }

  function slideBack() {
    if (card.dismissing)
      return;
    backAnim.start();
  }

  transform: Translate {
    x: card.offset
  }

  NotifCard {
    id: cardBody
    width: parent.width
    notif: card.notif
    accentColor: card.accentColor
    onCloseRequested: {
      card.dismissing = false;
      card.velocity = 900;
      card.animateOut();
    }
    onReplyActiveChanged: card.replyActiveChanged(cardBody.replyActive)
  }

  PropertyAnimation {
    id: backAnim
    target: card
    property: "offset"
    to: 0
    duration: 250
    easing.type: Easing.OutCubic
  }

  PropertyAnimation {
    id: outAnim
    target: card
    property: "offset"
    to: card.popupWidth + 80
    duration: 250
    easing.type: Easing.OutCubic
    onFinished: {
      if (card.popupOnly)
        card.popupOnlyRemove();
      else
        card.dismissRequested();
    }
  }

  TapHandler {
    enabled: !cardBody.replyActive && !card.dragging
    acceptedButtons: Qt.LeftButton
    onTapped: {
      if (card.offset > 0)
        return;
      card.focusRequested();
      card.dismissing = false;
      card.velocity = 900;
      card.animateOut();
    }
  }

  DragHandler {
    target: null
    xAxis.enabled: true
    yAxis.enabled: false
    dragThreshold: 8
    enabled: !cardBody.replyActive
    onActiveChanged: {
      if (active) {
        card.dragging = true;
        card.dismissing = false;
        card.baseOffset = card.offset;
        card.lastSampleTime = Date.now();
        card.lastSampleOffset = card.offset;
        card.velocity = 0;
      } else {
        card.dragging = false;
        card.settle();
      }
    }

    onActiveTranslationChanged: {
      if (!active)
        return;
      card.offset = card.baseOffset + activeTranslation.x;
      const now = Date.now();
      const dt = (now - card.lastSampleTime) / 1000;
      if (dt > 0.016) {
        card.velocity = (card.offset - card.lastSampleOffset) / dt;
        card.lastSampleTime = now;
        card.lastSampleOffset = card.offset;
      }
    }
  }

  WheelHandler {
    target: null
    orientation: Qt.Horizontal
    activeTimeout: 300
    enabled: !cardBody.replyActive

    onWheel: (event) => {
      const now = Date.now();
      const dt = (now - card.lastWheelTime) / 1000;
      card.lastWheelTime = now;
      const px = event.pixelDelta.x;
      const dx = px !== 0 ? px : event.angleDelta.x * 0.125;
      card.offset = Math.max(0, card.offset + dx);
      if (dt > 0.016)
        card.velocity = dx / dt;
    }

    onActiveChanged: {
      if (!active && card.offset > 0)
        card.settle();
    }
  }

  HoverHandler {
    id: hover
    target: card
    onHoveredChanged: {
      if (hover.hovered)
        autoTimer.stop();
      else if (card.dismissMs > 0)
        autoTimer.restart();
    }
  }

  Timer {
    id: autoTimer
    interval: Math.max(1, card.dismissMs)
    repeat: false
    onTriggered: card.hidePopup()
  }

  Connections {
    target: card.notif

    function onClosed() {
      card.closed();
    }

    function onSummaryChanged() {
      card.restartTimer();
    }

    function onBodyChanged() {
      card.restartTimer();
    }

    function onActionsChanged() {
      card.restartTimer();
    }
  }

  Component.onCompleted: {
    if (card.dismissMs > 0 && !hover.hovered)
      autoTimer.start();
  }
}
