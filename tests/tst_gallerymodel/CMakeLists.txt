add_executable(tst_gallerymodel main.cpp)
target_compile_definitions(tst_gallerymodel PRIVATE QUICK_TEST_SOURCE_DIR="${CMAKE_CURRENT_SOURCE_DIR}")
target_link_libraries(tst_gallerymodel Qt6::QuickTest)
