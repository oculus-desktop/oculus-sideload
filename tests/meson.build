# Built only for `meson test`
test_schemas = custom_target('test-schemas',
    input: '../data/sideload.gschema.xml',
    output: 'gschemas.compiled',
    command: [find_program('glib-compile-schemas'), '--targetdir=@OUTDIR@', meson.project_source_root() / 'data'],
    build_by_default: false
)

test('window',
    executable(
        'test-window',
        'WindowTest.vala', sideload_sources, config_file,
        dependencies: sideload_deps,
        build_by_default: false
    ),
    depends: test_schemas,
    env: [
        'GSETTINGS_SCHEMA_DIR=' + meson.current_build_dir(),
        'GSETTINGS_BACKEND=memory',
        # No system bus: nobody is asked whether this account is supervised
        'DBUS_SYSTEM_BUS_ADDRESS=unix:path=/nonexistent',
        'LANGUAGE=C'
    ]
)
