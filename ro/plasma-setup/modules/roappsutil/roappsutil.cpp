// SPDX-FileCopyrightText: Project Ro-ASD
// SPDX-License-Identifier: GPL-2.0-or-later

#include "roappsutil.h"

#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QJsonArray>
#include <QJsonDocument>
#include <QJsonObject>
#include <QLoggingCategory>
#include <QRegularExpression>
#include <QSaveFile>
#include <QUrl>

using namespace Qt::StringLiterals;

Q_LOGGING_CATEGORY(RoApps, "org.ro.plasmasetup.apps", QtInfoMsg)

namespace
{
QString fromEnvironment(const char *name, const QString &fallback)
{
    const QString value = qEnvironmentVariable(name);
    return value.isEmpty() ? fallback : value;
}

// Catalog ids are written into the selection file and read by a root service: keep them plain
bool plainId(const QString &id)
{
    static const QRegularExpression pattern(u"^[a-z0-9][a-z0-9._-]{0,63}$"_s);
    return pattern.match(id).hasMatch();
}
}

RoAppsUtil::RoAppsUtil(QObject *parent)
    : QObject(parent)
    , m_catalogPath(fromEnvironment("RO_FIRSTBOOT_CATALOG", u"/usr/share/ro-store/firstboot/catalog-v1.json"_s))
    , m_selectionPath(fromEnvironment("RO_FIRSTBOOT_SELECTION", u"/var/lib/ro-asd/firstboot/apps/selection-v1.json"_s))
{
    load();
}

void RoAppsUtil::load()
{
    QFile file(m_catalogPath);
    if (!file.open(QIODevice::ReadOnly)) {
        qCInfo(RoApps) << "No first-boot catalog at" << m_catalogPath << "- the Preferences page stays hidden";
        return;
    }
    QJsonParseError error;
    const QJsonDocument document = QJsonDocument::fromJson(file.readAll(), &error);
    if (error.error != QJsonParseError::NoError || !document.isObject() || document[u"version"_s].toInt() != 1) {
        qCWarning(RoApps) << "Unreadable first-boot catalog" << m_catalogPath << error.errorString();
        return;
    }

    const QDir base = QFileInfo(m_catalogPath).absoluteDir();
    const QJsonArray categories = document[u"categories"_s].toArray();
    for (const QJsonValue &categoryValue : categories) {
        const QJsonObject categoryObject = categoryValue.toObject();
        Category category;
        category.id = categoryObject[u"id"_s].toString();
        category.defaultHandler = categoryObject[u"defaultHandler"_s].toBool();
        if (!plainId(category.id)) {
            qCWarning(RoApps) << "Skipping catalog category with a bad id" << category.id;
            continue;
        }
        const QJsonArray apps = categoryObject[u"apps"_s].toArray();
        for (const QJsonValue &appValue : apps) {
            const QJsonObject object = appValue.toObject();
            App app;
            app.id = object[u"id"_s].toString();
            app.category = category.id;
            app.name = object[u"name"_s].toString();
            app.rpm = object[u"rpm"_s].toString();
            app.flatpak = object[u"flatpak"_s].toString();
            app.preinstalled = object[u"preinstalled"_s].toBool();
            app.selectable = object[u"available"_s].toBool(true);
            const QString icon = object[u"icon"_s].toString();
            // A path is relative to the catalog; anything else is an icon theme name
            app.icon = icon.contains(u'/') ? QUrl::fromLocalFile(base.absoluteFilePath(icon)).toString() : icon;
            if (!plainId(app.id) || app.name.isEmpty() || m_apps.contains(app.id)
                || (app.selectable && app.rpm.isEmpty() && app.flatpak.isEmpty())) {
                qCWarning(RoApps) << "Skipping catalog entry" << app.id << "in" << category.id;
                continue;
            }
            m_apps.insert(app.id, app);
            category.apps.append(app.id);
            // What the system already has starts ticked
            if (app.preinstalled) {
                m_selected.insert(app.id);
                if (category.defaultHandler && !m_defaults.contains(category.id)) {
                    m_defaults.insert(category.id, app.id);
                }
            }
        }
        if (!category.apps.isEmpty()) {
            m_categories.append(category);
        }
    }
}

bool RoAppsUtil::available() const
{
    return !m_categories.isEmpty();
}

int RoAppsUtil::revision() const
{
    return m_revision;
}

QString RoAppsUtil::catalogPath() const
{
    return m_catalogPath;
}

QString RoAppsUtil::selectionPath() const
{
    return m_selectionPath;
}

QVariantList RoAppsUtil::apps(const QString &category) const
{
    QVariantList result;
    for (const Category &c : m_categories) {
        if (c.id != category) {
            continue;
        }
        for (const QString &id : c.apps) {
            const App &app = m_apps[id];
            const QString source = app.preinstalled ? u"installed"_s
                : !app.selectable                   ? u"soon"_s
                : !app.rpm.isEmpty()                ? u"rpm"_s
                                                    : u"flatpak"_s;
            result.append(QVariantMap{{u"id"_s, app.id},
                                      {u"name"_s, app.name},
                                      {u"icon"_s, app.icon},
                                      {u"source"_s, source},
                                      {u"selectable"_s, app.selectable}});
        }
    }
    return result;
}

bool RoAppsUtil::isSelected(const QString &appId) const
{
    return m_selected.contains(appId);
}

QStringList RoAppsUtil::selectedIn(const QString &category) const
{
    QStringList result;
    for (const Category &c : m_categories) {
        if (c.id == category) {
            for (const QString &id : c.apps) {
                if (m_selected.contains(id)) {
                    result.append(id);
                }
            }
        }
    }
    return result;
}

int RoAppsUtil::selectedCount(const QString &category) const
{
    return selectedIn(category).size();
}

void RoAppsUtil::setSelected(const QString &appId, bool selected)
{
    const auto it = m_apps.constFind(appId);
    if (it == m_apps.constEnd() || !it->selectable || m_selected.contains(appId) == selected) {
        return;
    }
    if (selected) {
        m_selected.insert(appId);
    } else {
        m_selected.remove(appId);
    }
    if (hasDefault(it->category)) {
        const QStringList chosen = selectedIn(it->category);
        if (chosen.isEmpty()) {
            m_defaults.remove(it->category);
        } else if (!chosen.contains(m_defaults.value(it->category))) {
            m_defaults.insert(it->category, chosen.first());
        }
    }
    changed();
}

bool RoAppsUtil::hasDefault(const QString &category) const
{
    for (const Category &c : m_categories) {
        if (c.id == category) {
            return c.defaultHandler;
        }
    }
    return false;
}

QString RoAppsUtil::defaultApp(const QString &category) const
{
    return m_defaults.value(category);
}

void RoAppsUtil::cycleDefault(const QString &category)
{
    const QStringList chosen = selectedIn(category);
    if (!hasDefault(category) || chosen.size() < 2) {
        return;
    }
    const int index = chosen.indexOf(m_defaults.value(category));
    m_defaults.insert(category, chosen.at((index + 1) % chosen.size()));
    changed();
}

QString RoAppsUtil::preinstalledApp(const QString &category) const
{
    for (const Category &c : m_categories) {
        if (c.id == category) {
            for (const QString &id : c.apps) {
                if (m_apps[id].preinstalled) {
                    return id;
                }
            }
        }
    }
    return {};
}

QString RoAppsUtil::replacedApp(const QString &category) const
{
    const QString preinstalled = preinstalledApp(category);
    if (preinstalled.isEmpty() || m_selected.contains(preinstalled) || selectedIn(category).isEmpty()) {
        return {};
    }
    return preinstalled;
}

QString RoAppsUtil::name(const QString &appId) const
{
    return m_apps.value(appId).name;
}

QVariantList RoAppsUtil::toInstall() const
{
    QVariantList result;
    for (const Category &c : m_categories) {
        for (const QString &id : c.apps) {
            const App &app = m_apps[id];
            if (m_selected.contains(id) && !app.preinstalled) {
                result.append(QVariantMap{{u"id"_s, app.id}, {u"name"_s, app.name}, {u"icon"_s, app.icon}});
            }
        }
    }
    return result;
}

QStringList RoAppsUtil::toRemove() const
{
    QStringList result;
    for (const Category &c : m_categories) {
        const QString replaced = replacedApp(c.id);
        if (!replaced.isEmpty()) {
            result.append(m_apps[replaced].name);
        }
    }
    return result;
}

void RoAppsUtil::changed()
{
    ++m_revision;
    Q_EMIT revisionChanged();
    save();
}

bool RoAppsUtil::save() const
{
    QJsonArray install;
    QJsonArray remove;
    QJsonObject defaults;
    for (const Category &c : m_categories) {
        for (const QString &id : c.apps) {
            const App &app = m_apps[id];
            QJsonObject entry{{u"id"_s, app.id}, {u"category"_s, app.category}};
            if (!app.rpm.isEmpty()) {
                entry.insert(u"rpm"_s, app.rpm);
            }
            if (!app.flatpak.isEmpty()) {
                entry.insert(u"flatpak"_s, app.flatpak);
            }
            if (m_selected.contains(id) && !app.preinstalled) {
                install.append(entry);
            }
        }
        // Removed only after the replacement is installed; the service enforces that order
        const QString replaced = replacedApp(c.id);
        if (!replaced.isEmpty()) {
            remove.append(QJsonObject{{u"id"_s, replaced}, {u"category"_s, c.id}, {u"rpm"_s, m_apps[replaced].rpm}});
        }
        if (c.defaultHandler && m_defaults.contains(c.id)) {
            defaults.insert(c.id, m_defaults.value(c.id));
        }
    }
    const QJsonObject root{{u"version"_s, 1},
                           {u"catalog"_s, m_catalogPath},
                           {u"install"_s, install},
                           {u"remove"_s, remove},
                           {u"defaults"_s, defaults}};

    QSaveFile file(m_selectionPath);
    if (!file.open(QIODevice::WriteOnly) || file.write(QJsonDocument(root).toJson()) < 0 || !file.commit()) {
        qCWarning(RoApps) << "Could not write the application choices to" << m_selectionPath << file.errorString();
        return false;
    }
    return true;
}
