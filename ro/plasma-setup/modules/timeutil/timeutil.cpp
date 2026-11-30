// SPDX-FileCopyrightText: 2023 by Devin Lin <devin@kde.org>
// SPDX-FileCopyrightText: 2025 Kristen McWilliam <kristen@kde.org>
//
// SPDX-License-Identifier: GPL-2.0-or-later

#include "timeutil.h"

#include "timedate_interface.h"

#include <QCollator>
#include <QDBusPendingCallWatcher>
#include <QDateTime>
#include <QHash>
#include <QLocale>
#include <QTimeZone>

#include <algorithm>

#include <KCountry>
#include <KTimeZone>

using namespace Qt::StringLiterals;

namespace
{
// Ro: format an offset in seconds as "UTC+03:00" / "UTC-05:30" / "UTC+00:00".
QString offsetText(int offsetSeconds)
{
    const QString sign = offsetSeconds < 0 ? u"-"_s : u"+"_s;
    const int absolute = qAbs(offsetSeconds);
    return QStringLiteral("UTC%1%2:%3").arg(sign).arg(absolute / 3600, 2, 10, QLatin1Char('0')).arg((absolute % 3600) / 60, 2, 10, QLatin1Char('0'));
}

// Ro: build the QML-friendly description of a single timezone.
QVariantMap zoneMap(const QString &id, const QDateTime &now)
{
    const QTimeZone zone(id.toUtf8());
    const KCountry country = KTimeZone::country(id.toUtf8().constData());

    QString city = id.mid(id.lastIndexOf(QLatin1Char('/')) + 1);
    city.replace(QLatin1Char('_'), QLatin1Char(' '));

    QVariantMap map;
    map[u"id"_s] = id;
    map[u"city"_s] = city;
    map[u"country"_s] = country.isValid() ? country.name() : QString();
    map[u"countryCode"_s] = country.isValid() ? country.alpha2() : QString();
    map[u"offset"_s] = zone.offsetFromUtc(now);
    map[u"offsetText"_s] = offsetText(zone.offsetFromUtc(now));
    return map;
}
}

TimeUtil::TimeUtil(QObject *parent)
    : QObject{parent}
    , m_dbusInterface(new OrgFreedesktopTimedate1Interface(u"org.freedesktop.timedate1"_s, u"/org/freedesktop/timedate1"_s, QDBusConnection::systemBus(), this))
{
}

QString TimeUtil::currentTimeZone() const
{
    return QString::fromUtf8(QTimeZone::systemTimeZoneId());
}

void TimeUtil::setCurrentTimeZone(const QString &timeZone)
{
    auto reply = m_dbusInterface->SetTimezone(timeZone, false);
    auto watcher = new QDBusPendingCallWatcher(reply, nullptr);
    connect(watcher, &QDBusPendingCallWatcher::finished, this, [this, reply]() {
        if (reply.isValid()) {
            Q_EMIT currentTimeZoneChanged();
        }
    });
}

// Ro: list available zones once, sorted by localized country name then city name.
QVariantList TimeUtil::zones() const
{
    if (!m_zones.isEmpty()) {
        return m_zones;
    }

    const QDateTime now = QDateTime::currentDateTimeUtc();
    const QList<QByteArray> ids = QTimeZone::availableTimeZoneIds();
    m_zones.reserve(ids.size());

    for (const QByteArray &id : ids) {
        if (!id.contains('/') || id.startsWith("Etc/")) {
            continue;
        }
        // Ro: only canonical zones of a country; skips legacy links such as US/Alaska or
        // Asia/Istanbul, which would otherwise show up as duplicates without a country.
        const KCountry country = KTimeZone::country(id.constData());
        if (!country.isValid()) {
            continue;
        }
        const QList<const char *> countryZones = country.timeZoneIds();
        if (std::none_of(countryZones.cbegin(), countryZones.cend(), [&id](const char *zone) {
                return id == zone;
            })) {
            continue;
        }
        m_zones.append(zoneMap(QString::fromUtf8(id), now));
    }

    QCollator collator;
    std::sort(m_zones.begin(), m_zones.end(), [&collator](const QVariant &left, const QVariant &right) {
        const QVariantMap leftMap = left.toMap();
        const QVariantMap rightMap = right.toMap();

        const int countryComparison = collator.compare(leftMap.value(u"country"_s).toString(), rightMap.value(u"country"_s).toString());
        if (countryComparison != 0) {
            return countryComparison < 0;
        }
        return collator.compare(leftMap.value(u"city"_s).toString(), rightMap.value(u"city"_s).toString()) < 0;
    });

    return m_zones;
}

// Ro: describe a single zone, returning an empty map for unknown ids.
QVariantMap TimeUtil::zoneInfo(const QString &id) const
{
    if (id.isEmpty() || !QTimeZone(id.toUtf8()).isValid()) {
        return QVariantMap();
    }
    return zoneMap(id, QDateTime::currentDateTimeUtc());
}

// Ro: guess a sensible zone from the current setting, falling back to the locale's territory.
QString TimeUtil::guessTimeZone(const QString &locale) const
{
    const QString current = currentTimeZone();
    if (!current.isEmpty() && current != u"UTC"_s && !current.startsWith(u"Etc/"_s)) {
        return current;
    }

    QString territoryCode;
    const int separator = locale.lastIndexOf(QLatin1Char('_'));
    if (separator >= 0 && separator + 1 < locale.size()) {
        territoryCode = locale.mid(separator + 1);
    } else if (!locale.isEmpty()) {
        territoryCode = QLocale::territoryToCode(QLocale(locale).territory());
    }

    // Ro: countries with several zones list them alphabetically (US starts with Anchorage);
    // use the zone most people there live in.
    static const QHash<QString, QString> mainZone = {
        {u"US"_s, u"America/New_York"_s},     {u"CA"_s, u"America/Toronto"_s},
        {u"MX"_s, u"America/Mexico_City"_s},  {u"BR"_s, u"America/Sao_Paulo"_s},
        {u"AR"_s, u"America/Argentina/Buenos_Aires"_s}, {u"CL"_s, u"America/Santiago"_s},
        {u"EC"_s, u"America/Guayaquil"_s},    {u"RU"_s, u"Europe/Moscow"_s},
        {u"UA"_s, u"Europe/Kyiv"_s},          {u"KZ"_s, u"Asia/Almaty"_s},
        {u"CN"_s, u"Asia/Shanghai"_s},        {u"ID"_s, u"Asia/Jakarta"_s},
        {u"AU"_s, u"Australia/Sydney"_s},     {u"NZ"_s, u"Pacific/Auckland"_s},
        {u"DE"_s, u"Europe/Berlin"_s},        {u"ES"_s, u"Europe/Madrid"_s},
        {u"PT"_s, u"Europe/Lisbon"_s},        {u"MN"_s, u"Asia/Ulaanbaatar"_s},
        {u"CD"_s, u"Africa/Kinshasa"_s},      {u"MY"_s, u"Asia/Kuala_Lumpur"_s},
    };
    territoryCode = territoryCode.toUpper();
    if (const auto it = mainZone.constFind(territoryCode); it != mainZone.cend() && QTimeZone(it->toUtf8()).isValid()) {
        return *it;
    }

    if (!territoryCode.isEmpty()) {
        // Ro: KCountry::timeZoneIds() returns QList<const char *>.
        const QList<const char *> timeZoneIds = KCountry::fromAlpha2(territoryCode).timeZoneIds();
        if (!timeZoneIds.isEmpty()) {
            return QString::fromUtf8(timeZoneIds.first());
        }
    }

    return u"UTC"_s;
}

// Ro: current time in another zone.
QString TimeUtil::localTime(const QString &id) const
{
    const QTimeZone zone(id.toUtf8());
    if (!zone.isValid()) {
        return QString();
    }
    return QDateTime::currentDateTime(zone).time().toString(u"HH:mm"_s);
}

// Ro: current date in another zone, localized.
QString TimeUtil::localDate(const QString &id) const
{
    const QTimeZone zone(id.toUtf8());
    if (!zone.isValid()) {
        return QString();
    }
    return QLocale().toString(QDateTime::currentDateTime(zone).date(), u"dddd, d MMMM"_s);
}

// Ro: NTP availability reported by timedate1.
bool TimeUtil::canNtp() const
{
    if (!m_dbusInterface) {
        return false;
    }
    return m_dbusInterface->canNTP();
}

// Ro: current NTP setting reported by timedate1.
bool TimeUtil::ntp() const
{
    if (!m_dbusInterface) {
        return false;
    }
    return m_dbusInterface->nTP();
}

// Ro: toggle NTP without interactive authentication.
void TimeUtil::setNtp(bool enabled)
{
    m_dbusInterface->SetNTP(enabled, false);
    Q_EMIT ntpChanged();
}

#include "moc_timeutil.cpp"
