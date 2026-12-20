/*
 * SPDX-License-Identifier: GPL-3.0-or-later
 * SPDX-FileCopyrightText: 2026 Oculus Desktop
 */

/* The app installs services on the computer: Software shows what they may do and asks before installing */
public class Sideload.ServicesView : AbstractView {
    public string? app_name { get; construct; }
    public string? app_id { get; construct; }

    public ServicesView (string? app_name, string? app_id) {
        Object (app_name: app_name, app_id: app_id);
    }

    construct {
        badge.gicon = new ThemedIcon ("dialog-warning");

        primary_label.label = _("Install “%s” from Software").printf (app_name ?? app_id ?? "");
        secondary_label.label = _("This app installs its own services on this computer, so it can't be installed from a file or link.");

        var close_button = new Gtk.Button.with_label (_("Close")) {
            action_name = "app.quit"
        };

        var software_button = new Gtk.Button.with_label (_("Open Software")) {
            sensitive = app_id != null
        };
        software_button.add_css_class (Granite.STYLE_CLASS_SUGGESTED_ACTION);
        software_button.clicked.connect (() => open_software.begin ());

        button_box.append (close_button);
        button_box.append (software_button);
    }

    private async void open_software () {
        try {
            yield AppInfo.launch_default_for_uri_async ("appstream://" + app_id, null, null);
            GLib.Application.get_default ().quit ();
        } catch (Error e) {
            secondary_label.label = _("Software could not be opened: %s").printf (e.message);
        }
    }
}
