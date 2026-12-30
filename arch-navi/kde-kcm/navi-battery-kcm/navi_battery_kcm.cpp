#include "navi_battery_kcm.h"

#include <KPluginFactory>
#include <QCheckBox>
#include <QFile>
#include <QGroupBox>
#include <QHBoxLayout>
#include <QJsonDocument>
#include <QJsonObject>
#include <QLabel>
#include <QMessageBox>
#include <QProcess>
#include <QPushButton>
#include <QSpinBox>
#include <QVBoxLayout>
#include <unistd.h>

namespace {
constexpr const char *kConfigPath = "/etc/navi/battery-charge-limit.conf";
constexpr const char *kHelperPath = "/usr/local/lib/navi-battery/ec_charge.py";
constexpr const char *kPythonPath = "/usr/bin/python3";
constexpr const char *kPkexecPath = "/usr/bin/pkexec";
constexpr int kDefaultLower = 78;
constexpr int kDefaultUpper = 82;
}

K_PLUGIN_CLASS_WITH_JSON(NaviBatteryKcm, "metadata.json")

NaviBatteryKcm::NaviBatteryKcm(QObject *parent, const KPluginMetaData &data)
    : KCModule(parent, data)
{
    setButtons(Apply | Default);
    setSupportsInstantApply(false);

    auto *layout = new QVBoxLayout(widget());

    auto *statusGroup = new QGroupBox(QStringLiteral("Current status"), widget());
    auto *statusLayout = new QVBoxLayout(statusGroup);
    batteryLabel = new QLabel(QStringLiteral("Battery: checking..."), statusGroup);
    ecLabel = new QLabel(QStringLiteral("EC sustainer: checking..."), statusGroup);
    ecLabel->setWordWrap(true);
    statusLayout->addWidget(batteryLabel);
    statusLayout->addWidget(ecLabel);
    auto *refreshRow = new QHBoxLayout();
    refreshButton = new QPushButton(QStringLiteral("Refresh"), statusGroup);
    refreshRow->addStretch();
    refreshRow->addWidget(refreshButton);
    statusLayout->addLayout(refreshRow);
    layout->addWidget(statusGroup);

    auto *limitGroup = new QGroupBox(QStringLiteral("Charge limit"), widget());
    auto *limitLayout = new QVBoxLayout(limitGroup);
    enabledBox = new QCheckBox(
        QStringLiteral("Enable charge limit (hold around the configured range)"),
        limitGroup);
    limitLayout->addWidget(enabledBox);

    auto *form = new QVBoxLayout();
    auto *lowerRow = new QHBoxLayout();
    lowerRow->addWidget(new QLabel(QStringLiteral("Start charging below (%)"), limitGroup));
    lowerSpin = new QSpinBox(limitGroup);
    lowerSpin->setRange(0, 100);
    lowerSpin->setSuffix(QStringLiteral(" %"));
    lowerSpin->setValue(kDefaultLower);
    lowerRow->addWidget(lowerSpin);
    form->addLayout(lowerRow);

    auto *upperRow = new QHBoxLayout();
    upperRow->addWidget(new QLabel(QStringLiteral("Stop charging above (%)"), limitGroup));
    upperSpin = new QSpinBox(limitGroup);
    upperSpin->setRange(0, 100);
    upperSpin->setSuffix(QStringLiteral(" %"));
    upperSpin->setValue(kDefaultUpper);
    upperRow->addWidget(upperSpin);
    form->addLayout(upperRow);
    limitLayout->addLayout(form);

    hintLabel = new QLabel(
        QStringLiteral("Default 78% / 82% keeps the battery near 80% with hysteresis. "
                       "Lower must be less than or equal to upper. "
                       "The limit is enforced by the ChromeOS EC and applied immediately; "
                       "the boot service re-applies it on every Linux boot."),
        limitGroup);
    hintLabel->setWordWrap(true);
    limitLayout->addWidget(hintLabel);

    messageLabel = new QLabel(limitGroup);
    messageLabel->setWordWrap(true);
    limitLayout->addWidget(messageLabel);
    layout->addWidget(limitGroup);
    layout->addStretch();

    connect(refreshButton, &QPushButton::clicked, this, [this] { refreshStatus(); });
    connect(enabledBox, &QCheckBox::toggled, this, [this] {
        updateSpinEnabled();
        controlsChanged();
    });
    connect(lowerSpin, qOverload<int>(&QSpinBox::valueChanged), this, [this] {
        controlsChanged();
    });
    connect(upperSpin, qOverload<int>(&QSpinBox::valueChanged), this, [this] {
        controlsChanged();
    });

    load();
}

void NaviBatteryKcm::updateSpinEnabled()
{
    const bool enabled = enabledBox->isChecked();
    lowerSpin->setEnabled(enabled);
    upperSpin->setEnabled(enabled);
}

bool NaviBatteryKcm::isDefaultState() const
{
    return enabledBox->isChecked()
        && lowerSpin->value() == kDefaultLower
        && upperSpin->value() == kDefaultUpper;
}

void NaviBatteryKcm::controlsChanged()
{
    if (loading)
        return;
    setNeedsSave(true);
    setRepresentsDefaults(isDefaultState());
    messageLabel->clear();
}

bool NaviBatteryKcm::runHelper(const QStringList &args, QByteArray *out,
                               QString *error, int timeoutMs, bool privileged)
{
    QString program;
    QStringList fullArgs;
    if (privileged && ::geteuid() != 0) {
        // Polkit authentication (KDE agent dialog); no passwordless sudo needed.
        program = QString::fromLatin1(kPkexecPath);
        fullArgs << QString::fromLatin1(kPythonPath)
                 << QString::fromLatin1(kHelperPath);
    } else {
        program = QString::fromLatin1(kPythonPath);
        fullArgs << QString::fromLatin1(kHelperPath);
    }
    fullArgs << args;

    QProcess proc;
    proc.start(program, fullArgs);
    if (!proc.waitForStarted(5000)) {
        if (error)
            *error = QStringLiteral("Could not start %1: %2")
                         .arg(program, proc.errorString());
        return false;
    }
    if (!proc.waitForFinished(timeoutMs)) {
        proc.kill();
        if (error)
            *error = QStringLiteral("Helper timed out after %1 ms").arg(timeoutMs);
        return false;
    }
    if (out)
        *out = proc.readAllStandardOutput();
    const QString stderrText =
        QString::fromUtf8(proc.readAllStandardError()).trimmed();
    if (proc.exitStatus() != QProcess::NormalExit || proc.exitCode() != 0) {
        if (error) {
            *error = stderrText.isEmpty()
                ? QStringLiteral("Helper failed (exit code %1)").arg(proc.exitCode())
                : stderrText;
        }
        return false;
    }
    return true;
}

void NaviBatteryKcm::load()
{
    bool enabled = true;
    int lower = kDefaultLower;
    int upper = kDefaultUpper;

    QFile f(QString::fromLatin1(kConfigPath));
    if (f.open(QIODevice::ReadOnly | QIODevice::Text)) {
        const QStringList lines = QString::fromUtf8(f.readAll()).split('\n');
        for (const QString &rawLine : lines) {
            QString line = rawLine;
            const int hash = line.indexOf('#');
            if (hash >= 0)
                line.truncate(hash);
            line = line.trimmed();
            const int eq = line.indexOf('=');
            if (eq <= 0)
                continue;
            const QString key = line.left(eq).trimmed();
            const QString value = line.mid(eq + 1).trimmed();
            if (key == QLatin1String("ENABLED")) {
                const QString v = value.toLower();
                enabled = (v == QLatin1String("1") || v == QLatin1String("true")
                           || v == QLatin1String("yes"));
            } else if (key == QLatin1String("LOWER")) {
                bool ok = false;
                const int v = value.toInt(&ok);
                if (ok)
                    lower = v;
            } else if (key == QLatin1String("UPPER")) {
                bool ok = false;
                const int v = value.toInt(&ok);
                if (ok)
                    upper = v;
            }
        }
    }
    if (lower < 0 || lower > 100 || upper < 0 || upper > 100 || lower > upper) {
        lower = kDefaultLower;
        upper = kDefaultUpper;
    }

    loading = true;
    enabledBox->setChecked(enabled);
    lowerSpin->setValue(lower);
    upperSpin->setValue(upper);
    loading = false;
    updateSpinEnabled();
    setNeedsSave(false);
    setRepresentsDefaults(isDefaultState());
    messageLabel->clear();
    refreshStatus();
}

void NaviBatteryKcm::defaults()
{
    loading = true;
    enabledBox->setChecked(true);
    lowerSpin->setValue(kDefaultLower);
    upperSpin->setValue(kDefaultUpper);
    loading = false;
    updateSpinEnabled();
    setNeedsSave(true);
    setRepresentsDefaults(true);
    messageLabel->setText(QStringLiteral("Defaults selected. Press Apply to save."));
}

void NaviBatteryKcm::save()
{
    const bool enabled = enabledBox->isChecked();
    const int lower = lowerSpin->value();
    const int upper = upperSpin->value();
    if (lower > upper) {
        QMessageBox::warning(widget(), QStringLiteral("Battery Charge Limit"),
                             QStringLiteral("The lower threshold must be less than "
                                            "or equal to the upper threshold."));
        setNeedsSave(true);
        return;
    }

    const QStringList args = {
        QStringLiteral("configure"),
        QStringLiteral("--enabled"), enabled ? QStringLiteral("1") : QStringLiteral("0"),
        QStringLiteral("--lower"), QString::number(lower),
        QStringLiteral("--upper"), QString::number(upper),
    };
    QByteArray out;
    QString error;
    if (!runHelper(args, &out, &error, 120000, true)) {
        QMessageBox::critical(widget(), QStringLiteral("Battery Charge Limit"),
                              QStringLiteral("Could not apply the charge limit:\n\n%1\n\n"
                                             "Authentication is required to change the EC "
                                             "charge limit. If no authentication prompt appeared, "
                                             "run:\n"
                                             "pkexec %2 %3 configure --enabled %4 --lower %5 --upper %6")
                                  .arg(error, QString::fromLatin1(kPythonPath),
                                       QString::fromLatin1(kHelperPath),
                                       enabled ? QStringLiteral("1") : QStringLiteral("0"),
                                       QString::number(lower), QString::number(upper)));
        setNeedsSave(true);
        return;
    }

    messageLabel->setText(QString::fromUtf8(out).trimmed());
    refreshStatus();
    setNeedsSave(false);
    setRepresentsDefaults(isDefaultState());
}

void NaviBatteryKcm::refreshStatus()
{
    QByteArray out;
    QString error;
    if (!runHelper({QStringLiteral("status"), QStringLiteral("--json")},
                   &out, &error, 15000)) {
        batteryLabel->setText(QStringLiteral("Battery: unavailable"));
        ecLabel->setText(QStringLiteral("EC sustainer: %1").arg(error));
        return;
    }
    QJsonParseError parseError;
    const QJsonDocument doc = QJsonDocument::fromJson(out, &parseError);
    if (parseError.error != QJsonParseError::NoError || !doc.isObject()) {
        ecLabel->setText(QStringLiteral("EC sustainer: invalid helper response"));
        return;
    }
    const QJsonObject root = doc.object();
    const QJsonObject battery = root.value(QStringLiteral("battery")).toObject();
    const QJsonObject ec = root.value(QStringLiteral("ec")).toObject();

    if (!battery.value(QStringLiteral("name")).isString()) {
        batteryLabel->setText(QStringLiteral("Battery: not found"));
    } else {
        const QString capacity = battery.value(QStringLiteral("capacity")).toVariant().toString();
        const QString status = battery.value(QStringLiteral("status")).toString();
        const QString current = battery.value(QStringLiteral("current_now")).toString();
        const QString ac = battery.value(QStringLiteral("ac")).isString()
            ? battery.value(QStringLiteral("ac")).toString()
            : QStringLiteral("offline");
        batteryLabel->setText(
            QStringLiteral("Battery: %1% — %2 (%3 uA), AC: %4")
                .arg(capacity, status, current, ac));
    }

    ecLabel->setText(
        QStringLiteral("EC sustainer: %1% to %2% (mode %3)")
            .arg(ec.value(QStringLiteral("lower")).toInt())
            .arg(ec.value(QStringLiteral("upper")).toInt())
            .arg(ec.value(QStringLiteral("mode_name")).toString()));
}

#include "navi_battery_kcm.moc"
