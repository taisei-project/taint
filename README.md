# Taint

Taint ([pick your favorite definition, they all fit](https://www.merriam-webster.com/dictionary/taint)) is a
stripped-down fork/wrapper of Tint from Google's [Dawn](https://dawn.googlesource.com/dawn/) repo with a sane (read:
ungoogled) build system and [a (soon-to-be) stable C API](include/taint.h).

It is focused entirely on SPIR-V to WGSL conversion and nothing else. No other functionality will be provided without a
very good reason.

Because versioning is an alien concept to most google libraries, we generally try to follow whatever revision of Dawn
the current stable Chromium release ships. The [`pull-upstream.sh`](pull-upstream.sh) script is used to fetch and merge
the latest changes. The source file list is manually maintained however, and may need to be fixed after a pull.

## Versioning

Taint uses semantic-ish versioning: `MAJOR.MINOR.PATCH`, where:
  * `MAJOR` is bumped for incompatible API/ABI changes; hopefully stays `1` forever.
  * `MINOR` is bumped when a new Tint is pulled from upstream. This is just a counter, there is no mapping to upstream
    revisions here.
  * `PATCH` is updated for compatible Taint-side changes/bugfixes.

The "semantic-ish versioning" guarnatees apply to the Taint API and ABI only, not Tint's behavior. We do not carry Tint
patches, complain to google if an update breaks your shaders.

## Building

### Meson

Taint uses [Meson](https://mesonbuild.com/) as its primary and recommended build system. You can use it as a meson
subproject or install it system-wide. When installed, a `pkgconfig` file is provided for integration with other build
systems. Optionally, CMake package config files are also installed if CMake is available at build time and the
`install_cmake` option hasn't been disabled.

Tint (and therefore Taint) depends on `SPIRV-Headers` and `SPIRV-Tools`. Unfortunately, Tint is naughty and likes to
play with `SPIRV-Tools-opt`'s private parts. For that reason, we pull in our [mesonified fork of
`SPIRV-Tools`](https://github.com/taisei-project/SPIRV-Tools/tree/meson-2026.4) and link it statically. It's based on a
stable version of `SPIRV-Tools` (currently `v2026.4`), and may need to be occasionally updated manually if a new version
of Tint breaks. Thank google for not giving a shit; at least we don't pin random git commits here.

If installing the static variant, all objects are merged into a single 'fat' `libtaint.a` library.

### CMake

The CMake build system exists because I am unfortunately unable to force everyone to abandon CMake and rewrite their
stuff in Meson, as nice as that would be. Use it if you need to integrate Taint into an existing CMake-based project and
the `taint.pc` and `FindTaint.cmake` provided by the Meson install don't work for you. In particualr, it's useful if
your project already links to its own version of `SPIRV-Tools`.

The CMake build has been contributed by [@madebr](https://github.com/madebr) for use in
[SDL_shadercross](https://github.com/libsdl-org/SDL_shadercross).
