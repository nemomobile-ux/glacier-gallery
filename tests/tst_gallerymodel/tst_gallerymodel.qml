/*
 * SPDX-FileCopyrightText: 2026 Nemo Mobile contributors
 * SPDX-License-Identifier: BSD-3-Clause
 */

import QtQuick
import QtTest
import org.nemomobile.gallery 1.0

// Uses the gallery API as other applications do (the wallpaper picker of the settings, the avatar picker of the
// contacts): through the installed QML module, without the types of the gallery executable. The stand-in indexer
// (ui-steps-indexer) offers 5 pictures and 1 video.
TestCase {
    name: "GalleryModel"
    width: 480
    height: 800
    when: windowShown

    Component {
        id: modelComponent
        GalleryModel {
        }
    }

    Component {
        id: pickerComponent
        GalleryView {
            width: 480
            height: 800
            model: GalleryModel {
            }
            delegate: GalleryDelegate {
                property string pickedUrl: url
            }
        }
    }

    function test_pictures() {
        const model = createTemporaryObject(modelComponent, this)
        verify(model, "GalleryModel can be created")
        // The wallpaper picker calls it; it is a no-op that must not fail
        model.createFilter(model, "imagesfilter", "GalleryStartsWithFilter", "mimeType", "image/")
        tryCompare(model, "loading", false)
        compare(model.error, false)
        compare(model.count, 6)
        verify(model.get(0).url.toString().startsWith("file://"))
    }

    function test_picker() {
        const view = createTemporaryObject(pickerComponent, this)
        verify(view, "GalleryView with GalleryModel and GalleryDelegate can be created")
        tryCompare(view.model, "loading", false)
        tryCompare(view, "count", 6)
        waitForRendering(view)
        verify(view.itemAtIndex(0).pickedUrl.startsWith("file://"))
    }

    // A page that closes destroys its model while the query still runs
    function test_destroyWhileLoading() {
        for (let i = 0; i < 5; i++) {
            const model = modelComponent.createObject(this)
            verify(model.loading)
            model.destroy()
        }
        wait(1000)
        const last = createTemporaryObject(modelComponent, this)
        tryCompare(last, "loading", false)
        compare(last.count, 6)
    }
}
