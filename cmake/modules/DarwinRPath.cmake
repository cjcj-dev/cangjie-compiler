# CMake's Darwin platform checks sw_vers before enabling rpaths. On a Linux
# host that probe fails even though the target and ld64.lld support @rpath.
if(APPLE AND CMAKE_HOST_SYSTEM_NAME STREQUAL "Linux" AND NOT CMAKE_SHARED_LIBRARY_RUNTIME_C_FLAG)
    set(CMAKE_SHARED_LIBRARY_RUNTIME_C_FLAG "-Wl,-rpath,")
endif()
