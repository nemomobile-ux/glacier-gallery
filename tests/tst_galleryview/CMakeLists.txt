add_executable(tst_galleryview main.cpp)
target_compile_definitions(tst_galleryview PRIVATE QUICK_TEST_SOURCE_DIR="${CMAKE_CURRENT_SOURCE_DIR}")
target_link_libraries(tst_galleryview Qt6::QuickTest)
