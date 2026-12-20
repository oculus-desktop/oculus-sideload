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
        assert (found ("[Session Bus Policy]\ncom.oculusdesktop.Services.a.b.manager=talk\n"));
        assert (found ("[System Bus Policy]\ncom.oculusdesktop.Services.a.b.daemon=talk\n"));
        assert (found ("[Session Bus Policy]\ncom.oculusdesktop.AppSchedules=talk\n"));
        assert (!found ("[Session Bus Policy]\norg.freedesktop.Notifications=talk\n"));
        assert (!found ("[Application]\nname=a.b\n"));
    });

    Test.run ();
}
