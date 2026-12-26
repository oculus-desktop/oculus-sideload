/* SPDX-License-Identifier: GPL-3.0-or-later */

bool found (string metadata) {
    var key_file = new KeyFile ();
    try {
        key_file.load_from_data (metadata, metadata.length, KeyFileFlags.NONE);
    } catch (Error e) {
        error (e.message);
    }
    return Sideload.Services.in_metadata (key_file);
}

void main (string[] args) {
    Test.init (ref args);

    Test.add_func ("/services", () => {
        assert_true (found ("[Session Bus Policy]\ncom.oculusdesktop.Services.a.b.manager=talk\n"));
        assert_true (found ("[System Bus Policy]\ncom.oculusdesktop.Services.a.b.daemon=talk\n"));
        assert_true (found ("[Session Bus Policy]\ncom.oculusdesktop.AppSchedules=talk\n"));
        assert_true (found ("[System Bus Policy]\ncom.oculusdesktop.AppFeatures=talk\n"));
        assert_false (found ("[Session Bus Policy]\norg.freedesktop.Notifications=talk\n"));
        assert_false (found ("[Application]\nname=a.b\n"));
    });

    Test.run ();
}
