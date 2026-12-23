cmake_minimum_required(VERSION 3.6.0)

project(glacier-gallery
	VERSION 0.2.3
	DESCRIPTION "The Glacier gallery")

set(CMAKE_AUTOMOC ON)
set(CMAKE_AUTORCC ON)

set(CMAKE_INCLUDE_CURRENT_DIR ON)
set(CMAKE_INSTALL_PREFIX "/usr" CACHE PATH "..." FORCE)

include(FeatureSummary)
include(GNUInstallDirs)

set(QT_MIN_VERSION "6.0.0")
find_package(Qt6 ${QT_MIN_VERSION} COMPONENTS Gui Qml Quick LinguistTools REQUIRED)
find_package(Glacier 1.0 COMPONENTS App REQUIRED)
find_package(PkgConfig REQUIRED)
pkg_check_modules(LIBRESOURCEQT libresourceqt6 REQUIRED IMPORTED_TARGET)

if(LIBRESOURCEQT_FOUND)
	set_property(GLOBAL APPEND PROPERTY PACKAGES_FOUND libresourceqt6)
else()
	set_property(GLOBAL APPEND PROPERTY PACKAGES_NOT_FOUND libresourceqt6)
endif()

option(BUILD_TESTS "Build the tests" OFF)

add_subdirectory(src)
if(BUILD_TESTS)
	enable_testing()
	add_subdirectory(tests)
endif()

# Translations
file(GLOB TS_FILES translations/*.ts)
qt_add_translation(QM_FILES ${TS_FILES})
add_custom_target(translations DEPENDS ${QM_FILES})
add_dependencies(glacier-gallery translations)

install(FILES ${QM_FILES}
	DESTINATION ${CMAKE_INSTALL_DATAROOTDIR}/glacier-gallery/translations)

install(FILES glacier-gallery.desktop glacier-gallery-openfile.desktop
	DESTINATION ${CMAKE_INSTALL_DATAROOTDIR}/applications)
install(FILES org.nemomobile.gallery.service
	DESTINATION ${CMAKE_INSTALL_DATAROOTDIR}/dbus-1/services)
install(DIRECTORY images
	DESTINATION ${CMAKE_INSTALL_DATAROOTDIR}/glacier-gallery)
install(FILES images/icon-app-gallery.png
	DESTINATION ${CMAKE_INSTALL_DATAROOTDIR}/icons/hicolor/512x512/apps
	RENAME glacier-gallery.png)

feature_summary(WHAT ALL FATAL_ON_MISSING_REQUIRED_PACKAGES)
