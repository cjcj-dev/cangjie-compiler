# Copyright (c) Huawei Technologies Co., Ltd. 2025. All rights reserved.
# This source file is part of the Cangjie project, licensed under Apache-2.0
# with Runtime Library Exception.
#
# See https://cangjie-lang.cn/pages/LICENSE for license information.

cmake_policy(SET CMP0114 NEW)
externalproject_get_property(cjnative BINARY_DIR)
set(LLVM_GC_BINARY_DIR "${BINARY_DIR}")
find_package(Python3 COMPONENTS Interpreter REQUIRED)

set(LLVM_GC_LLDB_INSTALL_PREFIX "${CMAKE_BINARY_DIR}/third_party/lldb")
string(REPLACE ";" "|" CMAKE_PREFIX_PATH_ALT_SEP "${CMAKE_PREFIX_PATH}")
set(CMAKE_PREFIX_PATH_ALT_SEP "${CMAKE_PREFIX_PATH_ALT_SEP}|${CMAKE_BINARY_DIR}/third_party/xml2")
set(LLDB_CMAKE_ARGS
    # Hide warnings during configure which are intended for LLVM developers.
    -Wno-dev
    -DCMAKE_BUILD_TYPE=${CANGJIE_CJDB_BUILD_TYPE}
    -DCMAKE_C_COMPILER=${LLVM_BUILD_C_COMPILER}
    -DCMAKE_CXX_COMPILER=${LLVM_BUILD_CXX_COMPILER}
    -DCMAKE_CXX_STANDARD=17
    -DCMAKE_INSTALL_PREFIX=${LLVM_GC_LLDB_INSTALL_PREFIX}
    -DCMAKE_PREFIX_PATH=${CMAKE_PREFIX_PATH_ALT_SEP}
    -DLLVM_ENABLE_PROJECTS=lldb
    -DLLVM_TARGETS_TO_BUILD=AArch64|X86
    -DLLVM_DIR=${LLVM_GC_BINARY_DIR}/lib/cmake/llvm
    -DLLVM_EXTERNAL_LIT=${LLVM_GC_BINARY_DIR}/bin/llvm-lit${CMAKE_EXECUTABLE_SUFFIX}
    -DLLVM_ENABLE_RTTI=ON)

set(LLDB_CMAKE_EXE_LINKER_FLAGS "-fstack-protector-strong")
set(LLDB_CMAKE_SHARED_LINKER_FLAGS "-fstack-protector-strong")
if(WIN32)
    list(APPEND LLDB_CMAKE_ARGS -DLLDB_ENABLE_LIBEDIT=OFF)
    set(LLDB_CMAKE_C_FLAGS "${LLDB_CMAKE_C_FLAGS} -fstack-protector-strong")
    set(LLDB_CMAKE_CXX_FLAGS "${LLDB_CMAKE_CXX_FLAGS} -fstack-protector-strong")
    set(LLDB_CMAKE_EXE_LINKER_FLAGS "${LLDB_CMAKE_EXE_LINKER_FLAGS} -Wl,--no-insert-timestamp")
    set(LLDB_CMAKE_SHARED_LINKER_FLAGS "${LLDB_CMAKE_SHARED_LINKER_FLAGS} -Wl,--no-insert-timestamp")
else()
    if(DARWIN)
        list(APPEND LLDB_CMAKE_ARGS
            -DLLDB_USE_SYSTEM_DEBUGSERVER=ON
            -DLLDB_SKIP_DSYM=ON
            -DLLDB_SKIP_STRIP=ON)
        if(CMAKE_CROSSCOMPILING)
            list(APPEND LLDB_CMAKE_ARGS ${DARWIN_CROSS_CMAKE_ARGS} -DLLVM_HOST_TRIPLE=${TRIPLE})
            if(DARWIN_CROSS_LINKER_FLAG)
                string(APPEND LLDB_CMAKE_EXE_LINKER_FLAGS " ${DARWIN_CROSS_LINKER_FLAG}")
                string(APPEND LLDB_CMAKE_SHARED_LINKER_FLAGS " ${DARWIN_CROSS_LINKER_FLAG}")
            endif()
        endif()
        if(NOT CANGJIE_BUILD_CJDB_DISABLE_PYTHON)
            set(TARGET_PYTHON_PATH $ENV{TARGET_PYTHON_PATH})
            if(TARGET_PYTHON_PATH OR CMAKE_CROSSCOMPILING)
                list(APPEND LLDB_CMAKE_ARGS -DLLDB_PYTHON_EXE_RELATIVE_PATH=bin/python3)
            endif()
            if(CMAKE_CROSSCOMPILING)
                # FindPythonAndSwig needs both plural variables to use target
                # development files alongside the host interpreter.
                cangjie_forward_cache_args(LLDB_CMAKE_ARGS
                    Python3_EXECUTABLE Python3_INCLUDE_DIRS Python3_LIBRARIES LLDB_PYTHON_EXT_SUFFIX)
            elseif(TARGET_PYTHON_PATH)
                list(APPEND LLDB_CMAKE_ARGS -DPython3_EXECUTABLE=${TARGET_PYTHON_PATH}/bin/python3)
            endif()
        endif()
        list(APPEND LLDB_CMAKE_ARGS -DLLDB_INCLUDE_TESTS=OFF)
        set(LLDB_CMAKE_INSTALL_RPATH "@loader_path/../lib")
    else()
        set(LLDB_CMAKE_C_FLAGS "${LLDB_CMAKE_C_FLAGS} ${GCC_TOOLCHAIN_FLAG} -fstack-protector-strong -D_FORTIFY_SOURCE=2")
        set(LLDB_CMAKE_CXX_FLAGS "${LLDB_CMAKE_CXX_FLAGS} ${GCC_TOOLCHAIN_FLAG} -fstack-protector-strong -ftrapv -fpie -D_FORTIFY_SOURCE=2")
        set(LLDB_CMAKE_EXE_LINKER_FLAGS "${LLDB_CMAKE_EXE_LINKER_FLAGS} -fpie -Wl,-z,relro,-z,now,-z,noexecstack")
        set(LLDB_CMAKE_SHARED_LINKER_FLAGS "${LLDB_CMAKE_SHARED_LINKER_FLAGS} -fpie -Wl,-z,relro,-z,now,-z,noexecstack")
        set(LLDB_CMAKE_INSTALL_RPATH "\\$ORIGIN/../lib")
        if(CANGJIE_CJDB_BUILD_TYPE MATCHES "^(Release|MinSizeRel)$")
            set(LLDB_CMAKE_CXX_FLAGS "${LLDB_CMAKE_CXX_FLAGS} -O2")
            set(LLDB_CMAKE_EXE_LINKER_FLAGS "${LLDB_CMAKE_EXE_LINKER_FLAGS} -s")
            set(LLDB_CMAKE_SHARED_LINKER_FLAGS "${LLDB_CMAKE_SHARED_LINKER_FLAGS} -s")
        endif()
    endif()
    if (OHOS)
        list(APPEND LLDB_CMAKE_ARGS ${LLVM_BUILD_ARG}
            -DLLDB_ENABLE_PYTHON=OFF
            -DLLDB_INCLUDE_TESTS=OFF
            -DLLDB_ENABLE_LIBEDIT=OFF
            -DNATIVE_Clang_DIR=${LLVM_GC_BINARY_DIR}/NATIVE/tools/bin
            -DNATIVE_LLVM_DIR=${LLVM_GC_BINARY_DIR}/NATIVE/tools/bin
            -DCANGJIE_TARGET_TOOLCHAIN=${CANGJIE_TARGET_TOOLCHAIN}
            -DCANGJIE_TARGET_SYSROOT=${CANGJIE_TARGET_SYSROOT}
            -DCMAKE_TOOLCHAIN_FILE=${CMAKE_CURRENT_SOURCE_DIR}/cmake/aarch64-linux-ohos_toolchain.cmake
        )
    else()
        cangjie_append_external_args(LLDB_CMAKE_ARGS LLVM_BUILD_ARG)
        list(APPEND LLDB_CMAKE_ARGS
            -DLLDB_ENABLE_LIBEDIT=1
            -DCURSES_NEED_NCURSES=1)
    endif()
endif()

if(NOT "${LLDB_CMAKE_C_FLAGS}" STREQUAL "")
    list(APPEND LLDB_CMAKE_ARGS -DCMAKE_C_FLAGS=${LLDB_CMAKE_C_FLAGS})
endif()
string(APPEND LLDB_CMAKE_CXX_FLAGS " -I\"${CMAKE_BINARY_DIR}/schema\"")
if(NOT "${LLDB_CMAKE_CXX_FLAGS}" STREQUAL "")
    list(APPEND LLDB_CMAKE_ARGS -DCMAKE_CXX_FLAGS=${LLDB_CMAKE_CXX_FLAGS})
endif()
list(APPEND LLDB_CMAKE_ARGS -DCMAKE_EXE_LINKER_FLAGS=${LLDB_CMAKE_EXE_LINKER_FLAGS})
list(APPEND LLDB_CMAKE_ARGS -DCMAKE_SHARED_LINKER_FLAGS=${LLDB_CMAKE_SHARED_LINKER_FLAGS})
if(NOT "${LLDB_CMAKE_INSTALL_RPATH}" STREQUAL "")
    list(APPEND LLDB_CMAKE_ARGS -DCMAKE_INSTALL_RPATH=${LLDB_CMAKE_INSTALL_RPATH})
endif()

set(CANGJIE_FRONTEND_LIB ${CMAKE_BINARY_DIR}/lib/libcangjie-frontend${CMAKE_SHARED_LIBRARY_SUFFIX})
set(CANGJIE_LSP_LIB ${CMAKE_BINARY_DIR}/lib/libcangjie-lsp${CMAKE_SHARED_LIBRARY_SUFFIX})
if(WIN32)
    set(CANGJIE_FRONTEND_LIB ${CMAKE_BINARY_DIR}/bin/libcangjie-frontend.dll)
    set(CANGJIE_LSP_LIB ${CMAKE_BINARY_DIR}/bin/libcangjie-lsp.dll)
endif()
set(CANGJIE_FRONTEND_IMPLIB ${CMAKE_BINARY_DIR}/lib/libcangjie-frontend.dll.a)
set(CANGJIE_LSP_IMPLIB ${CMAKE_BINARY_DIR}/lib/libcangjie-lsp.dll.a)

if(DARWIN AND NOT CMAKE_CROSSCOMPILING)
    execute_process(
        COMMAND ${TARGET_PYTHON_PATH}/bin/python3 -c "import sys; print(f'{sys.version_info[0]}.{sys.version_info[1]}')"
        OUTPUT_VARIABLE TARGET_PATHON_VERSION
        OUTPUT_STRIP_TRAILING_WHITESPACE
    )
else()
    if(Python3_VERSION MATCHES "([0-9]+)\\.([0-9]+)\\.([0-9]+)")
        set(MAJOR_VERSION "${CMAKE_MATCH_1}")
        set(MINOR_VERSION "${CMAKE_MATCH_2}")
        set(TARGET_PATHON_VERSION "${CMAKE_MATCH_1}.${CMAKE_MATCH_2}")
    endif()
endif()

if (NOT OHOS)
    if (CANGJIE_BUILD_CJDB_DISABLE_PYTHON)
        list(APPEND LLDB_CMAKE_ARGS
            -DLLDB_ENABLE_PYTHON=OFF
            -DLLDB_RELOCATABLE_PYTHON=OFF
            -DLLDB_EMBED_PYTHON_HOME=OFF
            -DLLDB_INCLUDE_TESTS=OFF
        )
    else()
        list(APPEND LLDB_CMAKE_ARGS
            -DLLDB_ENABLE_PYTHON=ON
            -DLLDB_RELOCATABLE_PYTHON=ON
            -DLLDB_EMBED_PYTHON_HOME=OFF
            -DLLDB_PYTHON_RELATIVE_PATH=lib/python${TARGET_PATHON_VERSION}/site-packages
            -DLLDB_INCLUDE_TESTS=OFF
        )
    endif()
endif()

list(APPEND LLDB_CMAKE_ARGS
    -DLLDB_ENABLE_LZMA=false
    -DLLDB_ENABLE_LIBXML2=true
    -DCANGJIE_ROOT=${CMAKE_SOURCE_DIR}
    -DCANGJIE_FRONTEND_LIB=${CANGJIE_FRONTEND_LIB}
    -DCANGJIE_FRONTEND_IMPLIB=${CANGJIE_FRONTEND_IMPLIB}
    -DCANGJIE_LSP_LIB=${CANGJIE_LSP_LIB}
    -DCANGJIE_LSP_IMPLIB=${CANGJIE_LSP_IMPLIB})

# Pass a target Python setting to LLDB. In increasing priority the value is the default, the outer
# variable, or CJCJ_LLDB_ARGS. ARGN lists aliases, e.g. the singular FindPython3 names: LLDB skips
# FindPython3 when the plural names are set, so a default there would hide a caller's singular name.
function(cjdb_append_target_python_arg output var default)
    if(CJCJ_LLDB_ARGS MATCHES "(^|;)-D${var}(:[^=;]*)?=")
        return()
    endif()
    set(value "${default}")
    foreach(name IN LISTS ARGN ITEMS ${var})
        if(${name})
            set(value "${${name}}")
        endif()
    endforeach()
    foreach(name IN LISTS ARGN)
        if(CJCJ_LLDB_ARGS MATCHES "(^|;)-D${name}(:[^=;]*)?=([^;]+)")
            set(value "${CMAKE_MATCH_3}")
        endif()
    endforeach()
    string(REPLACE ";" "|" value "${value}")
    list(APPEND ${output} "-D${var}=${value}")
    set(${output} "${${output}}" PARENT_SCOPE)
endfunction()

if(CMAKE_CROSSCOMPILING AND WIN32)
    if (NOT CANGJIE_BUILD_CJDB_DISABLE_PYTHON)
        set(TARGET_PYTHON_PATH $ENV{TARGET_PYTHON_PATH})
        list(APPEND LLDB_CMAKE_ARGS -DPython3_EXECUTABLE=${Python3_EXECUTABLE})
        cjdb_append_target_python_arg(LLDB_CMAKE_ARGS LLDB_PYTHON_EXE_RELATIVE_PATH python.exe)
        cjdb_append_target_python_arg(LLDB_CMAKE_ARGS LLDB_PYTHON_EXT_SUFFIX .pyd)
        cjdb_append_target_python_arg(LLDB_CMAKE_ARGS Python3_INCLUDE_DIRS
            ${TARGET_PYTHON_PATH}/include/python${MAJOR_VERSION}.${MINOR_VERSION} Python3_INCLUDE_DIR)
        cjdb_append_target_python_arg(LLDB_CMAKE_ARGS Python3_LIBRARIES
            ${TARGET_PYTHON_PATH}/python${MAJOR_VERSION}${MINOR_VERSION}.dll Python3_LIBRARY)
        # LLDB derives this name from Python3_VERSION, which is unset when FindPython3 is skipped.
        cjdb_append_target_python_arg(LLDB_CMAKE_ARGS LLDB_PYTHON_RUNTIME_LIBRARY_FILENAME
            python${MAJOR_VERSION}${MINOR_VERSION}.dll)
    endif()
    # CMake resolves a relative CMAKE_STRIP against the build directory, so pass a full path. It must
    # be the program alone: options would become part of the file name.
    if(IS_ABSOLUTE "${CMAKE_STRIP}")
        set(MINGW_STRIP "${CMAKE_STRIP}")
    else()
        get_filename_component(MINGW_BIN_DIR "${CMAKE_C_COMPILER}" DIRECTORY)
        find_program(MINGW_STRIP NAMES ${CMAKE_STRIP} x86_64-w64-mingw32-strip
            HINTS ${MINGW_BIN_DIR} NO_CMAKE_FIND_ROOT_PATH)
    endif()
    if(MINGW_STRIP)
        list(APPEND LLDB_CMAKE_ARGS -DCMAKE_STRIP=${MINGW_STRIP})
    endif()
    list(APPEND LLDB_CMAKE_ARGS -DCMAKE_SYSTEM_PROCESSOR=${CMAKE_SYSTEM_PROCESSOR})
    list(APPEND LLDB_CMAKE_ARGS -DCMAKE_SYSTEM_NAME=Windows)
    list(APPEND LLDB_CMAKE_ARGS -DLLVM_HOST_TRIPLE=x86_64-w64-mingw32)
    # Package directories of the host LLVM build. Any other path makes find_package fall back to an
    # LLVM installed on the host, or fail.
    list(APPEND LLDB_CMAKE_ARGS -DNATIVE_Clang_DIR=${LLVM_GC_BINARY_DIR}/NATIVE/lib/cmake/clang)
    list(APPEND LLDB_CMAKE_ARGS -DNATIVE_LLVM_DIR=${LLVM_GC_BINARY_DIR}/NATIVE/lib/cmake/llvm)
    list(APPEND LLDB_CMAKE_ARGS -DLLDB_INCLUDE_TESTS=OFF)
    set(NATIVE_BUILD_CMAKE_ARGS -Wno-dev|-Wno-deprecated|-DLLDB_INCLUDE_TESTS=OFF) 
    list(APPEND LLDB_CMAKE_ARGS -DCROSS_TOOLCHAIN_FLAGS_lldb_NATIVE=${NATIVE_BUILD_CMAKE_ARGS})
endif()

if(CMAKE_HOST_WIN32)
    list(APPEND LLDB_CMAKE_ARGS -DLLVM_PARALLEL_LINK_JOBS=1)
endif()

externalproject_get_property(cjnative SOURCE_DIR)
cangjie_append_external_args(LLDB_CMAKE_ARGS CJCJ_LLDB_ARGS)
ExternalProject_Add(
    lldb
    SOURCE_DIR ${SOURCE_DIR}
    DOWNLOAD_COMMAND ""
    BUILD_BYPRODUCTS ${LLVM_GC_LLDB_INSTALL_PREFIX}/bin/lldb
    SOURCE_SUBDIR lldb
    BINARY_DIR ${CMAKE_BINARY_DIR}/third_party/lldb-build
    LIST_SEPARATOR |
    CMAKE_ARGS ${LLDB_CMAKE_ARGS}
    USES_TERMINAL_BUILD ON
    DEPENDS cjnative
    STEP_TARGETS build configure)
# Install lldb binaries, lldb, lldb-server, etc.
install(
    DIRECTORY ${LLVM_GC_LLDB_INSTALL_PREFIX}/bin
    USE_SOURCE_PERMISSIONS
    DESTINATION third_party/llvm)

#Install lldb python modules
if(NOT CANGJIE_BUILD_CJDB_DISABLE_PYTHON AND NOT OHOS)
    install(
        DIRECTORY ${LLVM_GC_LLDB_INSTALL_PREFIX}/lib/python${TARGET_PATHON_VERSION}
        DESTINATION third_party/llvm/lib
        USE_SOURCE_PERMISSIONS
    )
    if(CMAKE_CROSSCOMPILING AND WIN32 AND CMAKE_HOST_UNIX)
        # On a Unix host LLDB links _lldb.pyd and lldb-argdumper.exe to third_party/llvm/bin. Replace
        # the links with copies, which is what a Windows host installs.
        install(CODE "
            file(GLOB_RECURSE python_files
                \"\$ENV{DESTDIR}\${CMAKE_INSTALL_PREFIX}/third_party/llvm/lib/python${TARGET_PATHON_VERSION}/*\")
            foreach(python_file IN LISTS python_files)
                if(IS_SYMLINK \"\${python_file}\")
                    get_filename_component(link_target \"\${python_file}\" REALPATH)
                    if(NOT EXISTS \"\${link_target}\")
                        message(FATAL_ERROR \"Dangling link in LLDB Python module: \${python_file}\")
                    endif()
                    file(REMOVE \"\${python_file}\")
                    configure_file(\"\${link_target}\" \"\${python_file}\" COPYONLY)
                endif()
            endforeach()")
    endif()
    if(CANGJIE_INSTALL_CJDB_SCRIPT)
        install(
            FILES ${SOURCE_DIR}/lldb/source/Plugins/Platform/MacOSX/cangjie_cjdb.py
            DESTINATION tools/script/)
    endif()
endif()

# For Windows, dlls are installed in bin directory. Import libraries are not required.
if(DARWIN)
    install(CODE "file(INSTALL DESTINATION \"\${CMAKE_INSTALL_PREFIX}/third_party/llvm/lib\"
        TYPE SHARED_LIBRARY FOLLOW_SYMLINK_CHAIN
        FILES \"${CMAKE_BINARY_DIR}/third_party/xml2/lib/libxml2.dylib\")")
    # Install lldb libraries, liblldb.so, liblldb.so.15, etc. liblldbIntelFeatures.so is not installed.
    install(
        DIRECTORY ${LLVM_GC_LLDB_INSTALL_PREFIX}/lib
        DESTINATION third_party/llvm
        USE_SOURCE_PERMISSIONS
        FILES_MATCHING
            REGEX "lib/liblldb")
elseif(NOT WIN32)
    install(CODE "file(INSTALL DESTINATION \"\${CMAKE_INSTALL_PREFIX}/third_party/llvm/lib\"
        TYPE SHARED_LIBRARY FOLLOW_SYMLINK_CHAIN
        FILES \"${CMAKE_BINARY_DIR}/third_party/xml2/lib/libxml2.so\")")
    # Install lldb libraries, liblldb.so, liblldb.so.15, etc. liblldbIntelFeatures.so is not installed.
    install(
        DIRECTORY ${LLVM_GC_LLDB_INSTALL_PREFIX}/lib
        DESTINATION third_party/llvm
        USE_SOURCE_PERMISSIONS
        FILES_MATCHING
            REGEX "lib/liblldb")
endif()
# Generate binary cjdb and its dependencies. A symbolic link of lldb will be created if it's possible,
# otherwise a copy of lldb will be created.
if(WIN32)
    install(FILES
        ${CMAKE_BINARY_DIR}/third_party/xml2/bin/libxml2.dll
        DESTINATION tools/bin/)
    install(
        PROGRAMS ${CMAKE_BINARY_DIR}/third_party/lldb/bin/lldb${CMAKE_EXECUTABLE_SUFFIX}
        DESTINATION tools/bin/
        RENAME cjdb${CMAKE_EXECUTABLE_SUFFIX})
    install(FILES
        ${CMAKE_BINARY_DIR}/third_party/llvm/bin/libclang.dll
        ${CMAKE_BINARY_DIR}/third_party/llvm/bin/libclang-cpp.dll
        ${CMAKE_BINARY_DIR}/third_party/llvm/bin/libLTO.dll
        ${CMAKE_BINARY_DIR}/third_party/lldb/bin/liblldb.dll
        DESTINATION tools/bin/)
    # MinGW LLVM DLLs are versioned by the LLVM release (LLVM-<major>.<minor>.dll and,
    # with LLVM_SPLIT_LLVM_DYLIB, LLVM-Foundation-<major>.<minor>.dll).
    install(DIRECTORY ${CMAKE_BINARY_DIR}/third_party/llvm/bin/
        DESTINATION tools/bin
        FILES_MATCHING REGEX "/(lib)?LLVM(-Foundation)?-[0-9.]+\\.dll$")
else()
    # Create symbolic link for cjdb
    add_custom_command(
        OUTPUT ${CMAKE_BINARY_DIR}/tools/bin/cjdb${CMAKE_EXECUTABLE_SUFFIX}
        COMMAND ${CMAKE_COMMAND}
            -D CMAKE_CROSSCOMPILING=${CMAKE_CROSSCOMPILING}
            -D WIN32=OFF
            -D LINK_TARGET=../../third_party/llvm/bin/lldb${CMAKE_EXECUTABLE_SUFFIX}
            -D LINK_NAME=cjdb${CMAKE_EXECUTABLE_SUFFIX}
            -D WORKING_DIR=${CMAKE_BINARY_DIR}/tools/bin
            -P "${CMAKE_SOURCE_DIR}/cmake/modules/make-symlink.cmake"
        DEPENDS cjnative)
    add_custom_target(
        cjdb ALL
        DEPENDS ${CMAKE_BINARY_DIR}/tools/bin/cjdb${CMAKE_EXECUTABLE_SUFFIX}
        COMMENT "Making cjdb${CMAKE_EXECUTABLE_SUFFIX}")
    install(
        CODE "execute_process(COMMAND ${CMAKE_COMMAND}
        -D CMAKE_CROSSCOMPILING=${CMAKE_CROSSCOMPILING}
        -D WIN32=OFF
        -D LINK_TARGET=../../third_party/llvm/bin/lldb${CMAKE_EXECUTABLE_SUFFIX}
        -D LINK_NAME=cjdb${CMAKE_EXECUTABLE_SUFFIX}
        -D WORKING_DIR=${CMAKE_INSTALL_PREFIX}/tools/bin
        -P ${CMAKE_SOURCE_DIR}/cmake/modules/make-symlink.cmake)")
    # Create symbolic link for cangjie-lsp
    add_custom_command(
        OUTPUT ${CMAKE_BINARY_DIR}/third_party/lldb/lib/libcangjie-lsp${CMAKE_SHARED_LIBRARY_SUFFIX}
        COMMAND ${CMAKE_COMMAND}
            -D CMAKE_CROSSCOMPILING=${CMAKE_CROSSCOMPILING}
            -D WIN32=OFF
            -D LINK_TARGET=../../../tools/lib/libcangjie-lsp${CMAKE_SHARED_LIBRARY_SUFFIX}
            -D LINK_NAME=libcangjie-lsp${CMAKE_SHARED_LIBRARY_SUFFIX}
            -D WORKING_DIR=${CMAKE_BINARY_DIR}/third_party/llvm/lib
            -P "${CMAKE_SOURCE_DIR}/cmake/modules/make-symlink.cmake"
        DEPENDS lldb)
    add_custom_target(
        lldb-cangjie-lsp ALL
        DEPENDS ${CMAKE_BINARY_DIR}/third_party/lldb/lib/libcangjie-lsp${CMAKE_SHARED_LIBRARY_SUFFIX}
        COMMENT "Making third_party/llvm/lib/libcangjie-lsp${CMAKE_SHARED_LIBRARY_SUFFIX}")
    install(
        CODE "execute_process(COMMAND ${CMAKE_COMMAND}
        -D CMAKE_CROSSCOMPILING=${CMAKE_CROSSCOMPILING}
        -D WIN32=OFF
        -D LINK_TARGET=../../../tools/lib/libcangjie-lsp${CMAKE_SHARED_LIBRARY_SUFFIX}
        -D LINK_NAME=libcangjie-lsp${CMAKE_SHARED_LIBRARY_SUFFIX}
        -D WORKING_DIR=${CMAKE_INSTALL_PREFIX}/third_party/llvm/lib
        -P ${CMAKE_SOURCE_DIR}/cmake/modules/make-symlink.cmake)")
    # Create symbolic link for cangjie-frontend
    add_custom_command(
        OUTPUT ${CMAKE_BINARY_DIR}/third_party/lldb/lib/libcangjie-frontend${CMAKE_SHARED_LIBRARY_SUFFIX}
        COMMAND ${CMAKE_COMMAND}
            -D CMAKE_CROSSCOMPILING=${CMAKE_CROSSCOMPILING}
            -D WIN32=OFF
            -D LINK_TARGET=../../../tools/lib/libcangjie-frontend${CMAKE_SHARED_LIBRARY_SUFFIX}
            -D LINK_NAME=libcangjie-frontend${CMAKE_SHARED_LIBRARY_SUFFIX}
            -D WORKING_DIR=${CMAKE_BINARY_DIR}/third_party/llvm/lib
            -P "${CMAKE_SOURCE_DIR}/cmake/modules/make-symlink.cmake"
        DEPENDS lldb)
    add_custom_target(
        lldb-cangjie-frontend ALL
        DEPENDS ${CMAKE_BINARY_DIR}/third_party/lldb/lib/libcangjie-frontend${CMAKE_SHARED_LIBRARY_SUFFIX}
        COMMENT "Making third_party/llvm/lib/libcangjie-frontend${CMAKE_SHARED_LIBRARY_SUFFIX}")
    install(
        CODE "execute_process(COMMAND ${CMAKE_COMMAND}
        -D CMAKE_CROSSCOMPILING=${CMAKE_CROSSCOMPILING}
        -D WIN32=OFF
        -D LINK_TARGET=../../../tools/lib/libcangjie-frontend${CMAKE_SHARED_LIBRARY_SUFFIX}
        -D LINK_NAME=libcangjie-frontend${CMAKE_SHARED_LIBRARY_SUFFIX}
        -D WORKING_DIR=${CMAKE_INSTALL_PREFIX}/third_party/llvm/lib
        -P ${CMAKE_SOURCE_DIR}/cmake/modules/make-symlink.cmake)")
endif()
