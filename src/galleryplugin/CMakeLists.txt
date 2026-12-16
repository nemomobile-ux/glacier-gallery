find_package(Qt6 ${QT_MIN_VERSION} COMPONENTS Concurrent REQUIRED)
pkg_check_modules(TRACKER tracker-sparql-3.0 REQUIRED IMPORTED_TARGET)

add_library(glaciergallery MODULE
	plugin.cpp
	trackergallerymodel.cpp
	trackergallerymodel.h)

target_link_libraries(glaciergallery
	Qt6::Concurrent
	Qt6::Qml
	PkgConfig::TRACKER)

FindQtInstallQml()

install(TARGETS glaciergallery
	DESTINATION ${QT_INSTALL_QML}/org/nemomobile/gallery)
install(DIRECTORY qml/
	DESTINATION ${QT_INSTALL_QML}/org/nemomobile/gallery)
