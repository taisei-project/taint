include(FeatureSummary)
set_package_properties(Taint PROPERTIES
    URL "https://github.com/taisei-project/taint"
    DESCRIPTION "Taint is a stripped-down Tint with ungoogled build systems"
)

if(EXISTS "${CMAKE_CURRENT_LIST_DIR}/TaintSharedTargets.cmake")
    set(Taint_FOUND TRUE)
    include("${CMAKE_CURRENT_LIST_DIR}/TaintSharedTargets.cmake")
endif()

if(EXISTS "${CMAKE_CURRENT_LIST_DIR}/TaintStaticTargets.cmake")
    set(Taint_FOUND TRUE)
    include("${CMAKE_CURRENT_LIST_DIR}/TaintStaticTargets.cmake")

    enable_language(CXX)

    if(NOT TARGET Taint::SPIRV-Tools-opt)
        include(CMakeFindDependencyMacro)
        find_dependency(SPIRV-Tools QUIET)
        find_dependency(SPIRV-Tools-opt QUIET)
    endif()
endif()

function(_taint_create_target_alias_compat NEW_TARGET TARGET)
    if(CMAKE_VERSION VERSION_LESS "3.18")
        # Aliasing local targets is not supported on CMake < 3.18, so make it global.
        add_library(${NEW_TARGET} INTERFACE IMPORTED)
        set_target_properties(${NEW_TARGET} PROPERTIES INTERFACE_LINK_LIBRARIES "${TARGET}")
    else()
        add_library(${NEW_TARGET} ALIAS ${TARGET})
    endif()
endfunction()

# Make sure Taint::Taint always exists
if(NOT TARGET Taint::Taint)
    if(TARGET Taint::Taint-shared)
        _taint_create_target_alias_compat(Taint::Taint Taint::Taint-shared)
    elseif(TARGET Taint::Taint-static)
        _taint_create_target_alias_compat(Taint::Taint Taint::Taint-static)
    endif()
endif()
