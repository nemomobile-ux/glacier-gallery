// SPDX-License-Identifier: BSD-3-Clause
import QtQuick
import QtTest

import Nemo.Controls

TestCase {
    id: testCase
    name: "SingleImagePage"
    width: 640
    height: 360
    when: windowShown

    // The page finds appWindow and gallery by name, as in the application
    ApplicationWindow {
        id: appWindow
        width: testCase.width
        height: testCase.height
    }

    QtObject {
        id: gallery
        function isVideo(url) {
            return 0
        }
    }

    // A picture opened from another application
    function pushPage() {
        const component = Qt.createComponent(Qt.resolvedUrl("../../src/qml/pages/SingleImagePage.qml"))
        compare(component.status, Component.Ready, component.errorString())
        appWindow.visible = true
        const page = appWindow.pageStack.push(component,
                                              { imageSource: Qt.resolvedUrl("../../images/icon-app-gallery.png") })
        verify(page)
        tryVerify(() => !appWindow.pageStack.busy, 5000)
        wait(1000)
        return page
    }

    function cleanup() {
        appWindow.pageStack.clear()
    }

    // The picture of the container that the zoom controls
    function shownPicture(item) {
        if (item.pinchingController) {
            return item.image
        }
        for (let i = 0; i < item.children.length; i++) {
            const picture = shownPicture(item.children[i])
            if (picture) {
                return picture
            }
        }
        return null
    }

    // Two fingers that spread from 100 px to 300 px apart around (320, 180)
    function pinchOpen(page) {
        const touch = touchEvent(page)
        touch.press(0, page, 270, 180).commit()
        wait(100)
        touch.stationary(0).press(1, page, 370, 180).commit()
        wait(100)
        touch.move(0, page, 255, 180).move(1, page, 385, 180).commit()
        wait(100)
        for (let step = 1; step <= 5; step++) {
            touch.move(0, page, 255 - step * 17, 180).move(1, page, 385 + step * 17, 180).commit()
            wait(20)
        }
        touch.release(0, page, 170, 180).release(1, page, 470, 180).commit()
        wait(500)
    }

    function drag(page, fromX, toX) {
        const touch = touchEvent(page)
        touch.press(0, page, fromX, 180).commit()
        const step = fromX < toX ? 10 : -10
        for (let x = fromX + step; x !== toX + step; x += step) {
            touch.move(0, page, x, 180).commit()
            wait(20)
        }
        touch.release(0, page, toX, 180).commit()
        wait(500)
    }

    function test_pinchZoomsIn() {
        const page = pushPage()
        const picture = shownPicture(page)
        verify(picture, "the page shows a picture")
        const spot = page.mapToItem(picture, 320, 180)
        pinchOpen(page)
        verify(picture.scale > 2, "the pinch scaled the picture, scale " + picture.scale)
        const shown = picture.mapToItem(page, spot.x, spot.y)
        fuzzyCompare(shown.x, 320, 10, "the spot between the fingers stays there")
        fuzzyCompare(shown.y, 180, 10, "the spot between the fingers stays there")
    }

    function test_secondPinchZoomsFurther() {
        const page = pushPage()
        const picture = shownPicture(page)
        pinchOpen(page)
        const firstScale = picture.scale
        verify(firstScale > 2, "the first pinch scaled the picture, scale " + firstScale)
        pinchOpen(page)
        verify(picture.scale > firstScale + 0.5, "the second pinch: scale " + firstScale + " -> " + picture.scale)
    }

    function test_dragPansZoomedPicture() {
        const page = pushPage()
        const picture = shownPicture(page)
        pinchOpen(page)
        verify(picture.scale > 2, "the pinch scaled the picture, scale " + picture.scale)
        const flickable = picture.parent.parent
        const startX = flickable.contentX
        drag(page, 400, 200)
        verify(flickable.contentX > startX + 100, "the picture moved: contentX " + startX + " -> " + flickable.contentX)
        verify(picture.scale > 2, "the picture stays zoomed")
    }

    // A tap used to set appWindow.fullscreen, which Nemo.Controls for Qt 6 does not have
    function test_tapKeepsHeader() {
        const page = pushPage()
        failOnWarning(/fullscreen/)
        mouseClick(page, page.width / 2, page.height / 2)
        wait(500)
        verify(page.headerShown, "a single tap keeps the header")
    }

    function test_doubleTapTogglesHeader() {
        const page = pushPage()
        verify(page.headerShown, "the header shows at the start")
        mouseDoubleClickSequence(page, page.width / 2, page.height / 2)
        tryCompare(page, "headerShown", false)
        verify(!appWindow._headerShown, "the window hides the header")

        wait(500)
        mouseDoubleClickSequence(page, page.width / 2, page.height / 2)
        tryCompare(page, "headerShown", true)
        verify(appWindow._headerShown, "the window shows the header")
    }
}
