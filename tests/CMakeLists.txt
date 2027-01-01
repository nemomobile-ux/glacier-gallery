find_package(Qt6 ${QT_MIN_VERSION} COMPONENTS Concurrent QuickTest Test REQUIRED)
pkg_check_modules(TRACKER tracker-sparql-3.0 REQUIRED IMPORTED_TARGET)

add_executable(tst_trackergallerymodel
	tst_trackergallerymodel.cpp
	../src/galleryplugin/trackergallerymodel.cpp
	../src/galleryplugin/trackergallerymodel.h)
target_include_directories(tst_trackergallerymodel PRIVATE ../src/galleryplugin)
target_link_libraries(tst_trackergallerymodel
	Qt6::Concurrent
	Qt6::Core
	Qt6::Test
	PkgConfig::TRACKER)

# The test takes the bus name of the indexer, so it needs its own session bus
add_test(NAME tst_trackergallerymodel COMMAND dbus-run-session -- $<TARGET_FILE:tst_trackergallerymodel>)

# GIO finds the gallery for pictures and videos (needs update-desktop-database and gio), and the icon is in the theme
add_test(NAME desktop_mime_types COMMAND ${CMAKE_CURRENT_SOURCE_DIR}/desktop-mime-types.sh ${CMAKE_SOURCE_DIR}
	${CMAKE_CURRENT_BINARY_DIR}/desktop-mime-types ${CMAKE_BINARY_DIR})

# UI steps: tests/steps/*.steps run in the application (libglacierapp 1.2.12 runs GLACIER_TEST_STEPS with drag). A
# stand-in indexer draws the pictures and offers them on a private session bus. Screenshots go to build/screenshots,
# which the CI uploads.
find_package(Glacier 1.2.12 COMPONENTS App REQUIRED)

add_executable(ui-steps-indexer ui-steps-indexer.cpp)
target_link_libraries(ui-steps-indexer
	Qt6::Gui
	PkgConfig::TRACKER)

# The QML modules of the application as they are installed: the API of the gallery and the editor plugin
set(UI_STEPS_QML ${CMAKE_CURRENT_BINARY_DIR}/qml)
add_custom_target(ui-steps-qml ALL
	COMMAND ${CMAKE_COMMAND} -E make_directory ${UI_STEPS_QML}/org/glacier/imageeditor
	COMMAND ${CMAKE_COMMAND} -E copy_directory ${CMAKE_SOURCE_DIR}/src/galleryplugin/qml
		${UI_STEPS_QML}/org/nemomobile/gallery
	COMMAND ${CMAKE_COMMAND} -E copy $<TARGET_FILE:glaciergallery> ${UI_STEPS_QML}/org/nemomobile/gallery/
	COMMAND ${CMAKE_COMMAND} -E copy ${CMAKE_SOURCE_DIR}/src/editorplugin/qmldir
		$<TARGET_FILE:glacierimageeditor> ${UI_STEPS_QML}/org/glacier/imageeditor/
	DEPENDS glaciergallery glacierimageeditor)

set(UI_STEPS_HOME ${CMAKE_CURRENT_BINARY_DIR}/ui-steps-home)
set(UI_STEPS_ENVIRONMENT
	QT_QPA_PLATFORM=offscreen
	HOME=${UI_STEPS_HOME}
	XDG_CONFIG_HOME=${UI_STEPS_HOME}/.config
	XDG_DATA_HOME=${UI_STEPS_HOME}/.local/share
	XDG_CACHE_HOME=${UI_STEPS_HOME}/.cache
	GLACIER_TEST_DIR=${CMAKE_BINARY_DIR}/screenshots)

add_test(NAME ui_steps COMMAND dbus-run-session -- $<TARGET_FILE:ui-steps-indexer> ${UI_STEPS_HOME}/Pictures
	$<TARGET_FILE:glacier-gallery>)
# GalleryModel used from the QML of another application, with the pictures of the stand-in indexer
add_subdirectory(tst_gallerymodel)
add_test(NAME tst_gallerymodel COMMAND dbus-run-session -- $<TARGET_FILE:ui-steps-indexer> ${UI_STEPS_HOME}/Pictures
	$<TARGET_FILE:tst_gallerymodel>)
add_test(NAME ui_steps_empty COMMAND dbus-run-session -- $<TARGET_FILE:ui-steps-indexer> --empty
	${UI_STEPS_HOME}/Pictures $<TARGET_FILE:glacier-gallery>)
# Without the indexer the gallery shows an error. The bus starts no service, so an installed indexer stays off.
add_test(NAME ui_steps_no_index COMMAND dbus-run-session --config-file=${CMAKE_CURRENT_SOURCE_DIR}/no-services-bus.conf
	-- $<TARGET_FILE:glacier-gallery>)
set_tests_properties(ui_steps_no_index PROPERTIES ENVIRONMENT
	"${UI_STEPS_ENVIRONMENT};GLACIER_TEST_STEPS=${CMAKE_CURRENT_SOURCE_DIR}/steps/glacier-gallery-no-index.steps")
# A picture given on the command line, as a path and as a file URL
add_test(NAME ui_steps_open_file COMMAND dbus-run-session -- $<TARGET_FILE:ui-steps-indexer> ${UI_STEPS_HOME}/Pictures
	$<TARGET_FILE:glacier-gallery> ${UI_STEPS_HOME}/Pictures/harbour.png)
add_test(NAME ui_steps_open_url COMMAND dbus-run-session -- $<TARGET_FILE:ui-steps-indexer> ${UI_STEPS_HOME}/Pictures
	$<TARGET_FILE:glacier-gallery> file://${UI_STEPS_HOME}/Pictures/harbour.png)
set_tests_properties(ui_steps_open_file ui_steps_open_url PROPERTIES ENVIRONMENT
	"${UI_STEPS_ENVIRONMENT};GLACIER_TEST_STEPS=${CMAKE_CURRENT_SOURCE_DIR}/steps/glacier-gallery-open-file.steps")
# Quit while the grid still loads thumbnails: no crash on quit (needs libglacierapp 1.3.2)
add_test(NAME ui_steps_quit_loading COMMAND dbus-run-session -- $<TARGET_FILE:ui-steps-indexer> --many 120
	${UI_STEPS_HOME}/Pictures $<TARGET_FILE:glacier-gallery>)
set_tests_properties(ui_steps_quit_loading PROPERTIES
	ENVIRONMENT
	"${UI_STEPS_ENVIRONMENT};GLACIER_TEST_STEPS=${CMAKE_CURRENT_SOURCE_DIR}/steps/glacier-gallery-quit-loading.steps"
	TIMEOUT 300
	RUN_SERIAL TRUE
	ENVIRONMENT_MODIFICATION "QML_IMPORT_PATH=path_list_prepend:${UI_STEPS_QML}")
set_tests_properties(ui_steps PROPERTIES
	ENVIRONMENT "${UI_STEPS_ENVIRONMENT};GLACIER_TEST_STEPS=${CMAKE_CURRENT_SOURCE_DIR}/steps/glacier-gallery.steps")
set_tests_properties(ui_steps_empty PROPERTIES
	ENVIRONMENT "${UI_STEPS_ENVIRONMENT};GLACIER_TEST_STEPS=${CMAKE_CURRENT_SOURCE_DIR}/steps/glacier-gallery-empty.steps")
# The grid of the module shows a spinner while the model loads
add_subdirectory(tst_galleryview)
add_test(NAME tst_galleryview COMMAND tst_galleryview)
set_tests_properties(tst_gallerymodel tst_galleryview PROPERTIES ENVIRONMENT "${UI_STEPS_ENVIRONMENT}")
set_tests_properties(ui_steps ui_steps_empty ui_steps_no_index tst_gallerymodel tst_galleryview ui_steps_open_file
	ui_steps_open_url PROPERTIES
	TIMEOUT 300
	RUN_SERIAL TRUE
	ENVIRONMENT_MODIFICATION "QML_IMPORT_PATH=path_list_prepend:${UI_STEPS_QML}")

# The video player page with a 30 second test video, made with
# ffmpeg -f lavfi -i testsrc2=size=160x90:rate=5:duration=30 -c:v libvpx-vp9 -crf 63 -b:v 0 -g 150 test-pattern.webm
add_subdirectory(tst_videoplayer)
add_test(NAME tst_videoplayer COMMAND tst_videoplayer)
set_tests_properties(tst_videoplayer PROPERTIES ENVIRONMENT "QT_QPA_PLATFORM=offscreen")

# Double tap and pinch zoom of the picture
add_subdirectory(tst_imagezoom)
add_test(NAME tst_imagezoom COMMAND tst_imagezoom)
set_tests_properties(tst_imagezoom PROPERTIES ENVIRONMENT "QT_QPA_PLATFORM=offscreen")

# The picture page: a double tap hides and shows the header
add_subdirectory(tst_imagepage)
add_test(NAME tst_imagepage COMMAND tst_imagepage)
set_tests_properties(tst_imagepage PROPERTIES ENVIRONMENT "QT_QPA_PLATFORM=offscreen")
