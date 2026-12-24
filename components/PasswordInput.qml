pragma ComponentBehavior: Bound
import "../singletons"
import M3Shapes
import QtQuick
import QtQuick.Layouts 1.15
import "shapes"
import "shapes/material-shapes.js" as MaterialShapes

Item {
    id: root

    property string buffer: ""
    property var onLogin: null
    property var onRestoreFocus: null
    property bool isError: false
    property bool isAuthenticating: false
    property bool capsLockOn: false

    // Copied from Aether's modules/lock/center/InputField.qml. The dots use the same
    // M3Shapes MaterialShape type the shell links, not a local polygon approximation.
    readonly property list<int> shapeQueue: {
        const shapes = [MaterialShape.Slanted, MaterialShape.Arch, MaterialShape.Fan, MaterialShape.Arrow, MaterialShape.SemiCircle, MaterialShape.Triangle, MaterialShape.Diamond, MaterialShape.ClamShell, MaterialShape.Pentagon, MaterialShape.Gem, MaterialShape.Sunny, MaterialShape.VerySunny, MaterialShape.Cookie4Sided, MaterialShape.Ghostish, MaterialShape.SoftBurst];
        for (let i = shapes.length - 1; i > 0; i--) {
            const j = Math.floor(Math.random() * (i + 1));
            [shapes[i], shapes[j]] = [shapes[j], shapes[i]];
        }
        return shapes;
    }

    ListModel {
        id: dotsModel
    }

    function syncDots() {
        const target = root.buffer.length;
        const previous = dotsModel.count;

        // Same sequence as Aether's InputField: refresh the width binding before the new
        // row exists, then let the Behavior slide the centered row over 500 ms.
        if (target > previous)
            dotList.bindImWidth();
        else if (target === 0 && previous > 0)
            dotList.implicitWidth = dotList.implicitWidth;

        while (dotsModel.count < target)
            dotsModel.append({
                "n": dotsModel.count
            });
        while (dotsModel.count > target)
            dotsModel.remove(dotsModel.count - 1);
    }

    onBufferChanged: syncDots()
    Component.onCompleted: syncDots()

    implicitWidth: 365
    implicitHeight: 48

    Rectangle {
        id: inputRect

        anchors.centerIn: parent
        width: root.isAuthenticating ? 300 : (root.buffer === "" ? 300 : 365)
        height: 48
        color: Theme.withAlpha(Theme.mSurface, Theme.elementOpacity)
        radius: Math.min(Theme.elementRadius, height / 2)

        Item {
            id: lockIconContainer

            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            anchors.leftMargin: 17 - (width - lockIcon.font.pixelSize) / 2
            width: lockIcon.font.pixelSize * 1.6
            height: lockIcon.font.pixelSize * 1.6
            visible: !root.isAuthenticating

            Rectangle {
                id: capsLockCircle

                anchors.fill: parent
                radius: width / 2
                color: Theme.mPrimary
                opacity: root.capsLockOn ? 1 : 0

                Behavior on opacity {
                    NumberAnimation {
                        duration: Theme.animDurationFast
                    }
                }
            }

            Text {
                id: lockIcon

                anchors.fill: parent
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                renderType: Text.NativeRendering
                font.family: "Material Symbols Outlined"
                font.pixelSize: 17
                text: "lock"
                color: capsLockCircle.opacity > 0.5 ? Theme.mOnPrimary : Theme.mOnSurfaceVariant

                Behavior on color {
                    ColorAnimation {
                        duration: Theme.animDurationFast
                    }
                }
            }
        }

        ShapeCanvas {
            id: loadingShape

            property int index: 0
            property var shapeGetters: [MaterialShapes.getGem, MaterialShapes.getSunny, MaterialShapes.getCookie4Sided, MaterialShapes.getCookie6Sided, MaterialShapes.getVerySunny]

            opacity: root.isAuthenticating ? 1 : 0
            color: Theme.mPrimary
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            anchors.leftMargin: 17
            implicitWidth: lockIcon.font.pixelSize * 1.2
            implicitHeight: lockIcon.font.pixelSize * 1.2
            roundedPolygon: loadingShape.shapeGetters[loadingShape.index]()

            Timer {
                running: root.isAuthenticating
                interval: 500
                onTriggered: {
                    if (loadingShape.index === 4)
                        loadingShape.index = 0;
                    else
                        loadingShape.index = loadingShape.index + 1;
                    scaleAnim.running = true;
                }
                repeat: true
            }

            Behavior on opacity {
                NumberAnimation {
                    duration: Theme.animDurationFast
                }
            }
        }

        SequentialAnimation {
            id: scaleAnim

            running: false

            NumberAnimation {
                target: loadingShape
                property: "scale"
                to: 1.2
                duration: 100
            }

            NumberAnimation {
                target: loadingShape
                property: "scale"
                to: 1
                duration: 100
            }
        }

        SequentialAnimation {
            id: shakeRotation

            running: false

            NumberAnimation {
                target: inputRect
                property: "rotation"
                to: -6
                duration: 50
            }

            NumberAnimation {
                target: inputRect
                property: "rotation"
                to: 6
                duration: 50
            }

            NumberAnimation {
                target: inputRect
                property: "rotation"
                to: -4
                duration: 50
            }

            NumberAnimation {
                target: inputRect
                property: "rotation"
                to: 4
                duration: 50
            }

            NumberAnimation {
                target: inputRect
                property: "rotation"
                to: -2
                duration: 50
            }

            NumberAnimation {
                target: inputRect
                property: "rotation"
                to: 2
                duration: 50
            }

            NumberAnimation {
                target: inputRect
                property: "rotation"
                to: 0
                duration: 50
            }
        }

        Rectangle {
            id: inputBorders

            anchors.centerIn: parent
            color: "transparent"
            radius: Math.min(Theme.elementRadius, height / 2)
            width: 250
            height: parent.height - 8
            clip: true

            Text {
                renderType: Text.NativeRendering
                anchors.centerIn: parent
                font.family: Theme.fontFamily
                font.pixelSize: 17
                text: "Enter your password"
                color: Theme.mOnSurfaceVariant
                opacity: root.buffer === "" ? 1 : 0

                Behavior on opacity {
                    NumberAnimation {
                        duration: 200
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: [0.34, 0.8, 0.34, 1, 1, 1]
                    }
                }
            }

            RowLayout {
                id: dots

                anchors.centerIn: parent
                spacing: 4

                // Ported from Aether's lock screen module/lock/center/InputField.qml.
                // ListView + ListModel keeps existing delegates alive when a character is
                // added, so each dot runs its own pop/morph without replaying the old ones.
                ListView {
                    id: dotList

                    // Ported from Aether's InputField.qml. fullWidth reserves room for each
                    // popping char and an extra char of padding; implicitWidth is rebound
                    // on growth and animated so the whole centered row slides instead of
                    // jumping when a character is added or removed.
                    readonly property real fullWidth: {
                        let w = Math.max(0, count - 1) * spacing;
                        for (let i = 0; i < count; i++)
                            w += ((itemAtIndex(i) as Item)?.nonAnimWidthScale ?? 1) * implicitHeight;

                        return w + implicitHeight;
                    }

                    function bindImWidth(): void {
                        imWidthBehavior.enabled = false;
                        implicitWidth = Qt.binding(() => fullWidth);
                        imWidthBehavior.enabled = true;
                    }

                    Layout.preferredWidth: Math.max(0, implicitWidth - implicitHeight)
                    Layout.preferredHeight: implicitHeight
                    implicitWidth: fullWidth
                    implicitHeight: 15
                    orientation: Qt.Horizontal
                    spacing: 4
                    interactive: false
                    reuseItems: false
                    clip: false
                    model: dotsModel

                    Behavior on implicitWidth {
                        id: imWidthBehavior

                        NumberAnimation {
                            duration: 500
                            easing.type: Easing.BezierSpline
                            easing.bezierCurve: [0.38, 1.21, 0.22, 1, 1, 1]
                        }
                    }

                    delegate: Item {
                        id: char

                        required property int index
                        property real nonAnimWidthScale: 1

                        implicitWidth: dotList.implicitHeight
                        implicitHeight: dotList.implicitHeight
                        width: implicitWidth
                        height: implicitHeight
                        opacity: 0
                        scale: 0

                        ListView.onRemove: {
                            initAnim.stop();
                            removeAnim.start();
                        }

                        MaterialShape {
                            id: charShape

                            anchors.centerIn: parent
                            implicitSize: dotList.implicitHeight * 1.5
                            shape: root.shapeQueue[char.index % root.shapeQueue.length] ?? MaterialShape.Circle
                            color: Theme.mOnSurface
                        }

                        SequentialAnimation {
                            id: initAnim

                            running: true

                            ParallelAnimation {
                                NumberAnimation {
                                    target: char
                                    property: "opacity"
                                    from: 0
                                    to: 1
                                    duration: 200
                                    easing.type: Easing.BezierSpline
                                    easing.bezierCurve: [0.34, 0.8, 0.34, 1, 1, 1]
                                }

                                NumberAnimation {
                                    target: char
                                    property: "scale"
                                    from: 0
                                    to: 1
                                    duration: 350
                                    easing.type: Easing.BezierSpline
                                    easing.bezierCurve: [0.42, 1.67, 0.21, 0.9, 1, 1]
                                }

                                NumberAnimation {
                                    target: char
                                    property: "implicitWidth"
                                    from: dotList.implicitHeight
                                    to: dotList.implicitHeight * 1.3
                                    duration: 200
                                    easing.type: Easing.BezierSpline
                                    easing.bezierCurve: [0.34, 0.8, 0.34, 1, 1, 1]
                                }

                                PropertyAction {
                                    target: char
                                    property: "nonAnimWidthScale"
                                    value: 1.5
                                }
                            }

                            PauseAnimation {
                                duration: 180
                            }

                            PropertyAction {
                                target: charShape
                                property: "shape"
                                value: MaterialShape.Circle
                            }

                            ParallelAnimation {
                                NumberAnimation {
                                    target: charShape
                                    property: "scale"
                                    to: 2 / 3
                                    duration: 350
                                    easing.type: Easing.BezierSpline
                                    easing.bezierCurve: [0.42, 1.67, 0.21, 0.9, 1, 1]
                                }

                                NumberAnimation {
                                    target: char
                                    property: "implicitWidth"
                                    to: dotList.implicitHeight
                                    duration: 200
                                    easing.type: Easing.BezierSpline
                                    easing.bezierCurve: [0.34, 0.8, 0.34, 1, 1, 1]
                                }

                                PropertyAction {
                                    target: char
                                    property: "nonAnimWidthScale"
                                    value: 1
                                }
                            }
                        }

                        SequentialAnimation {
                            id: removeAnim

                            running: false

                            PropertyAction {
                                target: char
                                property: "ListView.delayRemove"
                                value: true
                            }

                            ParallelAnimation {
                                NumberAnimation {
                                    target: char
                                    property: "opacity"
                                    to: 0
                                    duration: 200
                                    easing.type: Easing.BezierSpline
                                    easing.bezierCurve: [0.34, 0.8, 0.34, 1, 1, 1]
                                }

                                NumberAnimation {
                                    target: char
                                    property: "scale"
                                    to: 0.5
                                    duration: 500
                                    easing.type: Easing.BezierSpline
                                    easing.bezierCurve: [0.38, 1.21, 0.22, 1, 1, 1]
                                }
                            }

                            PropertyAction {
                                target: char
                                property: "ListView.delayRemove"
                                value: false
                            }
                        }
                    }
                }

                Rectangle {
                    id: cursorIndicator

                    property bool blink: true

                    visible: root.buffer !== ""
                    implicitWidth: 2
                    implicitHeight: 25
                    color: Theme.mOnSurface
                    opacity: blink ? 1 : 0

                    Timer {
                        running: cursorIndicator.visible
                        repeat: true
                        interval: 530
                        onTriggered: cursorIndicator.blink = !cursorIndicator.blink
                    }

                    Behavior on opacity {
                        NumberAnimation {
                            duration: Theme.animDurationFast
                        }
                    }
                }
            }
        }

        Rectangle {
            id: inputButtonShape

            property var shapeGetters: [MaterialShapes.getCircle, MaterialShapes.getArrow]

            radius: width / 2
            width: parent.height - 8
            height: parent.height - 8
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            anchors.rightMargin: 4
            color: "transparent"

            ShapeCanvas {
                id: buttonShape

                rotation: 90
                scale: {
                    if (root.buffer === "")
                        return 0.9;

                    return buttonShapeMouseArea.containsMouse ? 0.8 : 0.7;
                }
                implicitWidth: inputButtonShape.height * 1.05
                implicitHeight: inputButtonShape.height * 1.05
                roundedPolygon: root.buffer === "" ? inputButtonShape.shapeGetters[0]() : inputButtonShape.shapeGetters[1]()
                color: root.buffer === "" ? Theme.mSurfaceVariant : Theme.mPrimary
                y: -1

                Text {
                    renderType: Text.NativeRendering
                    anchors.centerIn: parent
                    font.family: "Material Symbols Outlined"
                    font.pixelSize: 18
                    rotation: -90
                    text: "arrow_forward"
                    color: root.buffer === "" ? Theme.mOnSurface : Theme.mOnPrimary
                    opacity: root.buffer === "" ? 1 : 0

                    Behavior on opacity {
                        NumberAnimation {
                            duration: Theme.animDurationFast
                            easing.type: Easing.OutCubic
                        }
                    }
                }

                MouseArea {
                    id: buttonShapeMouseArea

                    anchors.fill: parent
                    hoverEnabled: root.buffer !== ""
                    cursorShape: root.buffer !== "" ? Qt.PointingHandCursor : Qt.ArrowCursor
                    onClicked: {
                        if (root.buffer !== "") {
                            if (root.onLogin)
                                root.onLogin();

                            if (root.onRestoreFocus)
                                root.onRestoreFocus();
                        }
                    }
                }

                Behavior on color {
                    ColorAnimation {
                        duration: Theme.animDurationFast
                        easing.type: Easing.OutCubic
                    }
                }

                Behavior on scale {
                    NumberAnimation {
                        duration: Theme.animDurationFast
                        easing.type: Easing.OutCubic
                    }
                }
            }
        }

        Behavior on width {
            NumberAnimation {
                duration: 500
                easing.type: Easing.BezierSpline
                easing.bezierCurve: [0.38, 1.21, 0.22, 1, 1, 1]
            }
        }
    }

    Connections {
        function onIsErrorChanged() {
            if (root.isError)
                shakeRotation.start();
        }

        target: root
    }
}
