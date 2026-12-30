#ifndef NAVI_BATTERY_KCM_H
#define NAVI_BATTERY_KCM_H

#include <KCModule>
#include <QWidget>

class QCheckBox;
class QLabel;
class QSpinBox;
class QPushButton;

class NaviBatteryKcm : public KCModule
{
    Q_OBJECT
public:
    explicit NaviBatteryKcm(QObject *parent, const KPluginMetaData &data);

    void load() override;
    void save() override;
    void defaults() override;

private:
    bool runHelper(const QStringList &args, QByteArray *out, QString *error,
                   int timeoutMs = 15000, bool privileged = false);
    void controlsChanged();
    void refreshStatus();
    bool isDefaultState() const;
    void updateSpinEnabled();

    QLabel *batteryLabel = nullptr;
    QLabel *ecLabel = nullptr;
    QLabel *hintLabel = nullptr;
    QLabel *messageLabel = nullptr;
    QCheckBox *enabledBox = nullptr;
    QSpinBox *lowerSpin = nullptr;
    QSpinBox *upperSpin = nullptr;
    QPushButton *refreshButton = nullptr;
    bool loading = false;
};

#endif
