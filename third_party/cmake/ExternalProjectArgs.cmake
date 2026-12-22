# ExternalProject uses "|" for list values. The outer build separates -D
# options with semicolons. Preserve escaped semicolons and rejoin bare list
# elements following a definition until the next option.
function(cangjie_append_external_args output input)
    set(args "")
    set(in_definition FALSE)
    foreach(arg IN LISTS ${input})
        string(REPLACE ";" "|" arg "${arg}")
        if(in_definition AND NOT arg MATCHES "^-")
            string(APPEND args "|${arg}")
            continue()
        endif()
        set(in_definition FALSE)
        if(arg MATCHES "^-D[^=]+=")
            set(in_definition TRUE)
        endif()
        # Caller-supplied linker flags replace the defaults, including FLAGS_INIT.
        if(DARWIN_CROSS_LINKER_FLAG AND arg MATCHES "^-DCMAKE_(EXE|SHARED|MODULE)_LINKER_FLAGS(:[^=]+)?="
           AND NOT arg MATCHES "(=| )-fuse-ld=lld( |$)")
            string(APPEND arg " ${DARWIN_CROSS_LINKER_FLAG}")
        endif()
        list(APPEND args "${arg}")
    endforeach()
    list(APPEND ${output} ${args})
    set(${output} "${${output}}" PARENT_SCOPE)
endfunction()

function(cangjie_forward_cache_args output)
    foreach(var IN LISTS ARGN)
        if(DEFINED ${var})
            string(REPLACE ";" "|" value "${${var}}")
            list(APPEND ${output} "-D${var}=${value}")
        endif()
    endforeach()
    set(${output} "${${output}}" PARENT_SCOPE)
endfunction()

if(DARWIN AND CMAKE_CROSSCOMPILING)
    # Forward the target settings without reloading darwin_toolchain.cmake,
    # which sets Cangjie-specific warning, optimization and linker flags.
    set(DARWIN_CROSS_CMAKE_ARGS)
    cangjie_forward_cache_args(DARWIN_CROSS_CMAKE_ARGS
        CMAKE_SYSTEM_NAME CMAKE_SYSTEM_PROCESSOR CMAKE_SYSROOT CMAKE_USER_MAKE_RULES_OVERRIDE_C
        CMAKE_OSX_SYSROOT CMAKE_OSX_ARCHITECTURES CMAKE_OSX_DEPLOYMENT_TARGET
        CMAKE_C_COMPILER_TARGET CMAKE_CXX_COMPILER_TARGET
        CMAKE_ASM_COMPILER CMAKE_ASM_COMPILER_TARGET CMAKE_OBJCXX_COMPILER_TARGET
        CMAKE_LINKER CMAKE_LIPO CMAKE_INSTALL_NAME_TOOL CMAKE_AR CMAKE_RANLIB CMAKE_STRIP
        CMAKE_FIND_ROOT_PATH CMAKE_FIND_ROOT_PATH_MODE_PROGRAM CMAKE_FIND_ROOT_PATH_MODE_LIBRARY
        CMAKE_FIND_ROOT_PATH_MODE_INCLUDE CMAKE_FIND_ROOT_PATH_MODE_PACKAGE CMAKE_FIND_FRAMEWORK
        CMAKE_MACOSX_RPATH CMAKE_INSTALL_NAME_DIR)

    # Apple-hosted architecture switches can still use the system linker.
    if(NOT CMAKE_HOST_APPLE)
        set(DARWIN_CROSS_LINKER_FLAG -fuse-ld=lld)
        list(APPEND DARWIN_CROSS_CMAKE_ARGS "-DCMAKE_MODULE_LINKER_FLAGS=${DARWIN_CROSS_LINKER_FLAG}")
    endif()
endif()
