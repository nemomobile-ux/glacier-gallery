add_executable(tst_imagepage main.cpp)
target_compile_definitions(tst_imagepage PRIVATE QUICK_TEST_SOURCE_DIR="${CMAKE_CURRENT_SOURCE_DIR}")
target_link_libraries(tst_imagepage Qt6::QuickTest)
