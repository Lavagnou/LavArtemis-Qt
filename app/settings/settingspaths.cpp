#include "settingspaths.h"

#include <QDebug>
#include <QDir>
#include <QFile>
#include <QStandardPaths>

namespace SettingsPaths
{

static QString oldDir()
{
    return QStandardPaths::writableLocation(QStandardPaths::AppConfigLocation);
}

QString dir()
{
#ifdef Q_OS_WIN32
    const QString path = QStandardPaths::writableLocation(QStandardPaths::AppDataLocation);
#else
    const QString path = oldDir();
#endif
    QDir().mkpath(path);
    return path;
}

QString file(const QString& name)
{
    return dir() + QLatin1Char('/') + name;
}

void migrateOnce()
{
    const QString from = oldDir();
    const QString to = dir();
    if (QDir(from) == QDir(to)) {
        return;
    }
    for (const char* name : {"artemis-settings.ini", "profiles.json", "keyboard-macros.json"}) {
        const QString src = from + QLatin1Char('/') + QLatin1String(name);
        const QString dst = to + QLatin1Char('/') + QLatin1String(name);
        if (QFile::exists(src) && !QFile::exists(dst)) {
            if (QFile::copy(src, dst)) {
                qInfo() << "SettingsPaths: moved" << name << "to" << to;
            }
            else {
                qWarning() << "SettingsPaths: unable to copy" << src << "to" << dst;
            }
        }
    }
}

}
