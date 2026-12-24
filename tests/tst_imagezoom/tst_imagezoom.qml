import QtQuick
import QtTest

import "../../src/qml/components"

TestCase {
    id: testCase
    name: "ImageZoom"
    width: 400
    height: 400
    when: windowShown
    // The test items are children of the test case, which is hidden by default
    visible: true

    property var zoomCalls: []

    // Stands in for the ZoomController of the picture pages, which needs the application window
    QtObject {
        id: zoomStub
        property var pinch: ({ active: false })
        function quickZoomIn(x, y, scale) {
            testCase.zoomCalls.push({ x: x, y: y, scale: scale })
        }
        function resetZoom() {}
        function updateContentX() {}
        function updateContentY() {}
    }

    Component {
        id: containerComponent
        Item {
            width: testCase.width
            height: testCase.height
            property alias container: imageContainer
            ImageContainer {
                id: imageContainer
                pinchingController: zoomStub
            }
        }
    }

    Component {
        id: zoomComponent
        Item {
            width: testCase.width
            height: testCase.height
            property alias zoom: zoomController
            property alias target: target
            ZoomController {
                id: zoomController
                pinchTarget: target
                connectedFlickable: flickable
                targetContainer: parent
            }
            Flickable {
                id: flickable
                anchors.fill: parent
                // As in ImageContainer: the picture moves only when zoomed
                interactive: target.scale > 1
                Rectangle {
                    id: target
                    width: flickable.width
                    height: flickable.height
                    color: "green"
                }
            }
        }
    }

    // The handlers take the event as a declared parameter; an injected one is deprecated and warns
    function init() {
        failOnWarning(/Injection of parameters into signal handlers is deprecated/)
        zoomCalls = []
    }

    function test_doubleTapZoomsIn() {
        const item = createTemporaryObject(containerComponent, testCase)
        const image = item.container.image
        mousePress(image, 100, 150)
        mouseRelease(image, 100, 150)
        mousePress(image, 100, 150)
        mouseRelease(image, 100, 150)
        compare(zoomCalls.length, 1, "a double tap zooms in once")
        compare(zoomCalls[0].x, 100)
        compare(zoomCalls[0].y, 150)
        compare(zoomCalls[0].scale, 2.5)
    }

    // The window holds touch moves until the next frame and merges them, and the pinch scale counts from the finger
    // distance of the first move that the PinchArea gets. So the first move must arrive alone: the pinch starts at a
    // distance of 130 px, and the fingers end 300 px apart.
    function test_pinchZoomsIn() {
        const item = createTemporaryObject(zoomComponent, testCase)
        const zoom = item.zoom
        const touch = touchEvent(zoom)
        touch.press(0, zoom, 150, 200).press(1, zoom, 250, 200).commit()
        touch.move(0, zoom, 135, 200).move(1, zoom, 265, 200).commit()
        tryVerify(() => zoom.pinch.active, 1000, "the pinch started")
        for (let step = 1; step <= 5; step++) {
            touch.move(0, zoom, 135 - step * 17, 200).move(1, zoom, 265 + step * 17, 200).commit()
        }
        touch.release(0, zoom, 50, 200).release(1, zoom, 350, 200).commit()
        fuzzyCompare(item.target.scale, 300 / 130, 0.01, "the pinch scaled the picture")
        verify(!zoom.isZoomingOut, "spreading the fingers zooms in")
    }
}
