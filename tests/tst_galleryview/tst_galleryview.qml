// SPDX-License-Identifier: BSD-3-Clause
import QtQuick
import QtTest
import org.nemomobile.gallery 1.0

TestCase {
    id: testCase
    name: "GalleryView"
    width: 640
    height: 360
    when: windowShown

    // TestCase itself is not visible
    Window {
        id: window
        width: testCase.width
        height: testCase.height
        visible: true
    }

    // The view only needs the state of the query from the model
    ListModel {
        id: pictures
        property bool loading: true
        property bool error: false
    }

    Component {
        id: viewComponent
        GalleryView {
            width: testCase.width
            height: testCase.height
            model: pictures
        }
    }

    // The spinner is the item that runs its animation ("enabled" state)
    function spinner(item) {
        if (item.state === "enabled") {
            return item
        }
        for (let i = 0; i < item.children.length; i++) {
            const found = spinner(item.children[i])
            if (found) {
                return found
            }
        }
        return null
    }

    function test_spinnerWhileLoading() {
        const view = createTemporaryObject(viewComponent, window.contentItem)
        verify(view)

        pictures.loading = true
        const busy = spinner(view)
        verify(busy, "no running spinner while the model loads")
        verify(busy.visible)
        verify(busy.width > 0 && busy.height > 0, "spinner size " + busy.width + "x" + busy.height)
        const center = busy.mapToItem(view, busy.width / 2, busy.height / 2)
        fuzzyCompare(center.x, view.width / 2, 1)
        fuzzyCompare(center.y, view.height / 2, 1)

        pictures.loading = false
        verify(!busy.visible)
    }
}
