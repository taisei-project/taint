cmake_minimum_required(VERSION 3.22...4.3)
project(taint
    LANGUAGES CXX
    VERSION 0.0.0
)

include(CheckLinkerFlag)
include(CMakeDependentOption)
include(GNUInstallDirs)

set(CMAKE_CXX_SCAN_FOR_MODULES OFF)

#[==[
if TARGET SPIRV-Tools-opt:
    use pre-exising SPIRV-Tools-opt target and TAINT_SPIRV_TOOLS_BINARY_DIR
else if !TAINT_VENDORED:
    use find_package AND TAINT_SPIRV_TOOLS_BINARY_DIR
else if TAINT_DOWNLOAD:
    use fetch
else:
    use TAINT_SPIRV_HEADERS_SOURCE_DIR, TAINT_SPIRV_TOOLS_SOURCE_DIR
]==]

cmake_dependent_option(TAINT_VENDORED "Build dependencies (SPIRV-Headers and SPIRV-Tools)" ON "NOT TARGET SPIRV-Tools-opt" OFF)
cmake_dependent_option(TAINT_DOWNLOAD "Download dependencies (SPIRV-Headers and SPIRV-Tools)" ON "NOT TARGET SPIRV-Tools-opt AND TAINT_VENDORED" OFF)
set(TAINT_SPIRV_HEADERS_SOURCE_DIR "" CACHE PATH "SPIRV-Headers Source Directory for Tint (used by Taint) (used when NOT TARGET SPIRV-Tools-opt && TAINT_VENDORED && !TAINT_DOWNLOAD)")
set(TAINT_SPIRV_TOOLS_SOURCE_DIR "" CACHE PATH "SPIRV-Tools Source Directory for Tint (used by Taint) (used when TARGET SPIRV-Tools-opt || !TAINT_VENDORED || !TAINT_DOWNLOAD)")
set(TAINT_SPIRV_TOOLS_BINARY_DIR "" CACHE PATH "SPIRV-Tools Binary Directory for Tint (contains non-public build-time artifacts) (used by Taint) (used when TARGET SPIRV-Tools-opt || !TAINT_VENDORED)")

option(TAINT_INSTALL "Enable taint install targets" ${PROJECT_IS_TOP_LEVEL})
option(TAINT_BUILD_SPV2WGSL "Build spv2wgsl executable" ON)
cmake_dependent_option(TAINT_SHARED_SPIRV_TOOLS "Build SPIRV-Tools as a shared library" OFF "NOT TARGET SPIRV-Tools-opt AND TAINT_VENDORED" OFF)

set(TAINT_BUILD_SHARED_LIBS ${BUILD_SHARED_LIBS})

if(BUILD_SHARED_LIBS)
    set(CMAKE_POSITION_INDEPENDENT_CODE TRUE)
endif()

set(install_spirv_tools_opt )

set(spirv_tools_additional_dirs )

if(TARGET SPIRV-Tools-opt)
    message(STATUS "Taint is using pre-exising SPIRV-Tools-opt target")
    if(NOT IS_DIRECTORY "${TAINT_SPIRV_TOOLS_SOURCE_DIR}")
        message(FATAL_ERROR "Tint requires source directory of SPIRV-Tools (define TAINT_SPIRV_TOOLS_SOURCE_DIR)")
    endif()
    if(NOT IS_DIRECTORY "${TAINT_SPIRV_TOOLS_BINARY_DIR}")
        message(FATAL_ERROR "Tint requires binary directory of SPIRV-Tools (define TAINT_SPIRV_TOOLS_BINARY_DIR)")
    endif()
    message(STATUS "Taint is using pre-exising SPIRV-Tools-opt target")
    set(spirv_tools_additional_dirs "${TAINT_SPIRV_TOOLS_SOURCE_DIR}" "${TAINT_SPIRV_TOOLS_BINARY_DIR}")
elseif(NOT TAINT_VENDORED)
    message(STATUS "Taint is using find_package to detect SPIRV-Tools")
    find_package(SPIRV-Tools REQUIRED)
    find_package(SPIRV-Tools-opt REQUIRED)
    if(NOT TARGET SPIRV-Tools-opt)
        message(FATAL_ERROR "SPIRV-Tools CMake package does not provide SPIRV-Tools-opt target")
    endif()
    if(NOT IS_DIRECTORY "${TAINT_SPIRV_TOOLS_SOURCE_DIR}")
        message(FATAL_ERROR "Tint requires source directory of SPIRV-Tools (define TAINT_SPIRV_TOOLS_SOURCE_DIR)")
    endif()
    if(NOT IS_DIRECTORY "${TAINT_SPIRV_TOOLS_BINARY_DIR}")
        message(FATAL_ERROR "Tint requires binary directory of SPIRV-Tools (define TAINT_SPIRV_TOOLS_BINARY_DIR)")
    endif()
    set(spirv_tools_additional_dirs "${TAINT_SPIRV_TOOLS_SOURCE_DIR}" "${TAINT_SPIRV_TOOLS_BINARY_DIR}")
else()
    # Enable SPIRV-Tools static targets
    if(TAINT_SHARED_SPIRV_TOOLS)
        # Use SPIRV-Tools + SPIRV-Tools-opt
        set(SPIRV_TOOLS_BUILD_STATIC OFF CACHE BOOL "Enable SPIRV-Tools static libraries (forced to OFF)" FORCE)
        set(BUILD_SHARED_LIBS TRUE)
        set(install_spirv_tools_opt SPIRV-Tools SPIRV-Tools-opt)
    else()
        # Use SPIRV-Tools-static + SPIRV-Tools-opt
        set(SPIRV_TOOLS_BUILD_STATIC ON CACHE BOOL "Enable SPIRV-Tools static libraries (forced to ON)" FORCE)
        set(BUILD_SHARED_LIBS FALSE)
        if(NOT TAINT_BUILD_SHARED_LIBS)
            set(install_spirv_tools_opt SPIRV-Tools-static SPIRV-Tools-opt)
        endif()
    endif()
    set(SKIP_SPIRV_TOOLS_INSTALL ON CACHE BOOL "Disable SPIRV-Tools installation" FORCE)
    set(SPIRV_SKIP_TESTS ON CACHE BOOL "Disable SPIRV-Tools tests" FORCE)
    if(TAINT_DOWNLOAD)
        message(STATUS "Download/configure/build SPIRV-Headers and SPIRV-Tools")
        include(FetchContent)
        FetchContent_Declare(
            spirv_headers
            EXCLUDE_FROM_ALL
            GIT_REPOSITORY https://github.com/KhronosGroup/SPIRV-Headers.git
            GIT_TAG        04fd3caa1e8267e4d95c806cad901181728e1006 # v1.202609.0
        )
        FetchContent_Declare(
            spirv_tools
            EXCLUDE_FROM_ALL
            GIT_REPOSITORY https://github.com/KhronosGroup/SPIRV-Tools.git
            GIT_TAG        ef96ed763b43b59b33b31b362f09a02b729fa1c9 # v2026.4
        )
        FetchContent_MakeAvailable(spirv_headers spirv_tools)
        set(spirv_tools_additional_dirs
            "${spirv_headers_SOURCE_DIR}"
            "${spirv_tools_SOURCE_DIR}"
            "${spirv_tools_BINARY_DIR}"
        )
    else()
        message(STATUS "Using SPIRV-Headers and SPIRV-Tools sources from variables")
        if(NOT IS_DIRECTORY "${TAINT_SPIRV_HEADERS_SOURCE_DIR}")
            message(FATAL_ERROR "TAINT_SPIRV_HEADERS_SOURCE_DIR=${TAINT_SPIRV_HEADERS_SOURCE_DIR} is not a directory")
        endif()
        if(NOT IS_DIRECTORY "${TAINT_SPIRV_TOOLS_SOURCE_DIR}")
            message(FATAL_ERROR "TAINT_SPIRV_TOOLS_SOURCE_DIR=${TAINT_SPIRV_TOOLS_SOURCE_DIR} is not a directory")
        endif()

        add_subdirectory("${TAINT_SPIRV_HEADERS_SOURCE_DIR}" "${CMAKE_CURRENT_BINARY_DIR}/SPIRV-Headers" EXCLUDE_FROM_ALL)
        add_subdirectory("${TAINT_SPIRV_TOOLS_SOURCE_DIR}" "${CMAKE_CURRENT_BINARY_DIR}/SPIRV-Tools" EXCLUDE_FROM_ALL)
        set(spirv_tools_additional_dirs
            "${TAINT_SPIRV_HEADERS_SOURCE_DIR}"
            "${TAINT_SPIRV_TOOLS_SOURCE_DIR}"
            "${CMAKE_CURRENT_BINARY_DIR}/SPIRV-Tools"
        )
    endif()
    if(MSVC AND BUILD_SHARED_LIBS)
        # SPIRV-Tools and SPIRV-Tools-opt do not export symbols when building with MSVC
        set_property(TARGET SPIRV-Tools SPIRV-Tools-opt PROPERTY WINDOWS_EXPORT_ALL_SYMBOLS TRUE)
    endif()
endif()

set(BUILD_SHARED_LIBS ${TAINT_BUILD_SHARED_LIBS})

function(target_taint_compile_options TARGET)
    # Disable Exception Handling
    if(CMAKE_CXX_COMPILER_ID MATCHES "MSVC")
        target_compile_options(${TARGET} PRIVATE $<$<COMPILE_LANGUAGE:CXX>:-EHs-c->)
    else()
        target_compile_options(${TARGET} PRIVATE $<$<COMPILE_LANGUAGE:CXX>:-fno-exceptions>)
    endif()
    # Disable RTTI (Run-Time Type Information)
    if(CMAKE_CXX_COMPILER_ID MATCHES "MSVC")
        target_compile_options(${TARGET} PRIVATE $<$<COMPILE_LANGUAGE:CXX>:-GR->)
    else()
        target_compile_options(${TARGET} PRIVATE $<$<COMPILE_LANGUAGE:CXX>:-fno-rtti>)
    endif()
    # Warning flags
    if(CMAKE_CXX_COMPILER_ID MATCHES "MSVC")
        target_compile_options(${TARGET} PRIVATE -W3)
    endif()
endfunction()

add_library(taint_tint STATIC
    src/tint/lang/core/binary_op.cc
    src/tint/lang/core/constant/composite.cc
    src/tint/lang/core/constant/eval.cc
    src/tint/lang/core/constant/invalid.cc
    src/tint/lang/core/constant/manager.cc
    src/tint/lang/core/constant/node.cc
    src/tint/lang/core/constant/scalar.cc
    src/tint/lang/core/constant/splat.cc
    src/tint/lang/core/constant/string.cc
    src/tint/lang/core/constant/value.cc
    src/tint/lang/core/enums.cc
    src/tint/lang/core/intrinsic/ctor_conv.cc
    src/tint/lang/core/intrinsic/data.cc
    src/tint/lang/core/intrinsic/table.cc
    src/tint/lang/core/ir/access.cc
    src/tint/lang/core/ir/array_count.cc
    src/tint/lang/core/ir/binary.cc
    src/tint/lang/core/ir/block.cc
    src/tint/lang/core/ir/block_param.cc
    src/tint/lang/core/ir/break_if.cc
    src/tint/lang/core/ir/builder.cc
    src/tint/lang/core/ir/builtin_call.cc
    src/tint/lang/core/ir/call.cc
    src/tint/lang/core/ir/clone_context.cc
    src/tint/lang/core/ir/constant.cc
    src/tint/lang/core/ir/constexpr_if.cc
    src/tint/lang/core/ir/construct.cc
    src/tint/lang/core/ir/continue.cc
    src/tint/lang/core/ir/control_instruction.cc
    src/tint/lang/core/ir/convert.cc
    src/tint/lang/core/ir/core_binary.cc
    src/tint/lang/core/ir/core_builtin_call.cc
    src/tint/lang/core/ir/core_unary.cc
    src/tint/lang/core/ir/disassembler.cc
    src/tint/lang/core/ir/discard.cc
    src/tint/lang/core/ir/evaluator.cc
    src/tint/lang/core/ir/exit.cc
    src/tint/lang/core/ir/exit_if.cc
    src/tint/lang/core/ir/exit_loop.cc
    src/tint/lang/core/ir/exit_switch.cc
    src/tint/lang/core/ir/function.cc
    src/tint/lang/core/ir/function_param.cc
    src/tint/lang/core/ir/if.cc
    src/tint/lang/core/ir/instruction.cc
    src/tint/lang/core/ir/instruction_result.cc
    src/tint/lang/core/ir/interpolate_string.cc
    src/tint/lang/core/ir/let.cc
    src/tint/lang/core/ir/load.cc
    src/tint/lang/core/ir/load_vector_element.cc
    src/tint/lang/core/ir/loop.cc
    src/tint/lang/core/ir/member_builtin_call.cc
    src/tint/lang/core/ir/module.cc
    src/tint/lang/core/ir/multi_in_block.cc
    src/tint/lang/core/ir/next_iteration.cc
    src/tint/lang/core/ir/operand_instruction.cc
    src/tint/lang/core/ir/override.cc
    src/tint/lang/core/ir/phony.cc
    src/tint/lang/core/ir/return.cc
    src/tint/lang/core/ir/store.cc
    src/tint/lang/core/ir/store_vector_element.cc
    src/tint/lang/core/ir/switch.cc
    src/tint/lang/core/ir/swizzle.cc
    src/tint/lang/core/ir/terminate_invocation.cc
    src/tint/lang/core/ir/terminator.cc
    src/tint/lang/core/ir/transform/dead_code_elimination.cc
    src/tint/lang/core/ir/transform/remove_terminator_args.cc
    src/tint/lang/core/ir/transform/rename_conflicts.cc
    src/tint/lang/core/ir/unary.cc
    src/tint/lang/core/ir/undef.cc
    src/tint/lang/core/ir/unreachable.cc
    src/tint/lang/core/ir/unused.cc
    src/tint/lang/core/ir/user_call.cc
    src/tint/lang/core/ir/validator/validate.cc
    src/tint/lang/core/ir/validator/validator.cc
    src/tint/lang/core/ir/validator/validator_function.cc
    src/tint/lang/core/ir/validator/validator_instructions.cc
    src/tint/lang/core/ir/validator/validator_io.cc
    src/tint/lang/core/ir/validator/validator_types.cc
    src/tint/lang/core/ir/value.cc
    src/tint/lang/core/ir/var.cc
    src/tint/lang/core/number.cc
    src/tint/lang/core/type/abstract_float.cc
    src/tint/lang/core/type/abstract_int.cc
    src/tint/lang/core/type/abstract_numeric.cc
    src/tint/lang/core/type/array.cc
    src/tint/lang/core/type/array_count.cc
    src/tint/lang/core/type/atomic.cc
    src/tint/lang/core/type/binding_array.cc
    src/tint/lang/core/type/bool.cc
    src/tint/lang/core/type/buffer.cc
    src/tint/lang/core/type/builtin_structs.cc
    src/tint/lang/core/type/depth_multisampled_texture.cc
    src/tint/lang/core/type/depth_texture.cc
    src/tint/lang/core/type/external_texture.cc
    src/tint/lang/core/type/f16.cc
    src/tint/lang/core/type/f32.cc
    src/tint/lang/core/type/function.cc
    src/tint/lang/core/type/i32.cc
    src/tint/lang/core/type/i8.cc
    src/tint/lang/core/type/input_attachment.cc
    src/tint/lang/core/type/invalid.cc
    src/tint/lang/core/type/manager.cc
    src/tint/lang/core/type/matrix.cc
    src/tint/lang/core/type/memory_view.cc
    src/tint/lang/core/type/multisampled_texture.cc
    src/tint/lang/core/type/node.cc
    src/tint/lang/core/type/numeric_scalar.cc
    src/tint/lang/core/type/pointer.cc
    src/tint/lang/core/type/reference.cc
    src/tint/lang/core/type/sampled_texture.cc
    src/tint/lang/core/type/sampler.cc
    src/tint/lang/core/type/sampler_kind.cc
    src/tint/lang/core/type/scalar.cc
    src/tint/lang/core/type/storage_texture.cc
    src/tint/lang/core/type/string.cc
    src/tint/lang/core/type/struct.cc
    src/tint/lang/core/type/subgroup_matrix.cc
    src/tint/lang/core/type/swizzle_view.cc
    src/tint/lang/core/type/texel_buffer.cc
    src/tint/lang/core/type/texture.cc
    src/tint/lang/core/type/texture_dimension.cc
    src/tint/lang/core/type/type.cc
    src/tint/lang/core/type/u16.cc
    src/tint/lang/core/type/u32.cc
    src/tint/lang/core/type/u64.cc
    src/tint/lang/core/type/u8.cc
    src/tint/lang/core/type/unique_node.cc
    src/tint/lang/core/type/vector.cc
    src/tint/lang/core/type/void.cc
    src/tint/lang/core/unary_op.cc
    src/tint/lang/spirv/builtin_fn.cc
    src/tint/lang/spirv/intrinsic/data.cc
    src/tint/lang/spirv/ir/builtin_call.cc
    src/tint/lang/spirv/reader/lower/atomics.cc
    src/tint/lang/spirv/reader/lower/builtins.cc
    src/tint/lang/spirv/reader/lower/decompose_strided_array.cc
    src/tint/lang/spirv/reader/lower/decompose_strided_matrix.cc
    src/tint/lang/spirv/reader/lower/lower.cc
    src/tint/lang/spirv/reader/lower/shader_io.cc
    src/tint/lang/spirv/reader/lower/texture.cc
    src/tint/lang/spirv/reader/lower/transpose_row_major.cc
    src/tint/lang/spirv/reader/lower/vector_element_pointer.cc
    src/tint/lang/spirv/reader/parser/parser.cc
    src/tint/lang/spirv/reader/reader.cc
    src/tint/lang/spirv/type/explicit_layout_array.cc
    src/tint/lang/spirv/type/image.cc
    src/tint/lang/spirv/type/literal.cc
    src/tint/lang/spirv/type/sampled_image.cc
    src/tint/lang/spirv/validate/validate.cc
    src/tint/lang/wgsl/ast/accessor_expression.cc
    src/tint/lang/wgsl/ast/alias.cc
    src/tint/lang/wgsl/ast/assignment_statement.cc
    src/tint/lang/wgsl/ast/attribute.cc
    src/tint/lang/wgsl/ast/binary_expression.cc
    src/tint/lang/wgsl/ast/binding_attribute.cc
    src/tint/lang/wgsl/ast/blend_src_attribute.cc
    src/tint/lang/wgsl/ast/block_statement.cc
    src/tint/lang/wgsl/ast/bool_literal_expression.cc
    src/tint/lang/wgsl/ast/break_if_statement.cc
    src/tint/lang/wgsl/ast/break_statement.cc
    src/tint/lang/wgsl/ast/builder.cc
    src/tint/lang/wgsl/ast/builtin_attribute.cc
    src/tint/lang/wgsl/ast/call_expression.cc
    src/tint/lang/wgsl/ast/call_statement.cc
    src/tint/lang/wgsl/ast/case_selector.cc
    src/tint/lang/wgsl/ast/case_statement.cc
    src/tint/lang/wgsl/ast/color_attribute.cc
    src/tint/lang/wgsl/ast/compound_assignment_statement.cc
    src/tint/lang/wgsl/ast/const.cc
    src/tint/lang/wgsl/ast/const_assert.cc
    src/tint/lang/wgsl/ast/continue_statement.cc
    src/tint/lang/wgsl/ast/diagnostic_attribute.cc
    src/tint/lang/wgsl/ast/diagnostic_control.cc
    src/tint/lang/wgsl/ast/diagnostic_directive.cc
    src/tint/lang/wgsl/ast/diagnostic_rule_name.cc
    src/tint/lang/wgsl/ast/discard_statement.cc
    src/tint/lang/wgsl/ast/enable.cc
    src/tint/lang/wgsl/ast/expression.cc
    src/tint/lang/wgsl/ast/extension.cc
    src/tint/lang/wgsl/ast/float_literal_expression.cc
    src/tint/lang/wgsl/ast/for_loop_statement.cc
    src/tint/lang/wgsl/ast/function.cc
    src/tint/lang/wgsl/ast/group_attribute.cc
    src/tint/lang/wgsl/ast/id_attribute.cc
    src/tint/lang/wgsl/ast/identifier.cc
    src/tint/lang/wgsl/ast/identifier_expression.cc
    src/tint/lang/wgsl/ast/if_statement.cc
    src/tint/lang/wgsl/ast/increment_decrement_statement.cc
    src/tint/lang/wgsl/ast/index_accessor_expression.cc
    src/tint/lang/wgsl/ast/input_attachment_index_attribute.cc
    src/tint/lang/wgsl/ast/int_literal_expression.cc
    src/tint/lang/wgsl/ast/interpolate_attribute.cc
    src/tint/lang/wgsl/ast/interpolated_string_expression.cc
    src/tint/lang/wgsl/ast/invariant_attribute.cc
    src/tint/lang/wgsl/ast/let.cc
    src/tint/lang/wgsl/ast/literal_expression.cc
    src/tint/lang/wgsl/ast/location_attribute.cc
    src/tint/lang/wgsl/ast/loop_statement.cc
    src/tint/lang/wgsl/ast/member_accessor_expression.cc
    src/tint/lang/wgsl/ast/module.cc
    src/tint/lang/wgsl/ast/must_use_attribute.cc
    src/tint/lang/wgsl/ast/node.cc
    src/tint/lang/wgsl/ast/override.cc
    src/tint/lang/wgsl/ast/parameter.cc
    src/tint/lang/wgsl/ast/phony_expression.cc
    src/tint/lang/wgsl/ast/pipeline_stage.cc
    src/tint/lang/wgsl/ast/requires.cc
    src/tint/lang/wgsl/ast/return_statement.cc
    src/tint/lang/wgsl/ast/stage_attribute.cc
    src/tint/lang/wgsl/ast/statement.cc
    src/tint/lang/wgsl/ast/string_literal_expression.cc
    src/tint/lang/wgsl/ast/struct.cc
    src/tint/lang/wgsl/ast/struct_member.cc
    src/tint/lang/wgsl/ast/struct_member_align_attribute.cc
    src/tint/lang/wgsl/ast/struct_member_size_attribute.cc
    src/tint/lang/wgsl/ast/subgroup_size_attribute.cc
    src/tint/lang/wgsl/ast/switch_statement.cc
    src/tint/lang/wgsl/ast/templated_identifier.cc
    src/tint/lang/wgsl/ast/type_decl.cc
    src/tint/lang/wgsl/ast/unary_op_expression.cc
    src/tint/lang/wgsl/ast/var.cc
    src/tint/lang/wgsl/ast/variable.cc
    src/tint/lang/wgsl/ast/variable_decl_statement.cc
    src/tint/lang/wgsl/ast/while_statement.cc
    src/tint/lang/wgsl/ast/workgroup_attribute.cc
    src/tint/lang/wgsl/enums.cc
    src/tint/lang/wgsl/intrinsic/ctor_conv.cc
    src/tint/lang/wgsl/intrinsic/data.cc
    src/tint/lang/wgsl/ir/atomic_vec2u_to_from_u64.cc
    src/tint/lang/wgsl/ir/builtin_call.cc
    src/tint/lang/wgsl/ir/unary.cc
    src/tint/lang/wgsl/program/program.cc
    src/tint/lang/wgsl/program/program_builder.cc
    src/tint/lang/wgsl/reserved_words.cc
    src/tint/lang/wgsl/resolver/dependency_graph.cc
    src/tint/lang/wgsl/resolver/incomplete_type.cc
    src/tint/lang/wgsl/resolver/resolve.cc
    src/tint/lang/wgsl/resolver/resolver.cc
    src/tint/lang/wgsl/resolver/sem_helper.cc
    src/tint/lang/wgsl/resolver/uniformity.cc
    src/tint/lang/wgsl/resolver/unresolved_identifier.cc
    src/tint/lang/wgsl/resolver/validator.cc
    src/tint/lang/wgsl/sem/accessor_expression.cc
    src/tint/lang/wgsl/sem/array.cc
    src/tint/lang/wgsl/sem/array_count.cc
    src/tint/lang/wgsl/sem/behavior.cc
    src/tint/lang/wgsl/sem/block_statement.cc
    src/tint/lang/wgsl/sem/break_if_statement.cc
    src/tint/lang/wgsl/sem/builtin_enum_expression.cc
    src/tint/lang/wgsl/sem/builtin_fn.cc
    src/tint/lang/wgsl/sem/call.cc
    src/tint/lang/wgsl/sem/call_target.cc
    src/tint/lang/wgsl/sem/expression.cc
    src/tint/lang/wgsl/sem/for_loop_statement.cc
    src/tint/lang/wgsl/sem/function.cc
    src/tint/lang/wgsl/sem/function_expression.cc
    src/tint/lang/wgsl/sem/if_statement.cc
    src/tint/lang/wgsl/sem/index_accessor_expression.cc
    src/tint/lang/wgsl/sem/info.cc
    src/tint/lang/wgsl/sem/load.cc
    src/tint/lang/wgsl/sem/loop_statement.cc
    src/tint/lang/wgsl/sem/materialize.cc
    src/tint/lang/wgsl/sem/member_accessor_expression.cc
    src/tint/lang/wgsl/sem/module.cc
    src/tint/lang/wgsl/sem/node.cc
    src/tint/lang/wgsl/sem/statement.cc
    src/tint/lang/wgsl/sem/struct.cc
    src/tint/lang/wgsl/sem/switch_statement.cc
    src/tint/lang/wgsl/sem/type_expression.cc
    src/tint/lang/wgsl/sem/value_constructor.cc
    src/tint/lang/wgsl/sem/value_conversion.cc
    src/tint/lang/wgsl/sem/value_expression.cc
    src/tint/lang/wgsl/sem/variable.cc
    src/tint/lang/wgsl/sem/while_statement.cc
    src/tint/lang/wgsl/writer/ast_printer/ast_printer.cc
    src/tint/lang/wgsl/writer/ir_to_program/ir_to_program.cc
    src/tint/lang/wgsl/writer/output.cc
    src/tint/lang/wgsl/writer/raise/ptr_to_ref.cc
    src/tint/lang/wgsl/writer/raise/raise.cc
    src/tint/lang/wgsl/writer/raise/value_to_let.cc
    src/tint/lang/wgsl/writer/writer.cc
    src/tint/utils/diagnostic/diagnostic.cc
    src/tint/utils/diagnostic/formatter.cc
    src/tint/utils/diagnostic/source.cc
    src/tint/utils/ice/debugger.cc
    src/tint/utils/ice/ice.cc
    src/tint/utils/result.cc
    src/tint/utils/rtti/castable.cc
    src/tint/utils/rtti/switch.cc
    src/tint/utils/strconv/float_to_string.cc
    src/tint/utils/symbol/generation_id.cc
    src/tint/utils/symbol/symbol.cc
    src/tint/utils/symbol/symbol_table.cc
    src/tint/utils/text/string.cc
    src/tint/utils/text/string_stream.cc
    src/tint/utils/text/styled_text.cc
    src/tint/utils/text/unicode.cc
    src/tint/utils/text_generator/text_generator.cc
)
target_include_directories(taint_tint PUBLIC "$<BUILD_INTERFACE:${CMAKE_CURRENT_SOURCE_DIR}>")
target_include_directories(taint_tint PUBLIC "$<BUILD_INTERFACE:${CMAKE_CURRENT_SOURCE_DIR}/src>")
target_include_directories(taint_tint PUBLIC "$<BUILD_INTERFACE:${spirv_tools_additional_dirs}>")
target_compile_features(taint_tint PRIVATE cxx_std_20)
target_link_libraries(taint_tint PRIVATE SPIRV-Tools-opt)
target_compile_definitions(taint_tint PUBLIC
    $<BUILD_INTERFACE:
        DAWN_HAVE_UTILS_BUILD_CONFIG
        TINT_ENABLE_IR_DUMPING=0
        TINT_ENABLE_IR_VALIDATION_ASSERTS=0
        $<$<NOT:$<CONFIG:RELEASE>>:DAWN_ENABLE_ASSERTS>
    >
)
target_taint_compile_options(taint_tint)
set_property(TARGET taint_tint PROPERTY CXX_VISIBILITY_PRESET hidden)
if(BUILD_SHARED_LIBS)
    set_property(TARGET taint_tint PROPERTY POSITION_INDEPENDENT_CODE TRUE)
endif()
if(MSVC)
    target_compile_options(taint_tint PUBLIC /Zc:preprocessor)
endif()

if(BUILD_SHARED_LIBS)
    set(taint_name Taint-shared)
else()
    set(taint_name Taint-static)
endif()

add_library(${taint_name}
    taint.cc
)
target_taint_compile_options(${taint_name})
add_library(Taint::${taint_name} ALIAS ${taint_name})
add_library(Taint::Taint ALIAS ${taint_name})
target_include_directories(${taint_name} PUBLIC "$<BUILD_INTERFACE:${PROJECT_SOURCE_DIR}/include>")
target_include_directories(${taint_name} PUBLIC "$<INSTALL_INTERFACE:${CMAKE_INSTALL_INCLUDEDIR}>")
target_compile_definitions(${taint_name} PRIVATE "$<$<BOOL:${BUILD_SHARED_LIBS}>:TAINT_BUILDING_SHARED>")
target_compile_features(${taint_name} PRIVATE cxx_std_20)
target_link_libraries(${taint_name} PRIVATE taint_tint)
set_property(TARGET ${taint_name} PROPERTY CXX_VISIBILITY_PRESET hidden)
if(BUILD_SHARED_LIBS AND WIN32)
    set_property(TARGET ${taint_name} PROPERTY PREFIX "")
endif()
if(BUILD_SHARED_LIBS OR NOT MSVC)
    set_property(TARGET ${taint_name} PROPERTY OUTPUT_NAME taint)
endif()
if(BUILD_SHARED_LIBS)
    check_linker_flag(CXX "-Wl,--version-script=${PROJECT_SOURCE_DIR}/taint.map" TAINT_SUPPORT_VERSION_SCRIPT)
    if(TAINT_SUPPORT_VERSION_SCRIPT)
        target_link_options(${taint_name} PRIVATE "-Wl,--version-script=${PROJECT_SOURCE_DIR}/taint.map")
    endif()
endif()

if(TAINT_BUILD_SPV2WGSL)
    enable_language(C)
    add_executable(spv2wgsl spv2wgsl.c)
    target_taint_compile_options(spv2wgsl)
    target_link_Libraries(spv2wgsl PRIVATE Taint::Taint)
endif()

if(TAINT_INSTALL)
    install(FILES include/taint.h DESTINATION "${CMAKE_INSTALL_INCLUDEDIR}")
    if(MSVC)
        set(INSTALL_CMAKEDIR_DEFAULT "cmake")
    else()
        set(INSTALL_CMAKEDIR_DEFAULT "${CMAKE_INSTALL_LIBDIR}/cmake/Taint")
    endif()
    set(TAINT_INSTALL_CMAKEDIR "${INSTALL_CMAKEDIR_DEFAULT}" CACHE PATH "Taint CMake install dir")
    if(BUILD_SHARED_LIBS)
        install(TARGETS ${taint_name} ${install_spirv_tools_opt} EXPORT taintExports)
        install(EXPORT taintExports NAMESPACE Taint:: FILE TaintSharedTargets.cmake DESTINATION "${TAINT_INSTALL_CMAKEDIR}")
        export(TARGETS ${taint_name} ${install_spirv_tools_opt} NAMESPACE Taint:: FILE TaintSharedTargets.cmake)
    else()
        install(TARGETS ${taint_name} ${install_spirv_tools_opt} taint_tint EXPORT taintExports)
        install(EXPORT taintExports NAMESPACE Taint:: FILE TaintStaticTargets.cmake DESTINATION "${TAINT_INSTALL_CMAKEDIR}")
        export(TARGETS ${taint_name} taint_tint ${install_spirv_tools_opt} NAMESPACE Taint:: FILE TaintStaticTargets.cmake)
    endif()
    configure_file(cmake/TaintConfig.cmake "TaintConfig.cmake" COPYONLY)
    install(FILES cmake/TaintConfig.cmake DESTINATION "${TAINT_INSTALL_CMAKEDIR}")

    if(TAINT_BUILD_SHARED_LIBS)
        set(PKGCONFIG_TAINT_LIBS "")
    else()
        set(PKGCONFIG_TAINT_LIBS "-lSPIRV-tools -lSPIRV-tools-opt -ltaint_tint")
    endif()
    configure_file(cmake/taint.pc.in taint.pc @ONLY)
    install(FILES "${CMAKE_CURRENT_BINARY_DIR}/taint.pc" DESTINATION "${CMAKE_INSTALL_LIBDIR}/pkgconfig")

    if(TAINT_BUILD_SPV2WGSL)
        install(TARGETS spv2wgsl)
    endif()
endif()
