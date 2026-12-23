add_executable(tst_imagezoom main.cpp)
target_compile_definitions(tst_imagezoom PRIVATE QUICK_TEST_SOURCE_DIR="${CMAKE_CURRENT_SOURCE_DIR}")
target_link_libraries(tst_imagezoom Qt6::QuickTest)
