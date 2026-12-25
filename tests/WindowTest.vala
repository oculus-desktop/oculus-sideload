/* SPDX-License-Identifier: GPL-3.0-or-later */
// The install window, driven with files on disk. Nothing here reaches the network: the repositories named don't exist.

[CCode (cname = "g_assert_cmpint", cheader_filename = "glib.h")]
extern void assert_cmpint64 (int64 n1, CompareOperator cmp, int64 n2);

class Catalog : Sideload.FlatpakFile {
    public Catalog () {
        Object (file: File.new_for_path ("/nonexistent"));
    }

    public override async string? get_id () { return "org.example.App"; }
    public override async string? get_name () { return appdata_name; }
    public override async void get_details (Cancellable? cancellable = null) {}
    public override async void install (Cancellable cancellable) throws Error {}
    public override async void launch () {}

    public bool read (string xml, string id) {
        try {
            var path = Path.build_filename (DirUtils.make_tmp ("sideload-test-XXXXXX"), "appstream.xml");
            FileUtils.set_contents (path, xml);
            return parse_xml (File.new_for_path (path), id);
        } catch (Error e) {
            error (e.message);
        }
    }
}

Sideload.Application app;

File put (string name, string contents) {
    try {
        var path = Path.build_filename (DirUtils.make_tmp ("sideload-test-XXXXXX"), name);
        FileUtils.set_contents (path, contents);
        return File.new_for_path (path);
    } catch (Error e) {
        error (e.message);
    }
}

File ref_file (string extra = "Title=Example Editor\n") {
    return put ("example.flatpakref",
                  "[Flatpak Ref]\nName=org.example.App\nBranch=stable\nUrl=file:///nonexistent/repo\n" + extra);
}

void spin_until (owned SourceFunc done) {
    var deadline = get_monotonic_time () + 20 * TimeSpan.SECOND;
    while (!done ()) {
        assert_cmpint64 (get_monotonic_time (), CompareOperator.LT, deadline);
        MainContext.default ().iteration (false);
        Thread.usleep (1000);
    }
}

// The widgets on screen: a stack only shows one of its pages
void walk (Gtk.Widget widget, GenericArray<Gtk.Widget> found) {
    found.add (widget);
    var stack = widget as Gtk.Stack;
    if (stack != null) {
        if (stack.visible_child != null) walk (stack.visible_child, found);
        return;
    }
    for (var child = widget.get_first_child (); child != null; child = child.get_next_sibling ()) {
        walk (child, found);
    }
}

bool shows (Gtk.Widget root, string text) {
    var found = new GenericArray<Gtk.Widget> ();
    walk (root, found);
    foreach (unowned var widget in found.data) {
        var label = widget as Gtk.Label;
        if (label != null && text in label.label) return true;
    }
    return false;
}

Gtk.Button? button (Gtk.Widget root, string text) {
    var found = new GenericArray<Gtk.Widget> ();
    walk (root, found);
    foreach (unowned var widget in found.data) {
        var b = widget as Gtk.Button;
        if (b != null && b.label == text) return b;
    }
    return null;
}

Gtk.CheckButton check (Gtk.Widget root) {
    var found = new GenericArray<Gtk.Widget> ();
    walk (root, found);
    foreach (unowned var widget in found.data) {
        if (widget is Gtk.CheckButton) return (Gtk.CheckButton) widget;
    }
    assert_not_reached ();
}

Sideload.MainWindow show_window (File file) {
    var window = new Sideload.MainWindow (app, file);
    window.present ();
    return window;
}

void test_ref_names () {
    var loop = new MainLoop ();
    var titled = new Sideload.FlatpakRefFile (ref_file ());
    var untitled = new Sideload.FlatpakRefFile (ref_file (""));
    var broken = new Sideload.FlatpakRefFile (put ("broken.flatpakref", "not a key file"));
    string? id = null, name = null, fallback = null, none = "unset";
    Test.expect_message (null, LogLevelFlags.LEVEL_WARNING, "*");
    titled.get_id.begin ((o, r) => {
        id = titled.get_id.end (r);
        titled.get_name.begin ((o2, r2) => {
            name = titled.get_name.end (r2);
            untitled.get_name.begin ((o3, r3) => {
                fallback = untitled.get_name.end (r3);
                broken.get_id.begin ((o4, r4) => {
                    none = broken.get_id.end (r4);
                    loop.quit ();
                });
            });
        });
    });
    loop.run ();
    assert_cmpstr (id, CompareOperator.EQ, "org.example.App");
    assert_cmpstr (name, CompareOperator.EQ, "Example Editor");
    assert_cmpstr (fallback, CompareOperator.EQ, "org.example.App");
    assert_null (none);
}

void test_appstream () {
    var xml = """<components><component>
        <id>org.example.App</id><name xml:lang="de">Beispiel</name><name>Example</name>
        <custom><value key="com.oculusdesktop.services">yes</value></custom>
        </component></components>""";
    var file = new Catalog ();
    assert_true (file.read (xml, "org.example.App"));
    assert_true (file.ships_services);
    string? name = null;
    var loop = new MainLoop ();
    file.get_name.begin ((o, r) => {
        name = file.get_name.end (r);
        loop.quit ();
    });
    loop.run ();
    assert_cmpstr (name, CompareOperator.EQ, "Example");

    var plain = new Catalog ();
    assert_true (plain.read ("<components><component><id>a.b</id></component></components>", "a.b"));
    assert_false (plain.ships_services);
}

// What the permissions line says for each kind of access, and that installing waits for "I understand"
void test_permissions () {
    var window = show_window (ref_file ());
    Sideload.FlatpakFile.PermissionsFlags[] flags = {
        Sideload.FlatpakFile.PermissionsFlags.ESCAPE_SANDBOX,
        Sideload.FlatpakFile.PermissionsFlags.SYSTEM_BUS,
        Sideload.FlatpakFile.PermissionsFlags.HOME_READ,
        Sideload.FlatpakFile.PermissionsFlags.NETWORK
    };
    string[] expected = { "advanced permissions", "advanced permissions", "file and folder permissions",
                          "Doesn't request advanced system permissions" };
    for (int i = 0; i < flags.length; i++) {
        var view = new Sideload.MainView ();
        view.display_ref_details ("12 MB", i == 0, flags[i]);
        assert_true (shows (view, expected[i]));
        assert_true (shows (view, "Download size may be up to 12 MB"));
        assert_true (shows (view, "Other apps from this distributor") == (i == 0));
    }

    var bundle = new Sideload.MainView ();
    bundle.display_bundle_details ("3 MB", true, false);
    assert_true (shows (bundle, "Install size may be up to 3 MB"));
    assert_true (shows (bundle, "Updates to this app will not be reviewed"));
    assert_false (shows (bundle, "Other apps from this distributor"));

    var requested = 0;
    bundle.install_request.connect (() => requested++);
    var install = button (bundle, "Install Anyway");
    assert_false (install.sensitive);
    check (bundle).active = true;
    assert_true (install.sensitive);
    install.clicked ();
    assert_cmpint (requested, CompareOperator.EQ, 1);
    window.destroy ();
}

void test_install_that_fails () {
    var window = show_window (ref_file ());
    spin_until (() => shows (window, "Trust and install “Example Editor”?") && shows (window, "Unknown download size"));
    check (window).active = true;
    button (window, "Install Anyway").clicked ();
    spin_until (() => shows (window, "Install failed"));
    assert_nonnull (button (window, "Close"));
    window.destroy ();
}

void test_unusable_files () {
    var window = show_window (put ("notes.txt", "just some notes\n"));
    assert_true (shows (window, "This does not appear to be a valid flatpak/flatpakref file"));
    window.destroy ();

    window = show_window (File.new_for_path ("/nonexistent/app.flatpakref"));
    assert_true (shows (window, "Unable to query content type"));
    window.destroy ();

    window = show_window (put ("broken.flatpak", "not a bundle"));
    assert_true (shows (window, "Install failed"));
    assert_true (shows (window, "does not seem to be valid"));
    window.destroy ();
}

void test_result_views () {
    var window = show_window (ref_file ());
    var settings = new Settings ("io.elementary.sideload");

    var done = new Sideload.SuccessView ("Example", Sideload.SuccessView.SuccessType.INSTALLED);
    assert_true (shows (done, "“Example” has been installed"));
    assert_true (shows (done, "uninstall"));
    // The box remembers what the person chose
    assert_false (check (done).active);
    check (done).active = true;
    assert_true (settings.get_boolean ("trash-on-success"));
    settings.reset ("trash-on-success");

    var already = new Sideload.SuccessView (null, Sideload.SuccessView.SuccessType.ALREADY_INSTALLED);
    assert_true (shows (already, "This app is already installed"));
    assert_true (shows (already, "No changes were made."));

    var services = new Sideload.ServicesView (null, "org.example.App");
    assert_true (shows (services, "Install “org.example.App” from Software"));
    assert_true (button (services, "Open Software").sensitive);
    assert_false (button (new Sideload.ServicesView ("Example", null), "Open Software").sensitive);

    var unsigned = new Sideload.ErrorView (Flatpak.Error.UNTRUSTED, "GPG: no signature");
    assert_true (shows (unsigned, "not signed with a trusted signature"));
    assert_true (shows (new Sideload.ErrorView (-1, "disk on fire"), "disk on fire"));
    assert_true (shows (new Sideload.ErrorView (-1, null), "An unknown error occurred."));

    var progress = new Sideload.ProgressView (Sideload.ProgressView.ProgressType.REF_INSTALL);
    progress.app_name = "Example";
    progress.status = "Downloading";
    progress.progress = 0.5;
    assert_true (shows (progress, "Installing “Example”"));
    assert_true (shows (progress, "Downloading"));
    window.destroy ();
}

int main (string[] args) {
    Test.init (ref args);
    Log.set_always_fatal (LogLevelFlags.LEVEL_ERROR | LogLevelFlags.LEVEL_CRITICAL);
    if (!Gtk.init_check ()) {
        return 77;
    }

    app = new Sideload.Application ();
    try {
        app.register ();
    } catch (Error e) {
        error (e.message);
    }

    Test.add_func ("/ref/names", test_ref_names);
    Test.add_func ("/appstream", test_appstream);
    Test.add_func ("/window/permissions", test_permissions);
    Test.add_func ("/window/failed-install", test_install_that_fails);
    Test.add_func ("/window/unusable-files", test_unusable_files);
    Test.add_func ("/window/results", test_result_views);
    return Test.run ();
}
