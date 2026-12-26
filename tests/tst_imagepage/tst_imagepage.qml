import QtQuick
import QtTest

import Nemo.Controls

TestCase {
    id: testCase
    name: "ImagePage"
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

    // Pictures without files: the page only needs the count and the urls
    ListModel {
        id: pictures
        ListElement { url: "" }
        ListElement { url: "" }
        ListElement { url: "" }
    }

    function pushPage() {
        const component = Qt.createComponent(Qt.resolvedUrl("../../src/qml/pages/ImagePage.qml"))
        compare(component.status, Component.Ready, component.errorString())
        appWindow.visible = true
        const page = appWindow.pageStack.push(component, { galleryModel: pictures, parameterIndex: 1 })
        verify(page)
        tryVerify(() => !appWindow.pageStack.busy, 5000)
        // The page may still turn to the window orientation after it has slid in
        wait(1000)
        return page
    }

    function cleanup() {
        appWindow.pageStack.clear()
    }

    // A double tap shows the picture alone, without the header and the thumbnails; the next one shows them again
    function test_doubleTapTogglesHeader() {
        const page = pushPage()
        const thumbnails = findChild(page, "thumbnails")
        verify(thumbnails, "the page has the thumbnails")
        verify(page.headerShown, "the header shows at the start")
        verify(thumbnails.visible, "the thumbnails show at the start")

        mouseClick(page, page.width / 2, page.height / 2)
        wait(500)
        verify(page.headerShown, "a single tap keeps the header")

        mouseDoubleClickSequence(page, page.width / 2, page.height / 2)
        tryCompare(page, "headerShown", false)
        verify(!appWindow._headerShown, "the window hides the header")
        verify(!thumbnails.visible, "the thumbnails hide too")
        compare(page.parameterIndex, 1, "the picture stays")

        wait(500)
        mouseDoubleClickSequence(page, page.width / 2, page.height / 2)
        tryCompare(page, "headerShown", true)
        verify(appWindow._headerShown, "the window shows the header")
        verify(thumbnails.visible, "the thumbnails show again")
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

    // Two fingers that spread on the picture zoom it in; the page under them must not take the touch
    function test_pinchZoomsIn() {
        const page = pushPage()
        const picture = shownPicture(page)
        verify(picture, "the page shows a picture")
        const spot = page.mapToItem(picture, 320, 180)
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
        verify(picture.scale > 2, "the pinch scaled the picture, scale " + picture.scale)
        const shown = picture.mapToItem(page, spot.x, spot.y)
        fuzzyCompare(shown.x, 320, 10, "the spot between the fingers stays there")
        fuzzyCompare(shown.y, 180, 10, "the spot between the fingers stays there")
        compare(page.parameterIndex, 1, "the picture stays")
    }

    // One finger still swipes to the next picture
    function test_swipeShowsNext() {
        const page = pushPage()
        const touch = touchEvent(page)
        touch.press(0, page, 400, 180).commit()
        for (let x = 380; x >= 100; x -= 20) {
            touch.move(0, page, x, 180).commit()
            wait(20)
        }
        touch.release(0, page, 100, 180).commit()
        tryCompare(page, "parameterIndex", 2, 3000)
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

    // One finger on a zoomed picture moves the picture, not to the next one
    function test_dragPansZoomedPicture() {
        const page = pushPage()
        const picture = shownPicture(page)
        pinchOpen(page)
        verify(picture.scale > 2, "the pinch scaled the picture, scale " + picture.scale)
        const flickable = picture.parent.parent
        const startX = flickable.contentX
        drag(page, 400, 200)
        compare(page.parameterIndex, 1, "the picture stays")
        verify(flickable.contentX > startX + 100, "the picture moved: contentX " + startX + " -> " + flickable.contentX)
        verify(picture.scale > 2, "the picture stays zoomed")
    }

    // After zooming out with two fingers, one finger swipes to the next picture again
    function test_zoomOutSwipes() {
        const page = pushPage()
        const picture = shownPicture(page)
        pinchOpen(page)
        verify(picture.scale > 2, "the pinch scaled the picture, scale " + picture.scale)
        const touch = touchEvent(page)
        touch.press(0, page, 170, 180).commit()
        wait(100)
        touch.stationary(0).press(1, page, 470, 180).commit()
        wait(100)
        touch.move(0, page, 180, 180).move(1, page, 460, 180).commit()
        wait(100)
        for (let step = 1; step <= 10; step++) {
            touch.move(0, page, 180 + step * 12, 180).move(1, page, 460 - step * 12, 180).commit()
            wait(20)
        }
        touch.release(0, page, 300, 180).release(1, page, 340, 180).commit()
        wait(500)
        compare(picture.scale, 1, "the picture is back to its size")
        drag(page, 400, 100)
        tryCompare(page, "parameterIndex", 2, 3000)
    }

    // Another picture, by arrow key or thumbnail, starts at its own size
    function test_otherPictureIsNotZoomed() {
        const page = pushPage()
        const picture = shownPicture(page)
        pinchOpen(page)
        verify(picture.scale > 2, "the pinch scaled the picture, scale " + picture.scale)
        keyClick(Qt.Key_Right)
        compare(page.parameterIndex, 2, "the arrow key shows the next picture")
        compare(picture.scale, 1, "the next picture is not zoomed")
        compare(picture.parent.parent.contentX, 0, "the next picture starts at its left edge")

        pinchOpen(page)
        verify(picture.scale > 2, "the pinch scaled the picture, scale " + picture.scale)
        findChild(page, "thumbnails").currentIndex = 0
        compare(page.parameterIndex, 0, "the thumbnail shows the first picture")
        compare(picture.scale, 1, "the first picture is not zoomed")
    }
}
