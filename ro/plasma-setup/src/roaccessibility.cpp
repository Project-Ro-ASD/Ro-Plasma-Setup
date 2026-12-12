// SPDX-FileCopyrightText: Project Ro-ASD
//
// SPDX-License-Identifier: GPL-2.0-or-later

#include "roaccessibility.h"

#include <QDBusConnection>
#include <QDBusMessage>
#include <QDBusVariant>

namespace
{
constexpr auto s_service = "org.a11y.Bus";
constexpr auto s_path = "/org/a11y/bus";
constexpr auto s_interface = "org.a11y.Status";
constexpr auto s_property = "ScreenReaderEnabled";

QDBusMessage propertyMessage(const QString &method)
{
    return QDBusMessage::createMethodCall(QString::fromLatin1(s_service),
                                          QString::fromLatin1(s_path),
                                          QStringLiteral("org.freedesktop.DBus.Properties"),
                                          method);
}
} // namespace

RoAccessibility::RoAccessibility(QObject *parent)
    : QObject(parent)
{
    QDBusMessage reply = propertyMessage(QStringLiteral("Get")) << QString::fromLatin1(s_interface) << QString::fromLatin1(s_property);
    reply = QDBusConnection::sessionBus().call(reply);
    if (reply.type() == QDBusMessage::ReplyMessage && !reply.arguments().isEmpty()) {
        m_screenReaderEnabled = reply.arguments().constFirst().value<QDBusVariant>().variant().toBool();
    }
}

bool RoAccessibility::screenReaderEnabled() const
{
    return m_screenReaderEnabled;
}

void RoAccessibility::setScreenReaderEnabled(bool enabled)
{
    if (m_screenReaderEnabled == enabled) {
        return;
    }

    QDBusMessage call = propertyMessage(QStringLiteral("Set"))
        << QString::fromLatin1(s_interface) << QString::fromLatin1(s_property)
        << QVariant::fromValue(QDBusVariant(enabled));
    QDBusConnection::sessionBus().call(call);

    m_screenReaderEnabled = enabled;
    Q_EMIT screenReaderEnabledChanged();
}
