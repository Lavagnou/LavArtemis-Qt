#include "appmodel.h"

#include <QCoreApplication>
#include <QDir>
#include <QPointer>
#include <QThreadPool>
#include <QFile>
#include <QRegularExpression>
#include <QTextStream>

AppModel::AppModel(QObject *parent)
    : QAbstractListModel(parent)
{
    connect(&m_BoxArtManager, &BoxArtManager::boxArtLoadComplete,
            this, &AppModel::handleBoxArtLoaded);
    connect(&m_BoxArtManager, &BoxArtManager::backgroundLoadComplete,
            this, &AppModel::handleBackgroundLoaded);
}

bool AppModel::initialize(ComputerManager* computerManager, QString hostUuid, bool showHiddenGames)
{
    m_ComputerManager = computerManager;
    m_ShowHiddenGames = showHiddenGames;
    m_CurrentGameId = 0;

    NvComputer* computer = nullptr;
    for (NvComputer* candidate : m_ComputerManager->getComputers()) {
        if (candidate->uuid == hostUuid) {
            computer = candidate;
            break;
        }
    }
    if (computer == nullptr) {
        return false;
    }

    connect(m_ComputerManager, &ComputerManager::computerStateChanged,
            this, &AppModel::handleComputerStateChanged);
    connect(m_ComputerManager, &ComputerManager::computerRemoved,
            this, &AppModel::handleComputerRemoved);

    m_Computer = computer;
    m_HostUuid = hostUuid;
    QVector<NvApp> apps;
    {
        QReadLocker lock(&m_Computer->lock);
        m_CurrentGameId = m_Computer->currentGameId;
        m_PlayniteGameName = m_Computer->playniteGameName;
        apps = m_Computer->appList;
    }

    updateAppList(apps);
    return true;
}

QString AppModel::hostUuid()
{
    return m_Computer != nullptr ? m_HostUuid : QString();
}

bool AppModel::findApp(int appId, NvApp& app)
{
    for (const NvApp& candidate : std::as_const(m_AllApps)) {
        if (candidate.id == appId) {
            app = candidate;
            return true;
        }
    }
    return false;
}

int AppModel::rowOfAppId(int appId)
{
    for (int i = 0; i < m_VisibleApps.count(); i++) {
        if (m_VisibleApps[i].id == appId) {
            return i;
        }
    }
    return -1;
}

// The host was forgotten (Mes PC): it leaves the list now and is deleted a little later. Drop it
// before anything reads it again; the home sees computerLost and shows another host.
void AppModel::handleComputerRemoved(NvComputer* computer)
{
    if (computer != m_Computer || m_Computer == nullptr) {
        return;
    }
    m_Computer = nullptr;
    emit computerLost();
}

bool AppModel::startsInsidePlaynite(int appId)
{
    NvApp app;
    if (m_Computer == nullptr || !findApp(appId, app)) {
        return false;
    }

    return m_Computer->startsInsidePlaynite(app);
}

QString AppModel::getRunningPlayniteGameName()
{
    if (m_Computer == nullptr) {
        return QString();
    }
    QReadLocker lock(&m_Computer->lock);
    return m_Computer->playniteGameName;
}

int AppModel::getRunningAppIndex()
{
    if (m_CurrentGameId == 0) {
        return -1;
    }
    for (int i = 0; i < m_VisibleApps.count(); i++) {
        if (m_VisibleApps[i].id == m_CurrentGameId) {
            return i;
        }
    }
    return -1;
}

QString AppModel::getRunningAppKind()
{
    int index = getRunningAppIndex();
    return index >= 0 ? kindOf(m_VisibleApps[index]) : QString();
}

QString AppModel::kindOf(const NvApp& app)
{
    if (app.isPlayniteGame) {
        return QStringLiteral("game");
    }
    QString name = app.name.toLower();
    if (app.isPlayniteHost || name.contains(QStringLiteral("playnite"))) {
        return QStringLiteral("playnite");
    }
    if (name == QStringLiteral("desktop") || name == QStringLiteral("bureau") ||
            name.startsWith(QStringLiteral("desktop")) || name.startsWith(QStringLiteral("bureau"))) {
        return QStringLiteral("desktop");
    }
    return QStringLiteral("app");
}

int AppModel::getRunningAppId()
{
    return m_CurrentGameId;
}

QString AppModel::getRunningAppName()
{
    if (m_CurrentGameId != 0) {
        for (int i = 0; i < m_AllApps.count(); i++) {
            if (m_AllApps[i].id == m_CurrentGameId) {
                return m_AllApps[i].name;
            }
        }
    }

    return nullptr;
}

Session* AppModel::createSessionForApp(int appId)
{
    NvApp app;
    if (m_Computer == nullptr || !findApp(appId, app)) {
        return nullptr;
    }

    return new Session(m_Computer, app);
}

int AppModel::rowCount(const QModelIndex &parent) const
{
    // For list models only the root node (an invalid parent) should return the list's size. For all
    // other (valid) parents, rowCount() should return 0 so that it does not become a tree model.
    if (parent.isValid())
        return 0;

    return m_VisibleApps.count();
}

QVariant AppModel::data(const QModelIndex &index, int role) const
{
    if (!index.isValid())
        return QVariant();

    Q_ASSERT(index.row() < m_VisibleApps.count());
    NvApp app = m_VisibleApps.at(index.row());

    switch (role)
    {
    case NameRole:
        return app.name;
    case RunningRole:
        return m_CurrentGameId == app.id;
    case BoxArtRole:
        if (m_Computer == nullptr) {
            return QVariant();
        }
        // FIXME: const-correctness
        return const_cast<BoxArtManager&>(m_BoxArtManager).loadBoxArt(m_Computer, app);
    case HiddenRole:
        return app.hidden;
    case AppIdRole:
        return app.id;
    case AppCollectorGameRole:
        return app.isAppCollectorGame;
    case PlayniteGameRole:
        return app.isPlayniteGame;
    case PlayniteHostRole:
        return app.isPlayniteHost;
    case KindRole:
        return kindOf(app);
    case InstalledRole:
        return app.playniteInstalled;
    case LastActivityRole:
        return app.playniteLastActivity * 1000;
    case PlaytimeRole:
        return app.playnitePlaytime;
    case BackgroundRole:
        if (m_Computer == nullptr) {
            return QString();
        }
        return const_cast<BoxArtManager&>(m_BoxArtManager).loadBackground(m_Computer, app).toString();
    default:
        return QVariant();
    }
}

QHash<int, QByteArray> AppModel::roleNames() const
{
    QHash<int, QByteArray> names;

    names[NameRole] = "name";
    names[RunningRole] = "running";
    names[BoxArtRole] = "boxart";
    names[HiddenRole] = "hidden";
    names[AppIdRole] = "appid";
    names[AppCollectorGameRole] = "appCollectorGame";
    names[PlayniteGameRole] = "playniteGame";
    names[PlayniteHostRole] = "playniteHost";
    names[KindRole] = "kind";
    names[InstalledRole] = "installed";
    names[LastActivityRole] = "lastActivity";
    names[PlaytimeRole] = "playtime";
    names[BackgroundRole] = "background";

    return names;
}

void AppModel::quitRunningApp()
{
    if (m_Computer != nullptr) {
        m_ComputerManager->quitRunningApp(m_Computer);
    }
}

void AppModel::quitPlayniteGame()
{
    if (m_Computer == nullptr) {
        return;
    }
    // The same call as the in-game menu's « Quitter {jeu} » (QuickMenuManager::quitPlayniteGame), off the GUI thread
    const NvHttpTarget target = NvHttpTarget::of(m_Computer);
    QPointer<AppModel> self(this);
    QThreadPool::globalInstance()->start([target, self]() {
        bool ok = true;
        try {
            NvHTTP http(target);
            QString reply = http.openConnectionToString(http.m_BaseUrlHttps, "playnite-quit-game", nullptr, 5000);
            NvHTTP::verifyResponseStatus(reply);
        } catch (...) {
            ok = false;
        }
        QMetaObject::invokeMethod(qApp, [self, ok]() {
            if (self) {
                emit self->playniteGameQuitFinished(ok);
            }
        }, Qt::QueuedConnection);
    });
}

bool AppModel::isAppCurrentlyVisible(const NvApp& app)
{
    for (const NvApp& visibleApp : std::as_const(m_VisibleApps)) {
        if (app.id == visibleApp.id) {
            return true;
        }
    }

    return false;
}

QVector<NvApp> AppModel::getVisibleApps(const QVector<NvApp>& appList)
{
    QVector<NvApp> visibleApps;

    for (const NvApp& app : appList) {
        // Don't immediately hide games that were previously visible. This
        // allows users to easily uncheck the "Hide App" checkbox if they
        // check it by mistake.
        if (m_ShowHiddenGames || !app.hidden || isAppCurrentlyVisible(app)) {
            visibleApps.append(app);
        }
    }

    return visibleApps;
}

void AppModel::updateAppList(QVector<NvApp> newList)
{
    m_AllApps = newList;

    QVector<NvApp> newVisibleList = getVisibleApps(newList);

    // Process removals and updates first
    for (int i = 0; i < m_VisibleApps.count(); i++) {
        const NvApp& existingApp = m_VisibleApps.at(i);

        bool found = false;
        for (const NvApp& newApp : std::as_const(newVisibleList)) {
            if (existingApp.id == newApp.id) {
                // If the data changed, update it in our list
                if (existingApp != newApp) {
                    m_VisibleApps.replace(i, newApp);
                    emit dataChanged(createIndex(i, 0), createIndex(i, 0));
                }

                found = true;
                break;
            }
        }

        if (!found) {
            beginRemoveRows(QModelIndex(), i, i);
            m_VisibleApps.removeAt(i);
            endRemoveRows();
            i--;
        }
    }

    // Then moves and additions, in the order of the new list: the computer's own order
    // (NvComputer::sortApps), by name except the Playnite library, most recently played first
    // (PlayniteLastActivity, else the host's order), which moves when a game is played.
    // Inserting by name here sorted the library alphabetically.
    for (int i = 0; i < newVisibleList.count(); i++) {
        const NvApp& newApp = newVisibleList.at(i);
        if (i < m_VisibleApps.count() && m_VisibleApps.at(i).id == newApp.id) {
            continue;
        }

        int existingIndex = -1;
        for (int j = i + 1; j < m_VisibleApps.count(); j++) {
            if (m_VisibleApps.at(j).id == newApp.id) {
                existingIndex = j;
                break;
            }
        }

        if (existingIndex >= 0) {
            beginMoveRows(QModelIndex(), existingIndex, existingIndex, QModelIndex(), i);
            m_VisibleApps.move(existingIndex, i);
            endMoveRows();
        }
        else {
            beginInsertRows(QModelIndex(), i, i);
            m_VisibleApps.insert(i, newApp);
            endInsertRows();
        }
    }

    Q_ASSERT(newVisibleList == m_VisibleApps);
}

void AppModel::setAppHidden(int appId, bool hidden)
{
    if (m_Computer == nullptr) {
        return;
    }

    {
        QWriteLocker lock(&m_Computer->lock);

        for (NvApp& app : m_Computer->appList) {
            if (app.id == appId) {
                app.hidden = hidden;
                break;
            }
        }
    }

    m_ComputerManager->clientSideAttributeUpdated(m_Computer);
}

int AppModel::hiddenAppCount()
{
    if (m_Computer == nullptr) {
        return 0;
    }
    QReadLocker lock(&m_Computer->lock);
    int count = 0;
    for (const NvApp& app : m_Computer->appList) {
        if (app.hidden) {
            count++;
        }
    }
    return count;
}

bool AppModel::isAppHidden(int appId)
{
    NvApp app;
    return findApp(appId, app) && app.hidden;
}

QString AppModel::suggestedArtFileName(int appId)
{
    NvApp app;
    if (!findApp(appId, app)) {
        return QStringLiteral("shortcut.art");
    }

    QString name = app.name;

    // Strip what Windows forbids outright, plus control characters. This is
    // only a suggestion -- the save dialog still lets the user rename it.
    static const QRegularExpression illegal(QStringLiteral("[<>:\"/\\\\|?*\\x00-\\x1F]"));
    name.replace(illegal, QStringLiteral("_"));
    name = name.trimmed();

    if (name.isEmpty()) {
        name = QStringLiteral("shortcut");
    }

    return name + QStringLiteral(".art");
}

QString AppModel::exportArtFile(int appId, const QUrl& destination)
{
    NvApp app;
    if (m_Computer == nullptr || !findApp(appId, app)) {
        return tr("That app is no longer in the list.");
    }
    QString path = destination.isLocalFile() ? destination.toLocalFile() : destination.toString();

    QFile file(path);
    if (!file.open(QIODevice::WriteOnly | QIODevice::Text | QIODevice::Truncate)) {
        return tr("Unable to write %1: %2").arg(QDir::toNativeSeparators(path), file.errorString());
    }

    // "[key] value" lines, matching ShortcutHelper.java:243, so a file written
    // here opens on Android and one written there opens here. Both the UUID
    // and the name are recorded for host and app: the UUID survives a rename,
    // while the name keeps the file readable and is what older hosts that
    // report no app UUID fall back to.
    QTextStream out(&file);
    out << "# LavArtemis shortcut\n";
    out << "[host_uuid] " << m_Computer->uuid << "\n";
    out << "[host_name] " << m_Computer->name << "\n";
    if (!app.uuid.isEmpty()) {
        out << "[app_uuid] " << app.uuid << "\n";
    }
    out << "[app_name] " << app.name << "\n";
    out << "[app_id] " << app.id << "\n";
    out.flush();

    // Catches a full disk, which open() cannot see coming.
    if (file.error() != QFileDevice::NoError) {
        QString message = file.errorString();
        file.close();
        return tr("Unable to write %1: %2").arg(QDir::toNativeSeparators(path), message);
    }

    file.close();
    return QString();
}

void AppModel::handleComputerStateChanged(NvComputer* computer)
{
    // Ignore updates for computers that aren't ours
    if (computer != m_Computer || m_Computer == nullptr) {
        return;
    }

    // If the computer has gone offline or we've been unpaired,
    // signal the UI so we can go back to the PC view.
    // Read under its lock: a poller thread writes it
    bool lost;
    QVector<NvApp> appList;
    int currentGameId;
    QString playniteGame;
    {
        QReadLocker lock(&m_Computer->lock);
        lost = m_Computer->state == NvComputer::CS_OFFLINE ||
                m_Computer->pairState == NvComputer::PS_NOT_PAIRED;
        appList = m_Computer->appList;
        currentGameId = m_Computer->currentGameId;
        playniteGame = m_Computer->playniteGameName;
    }
    if (lost) {
        emit computerLost();
        return;
    }

    // First, process additions/removals from the app list. This
    // is required because the new game may now be running, so
    // we can't check that first.
    if (appList != m_AllApps) {
        updateAppList(appList);
    }

    // Finally, process changes to the active app
    if (currentGameId != m_CurrentGameId) {
        // Update our internal state first: the home reads getRunningAppId() and friends when
        // dataChanged arrives, and updating after the signals left the session on screen
        // (« EN COURS ») after it ended, until the next poll
        int oldGameId = m_CurrentGameId;
        m_CurrentGameId = currentGameId;

        // Invalidate the running state of newly running game
        for (int i = 0; i < m_VisibleApps.count(); i++) {
            if (m_VisibleApps[i].id == m_CurrentGameId) {
                emit dataChanged(createIndex(i, 0),
                                 createIndex(i, 0),
                                 QVector<int>() << RunningRole);
                break;
            }
        }

        // Next, invalidate the running state of the old game (if it exists)
        if (oldGameId != 0) {
            for (int i = 0; i < m_VisibleApps.count(); i++) {
                if (m_VisibleApps[i].id == oldGameId) {
                    emit dataChanged(createIndex(i, 0),
                                     createIndex(i, 0),
                                     QVector<int>() << RunningRole);
                    break;
                }
            }
        }

        m_PlayniteGameName = playniteGame;
        emit runningAppChanged();
    }
    else if (playniteGame != m_PlayniteGameName) {
        // A game started or closed inside Playnite Fullscreen: the running app (Playnite) is the same, the home's
        // Scène, cards and options (« Quitter » closes the game only) follow the game (2026-11-28: they kept the
        // old state until the running app changed)
        m_PlayniteGameName = playniteGame;
        emit runningAppChanged();
    }
}

void AppModel::handleBoxArtLoaded(QString computerUuid, NvApp app, QUrl /* image */)
{
    notifyImageLoaded(computerUuid, app, BoxArtRole);
}

void AppModel::handleBackgroundLoaded(QString computerUuid, NvApp app, QUrl /* image */)
{
    notifyImageLoaded(computerUuid, app, BackgroundRole);
}

void AppModel::notifyImageLoaded(const QString& computerUuid, const NvApp& app, int role)
{
    if (m_Computer == nullptr || computerUuid != m_Computer->uuid) {
        return;
    }

    // By id: the app's other fields may have changed since the fetch began (a game played meanwhile)
    int index = rowOfAppId(app.id);

    // Make sure we're not delivering a callback to an app that's already been removed
    if (index >= 0) {
        // Let our view know the image has changed for this app
        emit dataChanged(createIndex(index, 0),
                         createIndex(index, 0),
                         QVector<int>() << role);
    }
    else {
        qWarning() << "App not found for image callback:" << app.name;
    }
}
