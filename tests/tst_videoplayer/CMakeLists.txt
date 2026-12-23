add_executable(tst_videoplayer main.cpp)
target_compile_definitions(tst_videoplayer PRIVATE QUICK_TEST_SOURCE_DIR="${CMAKE_CURRENT_SOURCE_DIR}")
target_link_libraries(tst_videoplayer Qt6::QuickTest)
