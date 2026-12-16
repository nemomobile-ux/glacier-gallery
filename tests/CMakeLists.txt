find_package(Qt6 ${QT_MIN_VERSION} COMPONENTS Test REQUIRED)
pkg_check_modules(TRACKER tracker-sparql-3.0 REQUIRED IMPORTED_TARGET)

add_executable(tst_trackergallerymodel
	tst_trackergallerymodel.cpp
	../src/trackergallerymodel.cpp
	../src/trackergallerymodel.h)
target_include_directories(tst_trackergallerymodel PRIVATE ../src)
target_link_libraries(tst_trackergallerymodel
	Qt6::Core
	Qt6::Test
	PkgConfig::TRACKER)

# The test takes the bus name of the indexer, so it needs its own session bus
add_test(NAME tst_trackergallerymodel COMMAND dbus-run-session -- $<TARGET_FILE:tst_trackergallerymodel>)
