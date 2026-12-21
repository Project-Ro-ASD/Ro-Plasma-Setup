// SPDX-FileCopyrightText: 2023 by Devin Lin <devin@kde.org>
// SPDX-FileCopyrightText: Project Ro-ASD
// SPDX-License-Identifier: GPL-2.0-or-later

#include "prepareutil.h"

#include <KScreen/ConfigMonitor>
#include <KScreen/GetConfigOperation>
#include <KScreen/Output>
#include <KScreen/SetConfigOperation>

#include <KConfigGroup>
#include <KSharedConfig>

#include <QColor>
#include <QDBusConnection>
#include <QDBusMessage>
#include <QDBusPendingCallWatcher>
#include <QDBusPendingReply>
#include <QProcess>
#include <QStandardPaths>

using namespace Qt::StringLiterals;

namespace
{
// Ro: apply the Ro global themes when ro-theme is installed, Fedora's otherwise
QString lookAndFeel(bool dark)
{
    const QString ro = dark ? u"org.ro.dark"_s : u"org.ro.light"_s;
    if (!QStandardPaths::locate(QStandardPaths::GenericDataLocation, u"plasma/look-and-feel/"_s + ro + u"/metadata.json"_s).isEmpty()) {
        return ro;
    }
    // ro-theme is required, so this is only a safety net: Breeze ships with plasma-workspace
    return dark ? u"org.kde.breezedark.desktop"_s : u"org.kde.breeze.desktop"_s;
}
}

PrepareUtil::PrepareUtil(QObject *parent)
    : QObject{parent}
    , m_colorsSettings{new ColorsSettings(this)}
{
    // Ro: ColorsSettings varsayılanı saydam, yani şemanın kendi vurgu rengi
    const QColor accent = m_colorsSettings->accentColor();
    m_accentColor = accent.alpha() == 0 ? QString() : accent.name();
    m_secondaryColor = KConfigGroup(KSharedConfig::openConfig(u"kdeglobals"_s), u"Ro"_s).readEntry("SecondaryColor", u"accent"_s);

    connect(new KScreen::GetConfigOperation(), &KScreen::GetConfigOperation::finished, this, [this](auto *op) {
        m_config = qobject_cast<KScreen::GetConfigOperation *>(op)->config();

        if (!m_config) {
            return;
        }

        const KScreen::OutputPtr primaryOutput = m_config->primaryOutput();
        if (primaryOutput) {
            m_scaling = primaryOutput->scale() * 100;
        } else {
            m_scaling = 100;
        }

        Q_EMIT scalingChanged();
    });

    // set property initially
    // Ro: any dark scheme counts (ro-theme's system default is RoDark, not BreezeDark)
    m_usingDarkTheme = m_colorsSettings->colorScheme().contains(u"Dark"_s);
}

int PrepareUtil::scaling() const
{
    return m_scaling;
}

void PrepareUtil::setScaling(int scaling)
{
    if (!m_config) {
        return;
    }

    // Ro: ölçek yalnız ana ekrana uygulanır; diğer ekranlar kendi ölçeğini korur.
    const auto output = m_config->primaryOutput();
    if (!output) {
        return;
    }

    const qreal scalingNum = ((double)scaling) / 100;
    if (qFuzzyCompare(output->scale(), scalingNum)) {
        if (m_scaling != scaling) {
            m_scaling = scaling;
            Q_EMIT scalingChanged();
        }
        return;
    }

    output->setScale(scalingNum);

    // Ro: exec() arayüzü kilitliyordu; KScreen isteği bitince özellik güncellenir.
    auto setop = new KScreen::SetConfigOperation(m_config, this);
    connect(setop, &KScreen::SetConfigOperation::finished, this, [this, scaling](KScreen::ConfigOperation *op) {
        if (op->hasError()) {
            return;
        }
        if (m_scaling != scaling) {
            m_scaling = scaling;
            Q_EMIT scalingChanged();
        }
    });
}

QStringList PrepareUtil::scalingOptions()
{
    return {
        u"50%"_s,
        u"75%"_s,
        u"100%"_s,
        u"125%"_s,
        u"150%"_s,
        u"175%"_s,
        u"200%"_s,
        u"225%"_s,
        u"250%"_s,
        u"275%"_s,
        u"300%"_s,
    };
}

bool PrepareUtil::usingDarkTheme() const
{
    return m_usingDarkTheme;
}

void PrepareUtil::setUsingDarkTheme(bool usingDarkTheme)
{
    // use plasma-apply-lookandfeel since it has logic for notifying the shell of changes
    QProcess::execute(u"plasma-apply-lookandfeel"_s, {QStringLiteral("--apply"), lookAndFeel(usingDarkTheme)});

    m_usingDarkTheme = usingDarkTheme;
    Q_EMIT usingDarkThemeChanged();
}

QString PrepareUtil::accentColor() const
{
    return m_accentColor;
}

void PrepareUtil::setAccentColor(const QString &color)
{
    if (color.isEmpty()) {
        // Vurgu rengi şema renklerine karıştırılarak yazılır; silip global temayı yeniden uygulamak
        // şemanın kendi renklerini geri getirir.
        m_colorsSettings->setAccentColor(QColor(Qt::transparent));
        m_colorsSettings->save();
        QProcess::startDetached(u"plasma-apply-lookandfeel"_s, {u"--apply"_s, lookAndFeel(m_usingDarkTheme)});
    } else {
        // plasma-apply-colorscheme kdeglobals'ı yazar ve açık uygulamalara bildirir. Ama --accent-color yolunda bildirimi
        // dosyayı diske yazmadan önce gönderiyor (6.8.4); uygulamalar bir önceki vurguyu okuyor. Araç bitince (dosya
        // yazılmış olur) PaletteChanged bildirimi yeniden gönderilir.
        // Araç [General] AccentColor'ı da yazmıyor: vurgu kalıcı olmaz (şema yeniden uygulanınca, ör. açık/koyu
        // değişince, kaybolur) ve GTK renkleri (kde-gtk-config yalnız AccentColor değişince yeniler) eski kalır.
        // Araç bitince ikisi de burada yapılır.
        auto *process = new QProcess(this);
        connect(process, &QProcess::finished, this, [process, color]() {
            const KSharedConfigPtr globals = KSharedConfig::openConfig(u"kdeglobals"_s);
            globals->reparseConfiguration(); // araç dosyayı yeni yazdı
            KConfigGroup general(globals, u"General"_s);
            general.writeEntry("AccentColor", QColor(color), KConfig::Notify);
            general.sync();
            auto message = QDBusMessage::createSignal(u"/KGlobalSettings"_s, u"org.kde.KGlobalSettings"_s, u"notifyChange"_s);
            message << 0 << 0; // KGlobalSettings::PaletteChanged
            QDBusConnection::sessionBus().send(message);
            process->deleteLater();
        });
        process->start(u"plasma-apply-colorscheme"_s, {u"--accent-color"_s, color});
    }
    m_accentColor = color;
    Q_EMIT accentColorChanged();
}

QString PrepareUtil::secondaryColor() const
{
    return m_secondaryColor;
}

void PrepareUtil::setSecondaryColor(const QString &value)
{
    // Ro-Theme (widget'lar), Ro-Style (düğmeler) ve Ro tepsisi bu anahtarı okur
    const KSharedConfigPtr globals = KSharedConfig::openConfig(u"kdeglobals"_s);
    globals->reparseConfiguration();
    KConfigGroup ro(globals, u"Ro"_s);
    if (value == u"accent"_s) {
        ro.deleteEntry("SecondaryColor", KConfig::Notify); // varsayılan
    } else {
        ro.writeEntry("SecondaryColor", value, KConfig::Notify);
    }
    globals->sync();

    // Ro-Style yeniden okuyup açık pencereleri yeniden çizer; widget'lar dosyayı kendileri izler
    auto message = QDBusMessage::createSignal(u"/KGlobalSettings"_s, u"org.kde.KGlobalSettings"_s, u"notifyChange"_s);
    message << 0 << 0; // KGlobalSettings::PaletteChanged
    QDBusConnection::sessionBus().send(message);

    m_secondaryColor = value;
    Q_EMIT secondaryColorChanged();
}

#include "moc_prepareutil.cpp"
