// Navi live installer GUI (Qt6 Widgets).
// Runs unprivileged in the live session; starts the root backend through
// passwordless sudo (live-only sudoers rule) and passes the account settings
// as JSON on stdin so the password never appears in the process list.

#include <QApplication>
#include <cstdio>
#include <QCheckBox>
#include <QComboBox>
#include <QFormLayout>
#include <QGroupBox>
#include <QHBoxLayout>
#include <QJsonDocument>
#include <QJsonObject>
#include <QLabel>
#include <QLineEdit>
#include <QMessageBox>
#include <QPlainTextEdit>
#include <QProcess>
#include <QProcessEnvironment>
#include <QProgressBar>
#include <QPushButton>
#include <QRegularExpression>
#include <QTimeZone>
#include <QVBoxLayout>
#include <QWidget>

class InstallerWindow : public QWidget {
public:
    InstallerWindow() {
        setWindowTitle(tr("Install Navi Linux"));
        resize(720, 640);

        auto *layout = new QVBoxLayout(this);

        auto *title = new QLabel(tr("<b>Install Arch Linux ARM + KDE on Navi</b>"), this);
        layout->addWidget(title);

        subtitle_ = new QLabel(this);
        subtitle_->setWordWrap(true);
        layout->addWidget(subtitle_);

        auto *formBox = new QGroupBox(tr("User and system settings"), this);
        auto *form = new QFormLayout(formBox);

        usernameEdit_ = new QLineEdit(QStringLiteral("linux"), formBox);
        fullNameEdit_ = new QLineEdit(formBox);
        fullNameEdit_->setPlaceholderText(tr("Optional full name"));
        hostnameEdit_ = new QLineEdit(QStringLiteral("navi"), formBox);

        timezoneCombo_ = new QComboBox(formBox);
        timezoneCombo_->setEditable(true);
        timezoneCombo_->setInsertPolicy(QComboBox::NoInsert);
        populateTimezones();

        passwordEdit_ = new QLineEdit(formBox);
        passwordEdit_->setEchoMode(QLineEdit::Password);
        confirmEdit_ = new QLineEdit(formBox);
        confirmEdit_->setEchoMode(QLineEdit::Password);

        form->addRow(tr("Username"), usernameEdit_);
        form->addRow(tr("Full name (optional)"), fullNameEdit_);
        form->addRow(tr("Hostname"), hostnameEdit_);
        form->addRow(tr("Timezone"), timezoneCombo_);
        form->addRow(tr("Password"), passwordEdit_);
        form->addRow(tr("Confirm password"), confirmEdit_);
        layout->addWidget(formBox);

        confirmCheck_ = new QCheckBox(this);
        layout->addWidget(confirmCheck_);

        statusLabel_ = new QLabel(tr("Ready."), this);
        layout->addWidget(statusLabel_);

        progress_ = new QProgressBar(this);
        progress_->setRange(0, 100);
        progress_->setValue(0);
        layout->addWidget(progress_);

        logView_ = new QPlainTextEdit(this);
        logView_->setReadOnly(true);
        logView_->setMaximumHeight(150);
        layout->addWidget(logView_);

        auto *buttons = new QHBoxLayout();
        rebootButton_ = new QPushButton(tr("Reboot"), this);
        rebootButton_->setEnabled(false);
        closeButton_ = new QPushButton(tr("Close"), this);
        installButton_ = new QPushButton(tr("Install Navi Linux"), this);
        installButton_->setDefault(true);
        buttons->addWidget(closeButton_);
        buttons->addStretch();
        buttons->addWidget(rebootButton_);
        buttons->addWidget(installButton_);
        layout->addLayout(buttons);

        connect(usernameEdit_, &QLineEdit::textChanged, this, [this] { validate(); });
        connect(hostnameEdit_, &QLineEdit::textChanged, this, [this] { validate(); });
        connect(timezoneCombo_, &QComboBox::currentTextChanged, this, [this] { validate(); });
        connect(passwordEdit_, &QLineEdit::textChanged, this, [this] { validate(); });
        connect(confirmEdit_, &QLineEdit::textChanged, this, [this] { validate(); });
        connect(confirmCheck_, &QCheckBox::toggled, this, [this] { validate(); });
        connect(installButton_, &QPushButton::clicked, this, [this] { startInstall(); });
        connect(closeButton_, &QPushButton::clicked, this, [this] { close(); });
        connect(rebootButton_, &QPushButton::clicked, this, [this] { reboot(); });

        detectTarget();
        applyTargetWording();
        validate();
    }

private:
    QLineEdit *usernameEdit_ = nullptr;
    QLineEdit *fullNameEdit_ = nullptr;
    QLineEdit *hostnameEdit_ = nullptr;
    QComboBox *timezoneCombo_ = nullptr;
    QLineEdit *passwordEdit_ = nullptr;
    QLineEdit *confirmEdit_ = nullptr;
    QCheckBox *confirmCheck_ = nullptr;
    QLabel *subtitle_ = nullptr;
    QLabel *statusLabel_ = nullptr;
    QProgressBar *progress_ = nullptr;
    QPlainTextEdit *logView_ = nullptr;
    QPushButton *installButton_ = nullptr;
    QPushButton *rebootButton_ = nullptr;
    QPushButton *closeButton_ = nullptr;
    QProcess *proc_ = nullptr;
    QByteArray stdoutBuf_;
    bool installing_ = false;
    QString targetMode_ = QStringLiteral("unknown");
    QString targetPath_ = QStringLiteral("/dev/sda1");
    QString targetFs_;

    void detectTarget() {
        QProcess p;
        QProcessEnvironment env = QProcessEnvironment::systemEnvironment();
        env.insert(QStringLiteral("LC_ALL"), QStringLiteral("C"));
        env.insert(QStringLiteral("LANG"), QStringLiteral("C"));
        env.insert(QStringLiteral("PATH"),
                   QStringLiteral("/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin"));
        p.setProcessEnvironment(env);
        p.start(QStringLiteral("/usr/bin/python3"),
                {QStringLiteral("/usr/local/lib/navi-installer/install-backend.py"),
                 QStringLiteral("--detect")});
        if (!p.waitForStarted(3000) || !p.waitForFinished(5000))
            return;
        if (p.exitStatus() != QProcess::NormalExit || p.exitCode() != 0)
            return;
        const QString out = QString::fromUtf8(p.readAllStandardOutput());
        for (const QString &raw : out.split(QLatin1Char('\n'))) {
            const QString line = raw.trimmed();
            if (line.startsWith(QStringLiteral("MODE=")))
                targetMode_ = line.mid(5).trimmed();
            else if (line.startsWith(QStringLiteral("STATE_PATH=")))
                targetPath_ = line.mid(11).trimmed();
            else if (line.startsWith(QStringLiteral("STATE_FSTYPE=")))
                targetFs_ = line.mid(13).trimmed();
        }
    }

    void applyTargetWording() {
        if (targetMode_ == QStringLiteral("chromeos")) {
            subtitle_->setText(tr(
                "<b>Detected internal ChromeOS storage.</b> Installing replaces the "
                "ChromeOS STATE partition (%1) and kernel boot slots (KERN-A/KERN-B) "
                "with Navi Linux. ChromeOS ROOT-A/ROOT-B, recovery, OEM and EFI "
                "partitions are kept untouched. Developer mode is required.")
                .arg(targetPath_.toHtmlEscaped()));
            confirmCheck_->setText(tr(
                "Erase internal ChromeOS STATE (%1) and boot slots, then install Navi Linux")
                .arg(targetPath_));
        } else if (targetMode_ == QStringLiteral("navi-linux")) {
            subtitle_->setText(tr(
                "<b>Detected existing internal Navi Linux.</b> Installing replaces the "
                "internal Arch rootfs (%1) and kernel boot slots (KERN-A/KERN-B). "
                "ChromeOS recovery/root/OEM/EFI partitions are kept untouched.")
                .arg(targetPath_.toHtmlEscaped()));
            confirmCheck_->setText(tr(
                "Erase the internal Arch rootfs (%1) and kernel slots, then install Navi Linux")
                .arg(targetPath_));
        } else {
            subtitle_->setText(tr(
                "Installs a fresh Arch + KDE system on internal UFS: replaces the "
                "internal rootfs/STATE (%1) and boot slots (KERN-A/KERN-B). "
                "ChromeOS recovery/root/OEM/EFI partitions are kept untouched.")
                .arg(targetPath_.toHtmlEscaped()));
            confirmCheck_->setText(tr(
                "Erase internal UFS rootfs/STATE (%1) and boot slots, then install Navi Linux")
                .arg(targetPath_));
        }
    }

    void populateTimezones() {
        QStringList zones;
        const auto ids = QTimeZone::availableTimeZoneIds();
        zones.reserve(ids.size());
        for (const QByteArray &id : ids)
            zones.append(QString::fromUtf8(id));
        if (zones.isEmpty())
            zones.append(QStringLiteral("UTC"));
        zones.sort(Qt::CaseInsensitive);
        timezoneCombo_->addItems(zones);

        QString current = QString::fromUtf8(QTimeZone::systemTimeZoneId());
        if (current.isEmpty())
            current = QStringLiteral("UTC");
        int idx = timezoneCombo_->findText(current);
        if (idx < 0) {
            timezoneCombo_->addItem(current);
            idx = timezoneCombo_->findText(current);
        }
        timezoneCombo_->setCurrentIndex(idx);
    }

    bool settingsValid() const {
        static const QRegularExpression userRe(QStringLiteral("^[a-z_][a-z0-9_-]{0,31}$"));
        static const QRegularExpression hostRe(
            QStringLiteral("^[A-Za-z0-9]([A-Za-z0-9-]{0,61}[A-Za-z0-9])?$"));
        const QString user = usernameEdit_->text().trimmed();
        if (!userRe.match(user).hasMatch() || user == QStringLiteral("root"))
            return false;
        const QString host = hostnameEdit_->text().trimmed();
        if (!hostRe.match(host).hasMatch())
            return false;
        if (timezoneCombo_->currentText().trimmed().isEmpty())
            return false;
        const QString pw = passwordEdit_->text();
        if (pw.size() < 4 || pw.size() > 128 || pw.contains('\n'))
            return false;
        if (pw != confirmEdit_->text())
            return false;
        return confirmCheck_->isChecked();
    }

    void validate() {
        if (installing_)
            return;
        const bool ok = settingsValid();
        installButton_->setEnabled(ok);
        if (!confirmCheck_->isChecked())
            statusLabel_->setText(tr("Confirm the internal install target to continue."));
        else if (!settingsValid())
            statusLabel_->setText(tr("Enter a valid username, hostname, timezone and matching password (4+ chars)."));
        else
            statusLabel_->setText(tr("Ready to install."));
    }

    void appendLog(const QString &text) {
        if (!text.isEmpty())
            logView_->appendPlainText(text.trimmed());
    }

    void setFormEnabled(bool enabled) {
        usernameEdit_->setEnabled(enabled);
        fullNameEdit_->setEnabled(enabled);
        hostnameEdit_->setEnabled(enabled);
        timezoneCombo_->setEnabled(enabled);
        passwordEdit_->setEnabled(enabled);
        confirmEdit_->setEnabled(enabled);
        confirmCheck_->setEnabled(enabled);
        installButton_->setEnabled(enabled && settingsValid());
    }

    void startInstall() {
        if (installing_ || !settingsValid())
            return;
        QString confirmText;
        if (targetMode_ == QStringLiteral("chromeos")) {
            confirmText = tr(
                "This will replace ChromeOS on internal storage:\n\n"
                "- overwrite the ChromeOS STATE partition (%1) with a fresh Navi Linux rootfs\n"
                "- overwrite internal kernel boot slots KERN-A/KERN-B with the Arch UFS kernel\n\n"
                "ChromeOS will no longer boot normally. ChromeOS ROOT-A/ROOT-B, MINIOS, "
                "OEM, POWERWASH-DATA and EFI partitions and the live USB are not modified; "
                "an official ChromeOS recovery USB can restore ChromeOS later (erasing Navi Linux).\n\n"
                "All ChromeOS user data/files will be lost. Continue with installation?")
                .arg(targetPath_);
        } else if (targetMode_ == QStringLiteral("navi-linux")) {
            confirmText = tr(
                "This will overwrite the internal Arch rootfs (%1) and the internal "
                "kernel boot slots (KERN-A/KERN-B) with a new Navi Linux installation.\n\n"
                "All files/settings in the current internal Linux system will be lost. "
                "ChromeOS recovery/root/OEM/EFI partitions and the live USB are not modified.\n\n"
                "Continue with installation?").arg(targetPath_);
        } else {
            confirmText = tr(
                "This will overwrite the internal UFS rootfs/STATE (%1) and the internal "
                "kernel boot slots (KERN-A/KERN-B) with a new Navi Linux installation.\n\n"
                "All files/settings on the current internal system will be lost. "
                "ChromeOS recovery/root/OEM/EFI partitions and the live USB are not modified.\n\n"
                "Continue with installation?").arg(targetPath_);
        }
        const auto reply = QMessageBox::warning(
            this, tr("Confirm installation"), confirmText,
            QMessageBox::Yes | QMessageBox::No, QMessageBox::No);
        if (reply != QMessageBox::Yes)
            return;
        installing_ = true;
        stdoutBuf_.clear();
        logView_->clear();
        progress_->setValue(0);
        setFormEnabled(false);
        closeButton_->setEnabled(false);
        rebootButton_->setEnabled(false);
        statusLabel_->setText(tr("Installing..."));

        QJsonObject cfg;
        cfg.insert(QStringLiteral("username"), usernameEdit_->text().trimmed());
        cfg.insert(QStringLiteral("full_name"), fullNameEdit_->text().trimmed());
        cfg.insert(QStringLiteral("hostname"), hostnameEdit_->text().trimmed());
        cfg.insert(QStringLiteral("timezone"), timezoneCombo_->currentText().trimmed());
        cfg.insert(QStringLiteral("password"), passwordEdit_->text());

        proc_ = new QProcess(this);
        proc_->setProgram(QStringLiteral("/usr/bin/sudo"));
        proc_->setArguments({QStringLiteral("-n"), QStringLiteral("/usr/bin/python3"),
                             QStringLiteral("/usr/local/lib/navi-installer/install-backend.py")});
        QProcessEnvironment env = QProcessEnvironment::systemEnvironment();
        env.insert(QStringLiteral("LC_ALL"), QStringLiteral("C"));
        env.insert(QStringLiteral("LANG"), QStringLiteral("C"));
        env.insert(QStringLiteral("PATH"),
                   QStringLiteral("/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin"));
        proc_->setProcessEnvironment(env);

        connect(proc_, &QProcess::readyReadStandardOutput, this, [this] {
            stdoutBuf_.append(proc_->readAllStandardOutput());
            int nl;
            while ((nl = stdoutBuf_.indexOf('\n')) >= 0) {
                const QByteArray line = stdoutBuf_.left(nl).trimmed();
                stdoutBuf_.remove(0, nl + 1);
                handleLine(QString::fromUtf8(line));
            }
        });
        connect(proc_, &QProcess::readyReadStandardError, this, [this] {
            const QString err = QString::fromUtf8(proc_->readAllStandardError()).trimmed();
            if (!err.isEmpty())
                appendLog(err);
        });
        connect(proc_, QOverload<int, QProcess::ExitStatus>::of(&QProcess::finished),
                this, [this](int code, QProcess::ExitStatus status) {
                    if (!stdoutBuf_.trimmed().isEmpty()) {
                        handleLine(QString::fromUtf8(stdoutBuf_.trimmed()));
                        stdoutBuf_.clear();
                    }
                    installing_ = false;
                    if (status == QProcess::NormalExit && code == 0) {
                        progress_->setValue(100);
                        statusLabel_->setText(tr("Installation complete."));
                        appendLog(tr("Installation complete. You can reboot into internal UFS."));
                        rebootButton_->setEnabled(true);
                        closeButton_->setEnabled(true);
                        QMessageBox::information(this, tr("Installation complete"),
                            tr("Navi Linux was installed to internal UFS.\n"
                               "Remove the live USB and reboot to use it."));
                    } else {
                        setFormEnabled(true);
                        closeButton_->setEnabled(true);
                        statusLabel_->setText(tr("Installation failed."));
                        appendLog(tr("Backend exited with status %1 (code %2).").arg(status).arg(code));
                        QMessageBox::critical(this, tr("Installation failed"),
                            tr("The installer backend failed. Check the log above."));
                    }
                    if (proc_) {
                        proc_->deleteLater();
                        proc_ = nullptr;
                    }
                });
        proc_->start();
        if (!proc_->waitForStarted(3000)) {
            installing_ = false;
            setFormEnabled(true);
            closeButton_->setEnabled(true);
            statusLabel_->setText(tr("Could not start backend."));
            appendLog(tr("Failed to start /usr/bin/sudo backend."));
            proc_->deleteLater();
            proc_ = nullptr;
            return;
        }
        proc_->write(QJsonDocument(cfg).toJson(QJsonDocument::Compact));
        proc_->closeWriteChannel();
    }

    void handleLine(const QString &line) {
        if (line.startsWith(QStringLiteral("PROGRESS "))) {
            const QStringList parts = line.split(QLatin1Char(' '), Qt::KeepEmptyParts);
            if (parts.size() >= 3) {
                bool ok = false;
                const int pct = parts.at(1).toInt(&ok);
                if (ok)
                    progress_->setValue(qBound(0, pct, 100));
                const QString msg = parts.mid(2).join(QLatin1Char(' '));
                statusLabel_->setText(msg);
                appendLog(msg);
            }
            return;
        }
        if (line.startsWith(QStringLiteral("DONE"))) {
            appendLog(line);
            return;
        }
        if (line.startsWith(QStringLiteral("ERROR "))) {
            appendLog(line);
            return;
        }
        if (!line.isEmpty())
            appendLog(line);
    }

    void reboot() {
        QProcess::startDetached(QStringLiteral("/usr/bin/sudo"),
            {QStringLiteral("-n"), QStringLiteral("/usr/bin/systemctl"),
             QStringLiteral("reboot")});
        close();
    }
};

int main(int argc, char **argv) {
    for (int i = 1; i < argc; ++i) {
        if (QString::fromLocal8Bit(argv[i]) == QStringLiteral("--version")) {
            printf("navi-installer 1.0\n");
            return 0;
        }
    }
    QApplication app(argc, argv);
    QApplication::setApplicationName(QStringLiteral("navi-installer"));
    QApplication::setApplicationDisplayName(QStringLiteral("Install Navi Linux"));
    InstallerWindow w;
    w.show();
    return app.exec();
}
