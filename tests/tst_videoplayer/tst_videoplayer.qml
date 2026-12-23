import QtQuick
import QtTest
import QtMultimedia

import Nemo.Controls

TestCase {
    id: testCase
    name: "VideoPlayer"
    width: 640
    height: 360
    when: windowShown

    Component {
        id: windowComponent
        ApplicationWindow {}
    }

    function pushPlayer() {
        const component = Qt.createComponent(Qt.resolvedUrl("../../src/qml/components/VideoPlayer.qml"))
        compare(component.status, Component.Ready, component.errorString())
        const window = createTemporaryObject(windowComponent, testCase)
        window.width = testCase.width
        window.height = testCase.height
        window.visible = true
        const page = window.pageStack.push(component, {
            videoSource: Qt.resolvedUrl("test-pattern.webm")
        })
        verify(page)
        tryVerify(() => !window.pageStack.busy, 5000)
        return page
    }

    // The player follows the device like the other pages. Allowed only in landscape, it was turned by 90 degrees on a
    // landscape screen, where the window content counts as portrait.
    function test_upright() {
        const page = pushPlayer()
        // A page that needs another orientation turns after it has slid in, in a fade of some 100 ms
        wait(1000)
        const origin = page.mapToItem(null, 0, 0)
        const right = page.mapToItem(null, 1, 0)
        compare(right.x - origin.x, 1, "the page is not rotated")
        compare(right.y - origin.y, 0, "the page is not rotated")
        verify(page.width > page.height, "the page is landscape like the window")
    }

    function visibleThemeIcons(item, icons) {
        for (let i = 0; i < item.children.length; i++) {
            const child = item.children[i]
            if (!child.visible) {
                continue
            }
            const source = String(child.source)
            if (source.startsWith("image://theme/")) {
                icons.push(source)
            }
            visibleThemeIcons(child, icons)
        }
        return icons
    }

    // A tap on the paused video plays it, so the paused player shows the play icon
    function test_pausedShowsPlay() {
        const page = pushPlayer()
        const video = findChild(page, "videoItem")
        tryVerify(() => video.position > 0, 10000, "the video plays")
        compare(visibleThemeIcons(page, []).indexOf("image://theme/play"), -1, "no play icon while playing")

        mouseClick(video, video.width / 2, video.height / 2)
        tryCompare(video, "playbackState", MediaPlayer.PausedState)
        const icons = visibleThemeIcons(page, [])
        verify(icons.indexOf("image://theme/play") >= 0, "the play icon is shown: " + icons)
        compare(icons.indexOf("image://theme/pause"), -1, "the pause icon is not shown: " + icons)
    }

    function test_playPauseSeek() {
        const page = pushPlayer()
        const video = findChild(page, "videoItem")
        const slider = findChild(page, "positionSlider")

        tryVerify(() => video.duration > 0, 10000, "the video has a duration")
        tryVerify(() => video.position > 0, 10000, "the video plays")
        compare(video.playbackState, MediaPlayer.PlayingState)
        verify(!slider.visible)

        mouseClick(video, video.width / 2, video.height / 2)
        tryCompare(video, "playbackState", MediaPlayer.PausedState)
        verify(slider.visible)
        compare(slider.from, 0)
        compare(slider.to, video.duration)

        const pausedAt = video.position
        mouseClick(slider, slider.width * 0.75, slider.height / 2)
        verify(slider.value > pausedAt, "the slider moved forward")
        tryVerify(() => Math.abs(video.position - slider.value) < 500, 5000, "the video seeks to the slider value")

        mouseClick(video, video.width / 2, video.height / 2)
        tryCompare(video, "playbackState", MediaPlayer.PlayingState)
    }
}
