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
