#ifndef GAMESERVICES_H
#define GAMESERVICES_H

#include <QObject>
#include <QString>

// Leaderboards and achievements of the platform game service: Play Games
// Services v2 on Android, Game Center on iOS (not yet), nothing elsewhere.
//
// QML refers to leaderboards and achievements by their keys from the design
// sheet (fed_game_1, best_streak, ...). Each platform maps a key to its own id;
// on Android the ids are the gs_<key> strings in android/res/values/game_services.xml.
//
// Progress of incremental achievements is passed as current/total, so that
// Android can report steps and Game Center a percentage.
class GameServices : public QObject
{
    Q_OBJECT
    // the platform has a game service and it is set up for this build
    Q_PROPERTY(bool available READ available NOTIFY availableChanged)
    Q_PROPERTY(bool signedIn READ signedIn NOTIFY signedInChanged)
    Q_PROPERTY(QString playerName READ playerName NOTIFY signedInChanged)
    // stable id of the signed-in player; progress on the device is kept per player
    Q_PROPERTY(QString playerId READ playerId NOTIFY signedInChanged)
public:
    explicit GameServices(QObject *parent = nullptr);
    ~GameServices() override;

    bool available() const { return m_available; }
    bool signedIn() const { return m_signedIn; }
    QString playerName() const { return m_playerName; }
    QString playerId() const { return m_playerId; }

public slots:
    void signIn();
    void submitScore(const QString &leaderboard, qint64 score);
    void unlock(const QString &achievement);
    // steps of an incremental achievement; total is the goal from the sheet
    void setProgress(const QString &achievement, int current, int total);
    // an empty key shows all leaderboards
    void showLeaderboard(const QString &leaderboard = QString());
    void showAchievements();

signals:
    void availableChanged();
    void signedInChanged();

private:
    friend struct GameServicesCallbacks;
    void setAvailable(bool value);
    void setSignedIn(bool value, const QString &playerName, const QString &playerId);
    void refresh();

    bool m_available = false;
    bool m_signedIn = false;
    QString m_playerName;
    QString m_playerId;
};

#endif // GAMESERVICES_H
