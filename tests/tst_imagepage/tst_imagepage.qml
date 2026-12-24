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
}
