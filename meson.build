project(
    'com.oculusdesktop.sideload', 
    'vala', 'c',
    version: '27.0',
    meson_version: '>= 0.59'
)

gnome = import('gnome')
i18n = import('i18n')

add_global_arguments('-DGETTEXT_PACKAGE="@0@"'.format (meson.project_name()), language:'c')

vapi_dir = join_paths(meson.current_source_dir(), 'vapi')
add_project_arguments(['--vapidir', vapi_dir], language: 'vala')

config_data = configuration_data()
config_data.set_quoted('LOCALEDIR', join_paths(get_option('prefix'), get_option('localedir')))
config_data.set_quoted('GETTEXT_PACKAGE', meson.project_name())
config_file = configure_file(
    input: 'src/Config.vala.in',
    output: '@BASENAME@',
    configuration: config_data
)

# Everything but main(), so the tests drive the same code
sideload_sources = files(
    'src/Utils/AsyncMutex.vala',
    'src/Utils/Services.vala',
    'src/Views/AbstractView.vala',
    'src/Views/ErrorView.vala',
    'src/Views/MainView.vala',
    'src/Views/ProgressView.vala',
    'src/Views/ServicesView.vala',
    'src/Views/SuccessView.vala',
    'src/Application.vala',
    'src/MainWindow.vala',
    'src/FlatpakFile.vala',
    'src/FlatpakRefFile.vala',
    'src/FlatpakBundleFile.vala',
)

sideload_deps = [
    dependency ('flatpak', version: '>=1.1.2'),
    dependency ('glib-2.0'),
    dependency ('gobject-2.0'),
    dependency ('granite-9', version: '>=9.0.0'),
    dependency ('gtk4'),
    dependency ('libxml-2.0'),
]

executable(
    meson.project_name(),
    config_file,
    sideload_sources,
    'src/Main.vala',
    dependencies: sideload_deps,
    install : true
)

test('services', executable(
    'services-test',
    'tests/ServicesTest.vala',
    'src/Utils/Services.vala',
    dependencies: [dependency('glib-2.0'), dependency('gobject-2.0')]
))

subdir('data')
subdir('po')
subdir('tests')

gnome.post_install(
    glib_compile_schemas: true,
    update_desktop_database: true
)
