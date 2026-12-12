project('taint', 'cpp',
    version : '0.0.0',
    license : 'BSD-3-Clause AND Zlib',
    license_files : 'LICENSE',
    meson_version : '>=1.3',
    default_options : [
        'cpp_std=c++20',
        'cpp_rtti=false',
        'cpp_eh=none',
        'warning_level=3',
    ],
)

do_install = not meson.is_subproject()
build_spv2wgsl = not meson.is_subproject()

# tint abuses spirv-opt's private parts; this is always going to pull in the subproject
# why? because fuck you that's why. thank you google. can't miss an opportunity to make
# your code as difficult as possible to reuse.
# NOTE: must be static; the subproject's lib is not versioned and not installed
spirv_tools_dep = (subproject('SPIRV-Tools', default_options : ['default_library=static']).
    get_variable('spirv_tools_opt_internal_dep'))

# this must come after SPIRV-Tools, because its subproject wants to use the subproject
# version of SPIRV-Headers.
spirv_headers_dep = dependency('SPIRV-Headers')

tint_args = [
    '-DDAWN_HAVE_UTILS_BUILD_CONFIG',
    '-DTINT_ENABLE_IR_DUMPING=0',
    '-DTINT_ENABLE_IR_VALIDATION_ASSERTS=0',
]

b_ndebug = get_option('b_ndebug')
ndebug = b_ndebug == 'true' or (b_ndebug == 'if-release' and get_option('buildtype') in ['release', 'plain'])

if not ndebug
    tint_args += '-DDAWN_ENABLE_ASSERTS'
endif

cpp = meson.get_compiler('cpp', native : false)
tint_args += cpp.get_supported_arguments(
    '-Wno-c2y-extensions',
)

if cpp.get_argument_syntax() == 'msvc'
    # msvc uses a garbage non-conformant preprocessor by default,
    # even when asked for std:c++20
    tint_args += '/Zc:preprocessor'
endif

# currently only includes stuff necessary for spirv->wgsl

tint_src = files(
    'src/tint/lang/core/binary_op.cc',
    'src/tint/lang/core/constant/composite.cc',
    'src/tint/lang/core/constant/eval.cc',
    'src/tint/lang/core/constant/invalid.cc',
    'src/tint/lang/core/constant/manager.cc',
    'src/tint/lang/core/constant/node.cc',
    'src/tint/lang/core/constant/scalar.cc',
    'src/tint/lang/core/constant/splat.cc',
    'src/tint/lang/core/constant/string.cc',
    'src/tint/lang/core/constant/value.cc',
    'src/tint/lang/core/enums.cc',
    'src/tint/lang/core/intrinsic/ctor_conv.cc',
    'src/tint/lang/core/intrinsic/data.cc',
    'src/tint/lang/core/intrinsic/table.cc',
    'src/tint/lang/core/ir/access.cc',
    'src/tint/lang/core/ir/array_count.cc',
    'src/tint/lang/core/ir/binary.cc',
    'src/tint/lang/core/ir/block.cc',
    'src/tint/lang/core/ir/block_param.cc',
    'src/tint/lang/core/ir/break_if.cc',
    'src/tint/lang/core/ir/builder.cc',
    'src/tint/lang/core/ir/builtin_call.cc',
    'src/tint/lang/core/ir/call.cc',
    'src/tint/lang/core/ir/clone_context.cc',
    'src/tint/lang/core/ir/constant.cc',
    'src/tint/lang/core/ir/constexpr_if.cc',
    'src/tint/lang/core/ir/construct.cc',
    'src/tint/lang/core/ir/continue.cc',
    'src/tint/lang/core/ir/control_instruction.cc',
    'src/tint/lang/core/ir/convert.cc',
    'src/tint/lang/core/ir/core_binary.cc',
    'src/tint/lang/core/ir/core_builtin_call.cc',
    'src/tint/lang/core/ir/core_unary.cc',
    'src/tint/lang/core/ir/disassembler.cc',
    'src/tint/lang/core/ir/discard.cc',
    'src/tint/lang/core/ir/evaluator.cc',
    'src/tint/lang/core/ir/exit.cc',
    'src/tint/lang/core/ir/exit_if.cc',
    'src/tint/lang/core/ir/exit_loop.cc',
    'src/tint/lang/core/ir/exit_switch.cc',
    'src/tint/lang/core/ir/function.cc',
    'src/tint/lang/core/ir/function_param.cc',
    'src/tint/lang/core/ir/if.cc',
    'src/tint/lang/core/ir/instruction.cc',
    'src/tint/lang/core/ir/instruction_result.cc',
    'src/tint/lang/core/ir/interpolate_string.cc',
    'src/tint/lang/core/ir/let.cc',
    'src/tint/lang/core/ir/load.cc',
    'src/tint/lang/core/ir/load_vector_element.cc',
    'src/tint/lang/core/ir/loop.cc',
    'src/tint/lang/core/ir/member_builtin_call.cc',
    'src/tint/lang/core/ir/module.cc',
    'src/tint/lang/core/ir/multi_in_block.cc',
    'src/tint/lang/core/ir/next_iteration.cc',
    'src/tint/lang/core/ir/operand_instruction.cc',
    'src/tint/lang/core/ir/override.cc',
    'src/tint/lang/core/ir/phony.cc',
    'src/tint/lang/core/ir/return.cc',
    'src/tint/lang/core/ir/store.cc',
    'src/tint/lang/core/ir/store_vector_element.cc',
    'src/tint/lang/core/ir/switch.cc',
    'src/tint/lang/core/ir/swizzle.cc',
    'src/tint/lang/core/ir/terminate_invocation.cc',
    'src/tint/lang/core/ir/terminator.cc',
    'src/tint/lang/core/ir/transform/dead_code_elimination.cc',
    'src/tint/lang/core/ir/transform/remove_terminator_args.cc',
    'src/tint/lang/core/ir/transform/rename_conflicts.cc',
    'src/tint/lang/core/ir/unary.cc',
    'src/tint/lang/core/ir/undef.cc',
    'src/tint/lang/core/ir/unreachable.cc',
    'src/tint/lang/core/ir/unused.cc',
    'src/tint/lang/core/ir/user_call.cc',
    'src/tint/lang/core/ir/validator/validate.cc',
    'src/tint/lang/core/ir/validator/validator.cc',
    'src/tint/lang/core/ir/validator/validator_function.cc',
    'src/tint/lang/core/ir/validator/validator_instructions.cc',
    'src/tint/lang/core/ir/validator/validator_io.cc',
    'src/tint/lang/core/ir/validator/validator_types.cc',
    'src/tint/lang/core/ir/value.cc',
    'src/tint/lang/core/ir/var.cc',
    'src/tint/lang/core/number.cc',
    'src/tint/lang/core/type/abstract_float.cc',
    'src/tint/lang/core/type/abstract_int.cc',
    'src/tint/lang/core/type/abstract_numeric.cc',
    'src/tint/lang/core/type/array.cc',
    'src/tint/lang/core/type/array_count.cc',
    'src/tint/lang/core/type/atomic.cc',
    'src/tint/lang/core/type/binding_array.cc',
    'src/tint/lang/core/type/bool.cc',
    'src/tint/lang/core/type/buffer.cc',
    'src/tint/lang/core/type/builtin_structs.cc',
    'src/tint/lang/core/type/depth_multisampled_texture.cc',
    'src/tint/lang/core/type/depth_texture.cc',
    'src/tint/lang/core/type/external_texture.cc',
    'src/tint/lang/core/type/f16.cc',
    'src/tint/lang/core/type/f32.cc',
    'src/tint/lang/core/type/function.cc',
    'src/tint/lang/core/type/i32.cc',
    'src/tint/lang/core/type/i8.cc',
    'src/tint/lang/core/type/input_attachment.cc',
    'src/tint/lang/core/type/invalid.cc',
    'src/tint/lang/core/type/manager.cc',
    'src/tint/lang/core/type/matrix.cc',
    'src/tint/lang/core/type/memory_view.cc',
    'src/tint/lang/core/type/multisampled_texture.cc',
    'src/tint/lang/core/type/node.cc',
    'src/tint/lang/core/type/numeric_scalar.cc',
    'src/tint/lang/core/type/pointer.cc',
    'src/tint/lang/core/type/reference.cc',
    'src/tint/lang/core/type/sampled_texture.cc',
    'src/tint/lang/core/type/sampler.cc',
    'src/tint/lang/core/type/sampler_kind.cc',
    'src/tint/lang/core/type/scalar.cc',
    'src/tint/lang/core/type/storage_texture.cc',
    'src/tint/lang/core/type/string.cc',
    'src/tint/lang/core/type/struct.cc',
    'src/tint/lang/core/type/subgroup_matrix.cc',
    'src/tint/lang/core/type/swizzle_view.cc',
    'src/tint/lang/core/type/texel_buffer.cc',
    'src/tint/lang/core/type/texture.cc',
    'src/tint/lang/core/type/texture_dimension.cc',
    'src/tint/lang/core/type/type.cc',
    'src/tint/lang/core/type/u16.cc',
    'src/tint/lang/core/type/u32.cc',
    'src/tint/lang/core/type/u64.cc',
    'src/tint/lang/core/type/u8.cc',
    'src/tint/lang/core/type/unique_node.cc',
    'src/tint/lang/core/type/vector.cc',
    'src/tint/lang/core/type/void.cc',
    'src/tint/lang/core/unary_op.cc',
    'src/tint/lang/spirv/builtin_fn.cc',
    'src/tint/lang/spirv/intrinsic/data.cc',
    'src/tint/lang/spirv/ir/builtin_call.cc',
    'src/tint/lang/spirv/reader/lower/atomics.cc',
    'src/tint/lang/spirv/reader/lower/builtins.cc',
    'src/tint/lang/spirv/reader/lower/decompose_strided_array.cc',
    'src/tint/lang/spirv/reader/lower/decompose_strided_matrix.cc',
    'src/tint/lang/spirv/reader/lower/hoist_constant_array.cc',
    'src/tint/lang/spirv/reader/lower/lower.cc',
    'src/tint/lang/spirv/reader/lower/shader_io.cc',
    'src/tint/lang/spirv/reader/lower/texture.cc',
    'src/tint/lang/spirv/reader/lower/transpose_row_major.cc',
    'src/tint/lang/spirv/reader/lower/vector_element_pointer.cc',
    'src/tint/lang/spirv/reader/parser/parser.cc',
    'src/tint/lang/spirv/reader/reader.cc',
    'src/tint/lang/spirv/type/explicit_layout_array.cc',
    'src/tint/lang/spirv/type/image.cc',
    'src/tint/lang/spirv/type/literal.cc',
    'src/tint/lang/spirv/type/sampled_image.cc',
    'src/tint/lang/spirv/validate/validate.cc',
    'src/tint/lang/wgsl/ast/accessor_expression.cc',
    'src/tint/lang/wgsl/ast/alias.cc',
    'src/tint/lang/wgsl/ast/assignment_statement.cc',
    'src/tint/lang/wgsl/ast/attribute.cc',
    'src/tint/lang/wgsl/ast/binary_expression.cc',
    'src/tint/lang/wgsl/ast/binding_attribute.cc',
    'src/tint/lang/wgsl/ast/blend_src_attribute.cc',
    'src/tint/lang/wgsl/ast/block_statement.cc',
    'src/tint/lang/wgsl/ast/bool_literal_expression.cc',
    'src/tint/lang/wgsl/ast/break_if_statement.cc',
    'src/tint/lang/wgsl/ast/break_statement.cc',
    'src/tint/lang/wgsl/ast/builder.cc',
    'src/tint/lang/wgsl/ast/builtin_attribute.cc',
    'src/tint/lang/wgsl/ast/call_expression.cc',
    'src/tint/lang/wgsl/ast/call_statement.cc',
    'src/tint/lang/wgsl/ast/case_selector.cc',
    'src/tint/lang/wgsl/ast/case_statement.cc',
    'src/tint/lang/wgsl/ast/color_attribute.cc',
    'src/tint/lang/wgsl/ast/compound_assignment_statement.cc',
    'src/tint/lang/wgsl/ast/const.cc',
    'src/tint/lang/wgsl/ast/const_assert.cc',
    'src/tint/lang/wgsl/ast/continue_statement.cc',
    'src/tint/lang/wgsl/ast/diagnostic_attribute.cc',
    'src/tint/lang/wgsl/ast/diagnostic_control.cc',
    'src/tint/lang/wgsl/ast/diagnostic_directive.cc',
    'src/tint/lang/wgsl/ast/diagnostic_rule_name.cc',
    'src/tint/lang/wgsl/ast/discard_statement.cc',
    'src/tint/lang/wgsl/ast/enable.cc',
    'src/tint/lang/wgsl/ast/expression.cc',
    'src/tint/lang/wgsl/ast/extension.cc',
    'src/tint/lang/wgsl/ast/float_literal_expression.cc',
    'src/tint/lang/wgsl/ast/for_loop_statement.cc',
    'src/tint/lang/wgsl/ast/function.cc',
    'src/tint/lang/wgsl/ast/group_attribute.cc',
    'src/tint/lang/wgsl/ast/id_attribute.cc',
    'src/tint/lang/wgsl/ast/identifier.cc',
    'src/tint/lang/wgsl/ast/identifier_expression.cc',
    'src/tint/lang/wgsl/ast/if_statement.cc',
    'src/tint/lang/wgsl/ast/increment_decrement_statement.cc',
    'src/tint/lang/wgsl/ast/index_accessor_expression.cc',
    'src/tint/lang/wgsl/ast/input_attachment_index_attribute.cc',
    'src/tint/lang/wgsl/ast/int_literal_expression.cc',
    'src/tint/lang/wgsl/ast/interpolate_attribute.cc',
    'src/tint/lang/wgsl/ast/interpolated_string_expression.cc',
    'src/tint/lang/wgsl/ast/invariant_attribute.cc',
    'src/tint/lang/wgsl/ast/let.cc',
    'src/tint/lang/wgsl/ast/literal_expression.cc',
    'src/tint/lang/wgsl/ast/location_attribute.cc',
    'src/tint/lang/wgsl/ast/loop_statement.cc',
    'src/tint/lang/wgsl/ast/member_accessor_expression.cc',
    'src/tint/lang/wgsl/ast/module.cc',
    'src/tint/lang/wgsl/ast/must_use_attribute.cc',
    'src/tint/lang/wgsl/ast/node.cc',
    'src/tint/lang/wgsl/ast/override.cc',
    'src/tint/lang/wgsl/ast/parameter.cc',
    'src/tint/lang/wgsl/ast/phony_expression.cc',
    'src/tint/lang/wgsl/ast/pipeline_stage.cc',
    'src/tint/lang/wgsl/ast/requires.cc',
    'src/tint/lang/wgsl/ast/return_statement.cc',
    'src/tint/lang/wgsl/ast/stage_attribute.cc',
    'src/tint/lang/wgsl/ast/statement.cc',
    'src/tint/lang/wgsl/ast/string_literal_expression.cc',
    'src/tint/lang/wgsl/ast/struct.cc',
    'src/tint/lang/wgsl/ast/struct_member.cc',
    'src/tint/lang/wgsl/ast/struct_member_align_attribute.cc',
    'src/tint/lang/wgsl/ast/struct_member_size_attribute.cc',
    'src/tint/lang/wgsl/ast/subgroup_size_attribute.cc',
    'src/tint/lang/wgsl/ast/switch_statement.cc',
    'src/tint/lang/wgsl/ast/templated_identifier.cc',
    'src/tint/lang/wgsl/ast/type_decl.cc',
    'src/tint/lang/wgsl/ast/unary_op_expression.cc',
    'src/tint/lang/wgsl/ast/var.cc',
    'src/tint/lang/wgsl/ast/variable.cc',
    'src/tint/lang/wgsl/ast/variable_decl_statement.cc',
    'src/tint/lang/wgsl/ast/while_statement.cc',
    'src/tint/lang/wgsl/ast/workgroup_attribute.cc',
    'src/tint/lang/wgsl/enums.cc',
    'src/tint/lang/wgsl/intrinsic/ctor_conv.cc',
    'src/tint/lang/wgsl/intrinsic/data.cc',
    'src/tint/lang/wgsl/ir/atomic_vec2u_to_from_u64.cc',
    'src/tint/lang/wgsl/ir/builtin_call.cc',
    'src/tint/lang/wgsl/ir/unary.cc',
    'src/tint/lang/wgsl/program/program.cc',
    'src/tint/lang/wgsl/program/program_builder.cc',
    'src/tint/lang/wgsl/reserved_words.cc',
    'src/tint/lang/wgsl/resolver/dependency_graph.cc',
    'src/tint/lang/wgsl/resolver/incomplete_type.cc',
    'src/tint/lang/wgsl/resolver/resolve.cc',
    'src/tint/lang/wgsl/resolver/resolver.cc',
    'src/tint/lang/wgsl/resolver/sem_helper.cc',
    'src/tint/lang/wgsl/resolver/uniformity.cc',
    'src/tint/lang/wgsl/resolver/unresolved_identifier.cc',
    'src/tint/lang/wgsl/resolver/validator.cc',
    'src/tint/lang/wgsl/sem/accessor_expression.cc',
    'src/tint/lang/wgsl/sem/array.cc',
    'src/tint/lang/wgsl/sem/array_count.cc',
    'src/tint/lang/wgsl/sem/behavior.cc',
    'src/tint/lang/wgsl/sem/block_statement.cc',
    'src/tint/lang/wgsl/sem/break_if_statement.cc',
    'src/tint/lang/wgsl/sem/builtin_enum_expression.cc',
    'src/tint/lang/wgsl/sem/builtin_fn.cc',
    'src/tint/lang/wgsl/sem/call.cc',
    'src/tint/lang/wgsl/sem/call_target.cc',
    'src/tint/lang/wgsl/sem/expression.cc',
    'src/tint/lang/wgsl/sem/for_loop_statement.cc',
    'src/tint/lang/wgsl/sem/function.cc',
    'src/tint/lang/wgsl/sem/function_expression.cc',
    'src/tint/lang/wgsl/sem/if_statement.cc',
    'src/tint/lang/wgsl/sem/index_accessor_expression.cc',
    'src/tint/lang/wgsl/sem/info.cc',
    'src/tint/lang/wgsl/sem/load.cc',
    'src/tint/lang/wgsl/sem/loop_statement.cc',
    'src/tint/lang/wgsl/sem/materialize.cc',
    'src/tint/lang/wgsl/sem/member_accessor_expression.cc',
    'src/tint/lang/wgsl/sem/module.cc',
    'src/tint/lang/wgsl/sem/node.cc',
    'src/tint/lang/wgsl/sem/statement.cc',
    'src/tint/lang/wgsl/sem/struct.cc',
    'src/tint/lang/wgsl/sem/switch_statement.cc',
    'src/tint/lang/wgsl/sem/type_expression.cc',
    'src/tint/lang/wgsl/sem/value_constructor.cc',
    'src/tint/lang/wgsl/sem/value_conversion.cc',
    'src/tint/lang/wgsl/sem/value_expression.cc',
    'src/tint/lang/wgsl/sem/variable.cc',
    'src/tint/lang/wgsl/sem/while_statement.cc',
    'src/tint/lang/wgsl/writer/ast_printer/ast_printer.cc',
    'src/tint/lang/wgsl/writer/ir_to_program/ir_to_program.cc',
    'src/tint/lang/wgsl/writer/output.cc',
    'src/tint/lang/wgsl/writer/raise/ptr_to_ref.cc',
    'src/tint/lang/wgsl/writer/raise/raise.cc',
    'src/tint/lang/wgsl/writer/raise/value_to_let.cc',
    'src/tint/lang/wgsl/writer/writer.cc',
    'src/tint/utils/diagnostic/diagnostic.cc',
    'src/tint/utils/diagnostic/formatter.cc',
    'src/tint/utils/diagnostic/source.cc',
    'src/tint/utils/ice/debugger.cc',
    'src/tint/utils/ice/ice.cc',
    'src/tint/utils/result.cc',
    'src/tint/utils/rtti/castable.cc',
    'src/tint/utils/rtti/switch.cc',
    'src/tint/utils/strconv/float_to_string.cc',
    'src/tint/utils/symbol/generation_id.cc',
    'src/tint/utils/symbol/symbol.cc',
    'src/tint/utils/symbol/symbol_table.cc',
    'src/tint/utils/text/string.cc',
    'src/tint/utils/text/string_stream.cc',
    'src/tint/utils/text/styled_text.cc',
    'src/tint/utils/text/unicode.cc',
    'src/tint/utils/text_generator/text_generator.cc',
)

libtint = static_library('tint',
    tint_src,
    cpp_args : tint_args,
    dependencies : [spirv_tools_dep, spirv_headers_dep],
    build_by_default : false,
    gnu_symbol_visibility : 'hidden',
    override_options : ['cpp_std=c++20'],
)

tint_dep = declare_dependency(
    # NOTE: don't put compile_args here, they get leaked into the static .pc
    link_with : libtint,
    include_directories : include_directories('src'),
    dependencies : spirv_tools_dep,
)

taint_link_args = []
taint_link_depends = []
version_script = meson.current_source_dir() / 'taint.map'
version_script_arg = '-Wl,--version-script=' + version_script
cxx = meson.get_compiler('cpp')

# sadly -fvisibility=hidden is not enough; libstdc++ template crap somehow leaks exported symbols
if cxx.has_link_argument(version_script_arg)
    taint_link_args += version_script_arg
    taint_link_depends += files('taint.map')
endif

libtaint = library('taint',
    'taint.cc',
    cpp_args : tint_args,
    cpp_shared_args: ['-DTAINT_BUILDING_SHARED'],
    link_args : taint_link_args,
    link_depends : taint_link_depends,
    build_by_default : not meson.is_subproject(),
    install : do_install,
    dependencies : tint_dep,
    gnu_symbol_visibility : 'hidden',
    version : meson.project_version(),
    include_directories : include_directories('include'),
    override_options : ['cpp_std=c++20'],
)

if do_install
    install_headers('include/taint.h')

    pkgconf = import('pkgconfig')
    pkgconf.generate(libtaint,
      description : 'SPIR-V to WGSL translation library based on tint',
    )

    cmake = import('cmake',
      required : get_option('install_cmake'),
      disabler : true)

    prefix = get_option('prefix')
    cmake_dir = get_option('libdir') / 'cmake' / 'Taint'
    default_library = get_option('default_library')

    shared_name = ''
    static_name = ''
    implib_name = ''

    fs = import('fs')

    if default_library == 'shared'
        shared_name = fs.name(libtaint.full_path())
    elif default_library == 'static'
        static_name = fs.name(libtaint.full_path())
    else
        shared_name = fs.name(libtaint.get_shared_lib().full_path())
        static_name = fs.name(libtaint.get_static_lib().full_path())
    endif

    if shared_name != '' and host_machine.system() in ['windows', 'cygwin']
        implib_name = cxx.get_argument_syntax() == 'msvc' ? 'taint.lib' : 'libtaint.dll.a'
    endif

    cmake.configure_package_config_file(
        name : 'Taint',
        input : 'cmake/TaintConfig-meson.cmake.in',
        install_dir : cmake_dir,
        configuration : {
            'LIBDIR' : fs.relative_to(prefix / get_option('libdir'), prefix),
            'BINDIR' : fs.relative_to(prefix / get_option('bindir'), prefix),
            'INCLUDEDIR' : fs.relative_to(prefix / get_option('includedir'), prefix),
            'SHARED_NAME' : shared_name,
            'IMPLIB_NAME' : implib_name,
            'STATIC_NAME' : static_name,
        },
    )

    cmake.write_basic_package_version_file(
        name : 'Taint',
        version : meson.project_version(),
        compatibility : 'SameMajorVersion',
        install_dir : cmake_dir,
    )
endif

taint_dep = declare_dependency(
    include_directories : include_directories('include'),
    link_with : libtaint,
)

meson.override_dependency('taint', taint_dep)

if build_spv2wgsl
  add_languages('c', native : false)
  executable('spv2wgsl', 'spv2wgsl.c',
    install : false,
    build_by_default : true,
    dependencies : taint_dep,
  )
endif
