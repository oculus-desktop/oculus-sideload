/*
 * SPDX-License-Identifier: GPL-3.0-or-later
 * SPDX-FileCopyrightText: 2026 Oculus Desktop
 */

/* Apps that install services on the computer (oculus-app-services) come from Software only */
namespace Sideload.Services {
    public const string APPSTREAM_KEY = "com.oculusdesktop.services";

    /* Such an app's sandbox reaches its own services, or its timers, by these names */
    public bool in_metadata (KeyFile metadata) {
        foreach (unowned var group in new string[] { "Session Bus Policy", "System Bus Policy" }) {
            if (!metadata.has_group (group)) {
                continue;
            }
            try {
                foreach (unowned var name in metadata.get_keys (group)) {
                    if (name.has_prefix ("com.oculusdesktop.Services.") || name == "com.oculusdesktop.AppSchedules"
                        || name == "com.oculusdesktop.AppServices" || name == "com.oculusdesktop.AppFeatures"
                        || name == "com.oculusdesktop.PanelIndicators") {
                        return true;
                    }
                }
            } catch (KeyFileError e) {
                warning (e.message);
            }
        }
        return false;
    }
}
