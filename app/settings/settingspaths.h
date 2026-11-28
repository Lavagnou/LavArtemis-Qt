#pragma once

#include <QString>

// Where the settings files live: artemis-settings.ini (ArtemisSettings), profiles.json (ProfileManager),
// keyboard-macros.json (KeyMacroManager).
//
// Windows: %APPDATA%\<organisation>\<application> (AppDataLocation, Roaming), never %LOCALAPPDATA%: the MSI
// of 0.7.0-dev.8 to dev.11 removes %LOCALAPPDATA%\<InstallFolder> with util:RemoveFolderEx at every upgrade, not
// only on uninstall, and that wiped the micro, the theme, the profiles and the macros at each update (user's
// report, 2026-11-28). An installed MSI keeps its own tables, so the one already on the PC still does it once:
// the files must not be there when it runs. Elsewhere: AppConfigLocation, as before.
namespace SettingsPaths
{
    // The folder (created if missing)
    QString dir();

    // The full path of a settings file in dir()
    QString file(const QString& name);

    // Once at startup, before any of the three is read: a file still in the old folder (AppConfigLocation) and
    // not yet in dir() is copied there. Never overwrites.
    void migrateOnce();
}
