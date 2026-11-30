// SPDX-License-Identifier: MIT
// Page mode of the development probe: loads one Ro page (a KPackage staged by
// tools/harness.py into a fresh XDG_DATA_HOME) with the unchanged upstream
// SetupModule and reports facts as JSON. Policy decisions stay in the harness.
#include "pages.h"

#include <KLocalizedQmlContext>
#include <KLocalizedString>
#include <KPackage/Package>
#include <KPackage/PackageLoader>
#include <KPluginMetaData>
#include <QCoreApplication>
#include <QGuiApplication>
#include <QImage>
#include <QJsonArray>
#include <QJsonDocument>
#include <QJsonObject>
#include <QQmlComponent>
#include <QQmlEngine>
#include <QQmlExpression>
#include <QQuickItem>
#include <QQuickWindow>
#include <QTest>
#include <QTextStream>
#include <cmath>
#include <memory>
#include <stdexcept>

namespace
{
QJsonArray recordedMessages;

void recordMessage(QtMsgType type, const QMessageLogContext &context, const QString &message)
{
    if (type == QtWarningMsg || type == QtCriticalMsg || type == QtFatalMsg) {
        recordedMessages.append(QJsonObject{{"type", int(type)},
                                            {"category", QString::fromLatin1(context.category ? context.category : "")},
                                            {"text", message}});
    }
}

void require(bool condition, const QString &message)
{
    if (!condition) {
        throw std::runtime_error(message.toStdString());
    }
}

std::unique_ptr<QObject> createPlain(QQmlComponent &component)
{
    auto result = std::unique_ptr<QObject>(component.create());
    require(result && !component.isError(), QStringLiteral("QML creation failed: ") + component.errorString());
    return result;
}

std::unique_ptr<QObject> createModule(QQmlComponent &component)
{
    auto result = createPlain(component);
    // Confirm the real upstream class, without including its private C++ header.
    require(QString::fromLatin1(result->metaObject()->className()).contains(QStringLiteral("SetupModule")),
            QStringLiteral("root is not the upstream SetupModule"));
    return result;
}

void settle(int milliseconds = 60)
{
    QTest::qWait(milliseconds);
    QCoreApplication::processEvents();
}

// Image.Loading is 2; the page loads its logo asynchronously.
void waitForImage(QQuickItem *image)
{
    for (int i = 0; image && i < 60 && image->property("status").toInt() == 2; ++i) {
        settle(50);
    }
}

QString itemName(const QString &page, const char *suffix)
{
    return QStringLiteral("ro-%1-%2").arg(page, QString::fromLatin1(suffix));
}

QJsonObject rectOf(QQuickItem *item, QQuickItem *relativeTo)
{
    const QPointF origin = item->mapToItem(relativeTo, QPointF(0, 0));
    return QJsonObject{{"x", origin.x()}, {"y", origin.y()}, {"width", item->width()}, {"height", item->height()}};
}

QString evaluate(QObject *object, const QString &expression)
{
    QQmlExpression expr(qmlContext(object), object, expression);
    const QVariant value = expr.evaluate();
    require(!expr.hasError(), QStringLiteral("expression failed: ") + expression + QStringLiteral(": ") + expr.error().toString());
    return value.toString();
}

QQuickItem *contentOf(QObject *module)
{
    auto *content = module->property("contentItem").value<QQuickItem *>();
    require(content, QStringLiteral("contentItem missing"));
    return content;
}

QJsonObject stateOf(QObject *module, const QString &page)
{
    auto *content = contentOf(module);
    QJsonObject state{{"available", module->property("available").toBool()},
                      {"nextEnabled", module->property("nextEnabled").toBool()},
                      {"content_object_name", content->objectName()}};
    for (const char *suffix : {"title", "body", "hint"}) {
        if (auto *label = content->findChild<QQuickItem *>(itemName(page, suffix))) {
            state.insert(QString::fromLatin1(suffix), label->property("text").toString());
        }
    }
    if (auto *logo = content->findChild<QQuickItem *>(itemName(page, "logo"))) {
        state.insert(QStringLiteral("logo_accessible_name"), evaluate(logo, QStringLiteral("Accessible.name")));
    }
    return state;
}

// Geometry of the page's visible parts, relative to the content item.
QJsonObject measure(QQuickItem *content, const QString &page)
{
    QJsonObject result{{"content", QJsonObject{{"width", content->width()},
                                               {"height", content->height()},
                                               {"implicit_width", content->implicitWidth()},
                                               {"implicit_height", content->implicitHeight()}}}};
    auto *panel = content->findChild<QQuickItem *>(itemName(page, "panel"));
    auto *column = content->findChild<QQuickItem *>(itemName(page, "column"));
    require(panel && column, QStringLiteral("panel/column missing"));
    result.insert(QStringLiteral("panel"), rectOf(panel, content));
    result.insert(QStringLiteral("column"), QJsonObject{{"height", column->height()}, {"implicit_height", column->implicitHeight()}});
    QJsonObject labels;
    for (const char *suffix : {"title", "body", "hint"}) {
        auto *label = content->findChild<QQuickItem *>(itemName(page, suffix));
        require(label, QStringLiteral("label missing: ") + QString::fromLatin1(suffix));
        QJsonObject rect = rectOf(label, content);
        rect.insert(QStringLiteral("content_width"), label->property("contentWidth").toDouble());
        rect.insert(QStringLiteral("content_height"), label->property("contentHeight").toDouble());
        rect.insert(QStringLiteral("line_count"), label->property("lineCount").toInt());
        rect.insert(QStringLiteral("truncated"), label->property("truncated").toBool());
        labels.insert(QString::fromLatin1(suffix), rect);
    }
    result.insert(QStringLiteral("labels"), labels);
    if (auto *logo = content->findChild<QQuickItem *>(itemName(page, "logo"))) {
        waitForImage(logo);
        QJsonObject rect = rectOf(logo, content);
        rect.insert(QStringLiteral("status"), logo->property("status").toInt()); // Image.Ready 1, Image.Error 3
        rect.insert(QStringLiteral("visible"), logo->isVisible());
        result.insert(QStringLiteral("logo"), rect);
    }
    return result;
}

// Shows the page content in a window sized like a wizard card, optionally mirrored.
class Stage
{
public:
    Stage(QQmlEngine &engine, QQuickItem *content, bool mirrored)
        : m_content(content)
    {
        QQmlComponent hostComponent(&engine);
        hostComponent.setData(QByteArrayLiteral("import QtQuick\nItem { property bool mirrored: false\n"
                                                "LayoutMirroring.enabled: mirrored\nLayoutMirroring.childrenInherit: true }"),
                              QUrl());
        m_host = createPlain(hostComponent);
        m_host->setProperty("mirrored", mirrored);
        m_hostItem = qobject_cast<QQuickItem *>(m_host.get());
        require(m_hostItem, QStringLiteral("host is not an item"));
        m_hostItem->setParentItem(m_window.contentItem());
        m_content->setParentItem(m_hostItem);
        QQmlComponent sentinelComponent(&engine);
        sentinelComponent.setData(QByteArrayLiteral("import QtQuick\nText { text: 'x'; horizontalAlignment: Text.AlignLeft }"), QUrl());
        m_sentinel = createPlain(sentinelComponent);
        m_sentinelItem = qobject_cast<QQuickItem *>(m_sentinel.get());
        m_sentinelItem->setParentItem(m_hostItem);
    }

    ~Stage()
    {
        // The module owns its content item; give it back before the window and host go away.
        m_content->setParentItem(nullptr);
    }

    QQuickItem *host() const { return m_hostItem; }
    QQuickWindow &window() { return m_window; }

    int sentinelAlignment() const { return m_sentinelItem->property("effectiveHorizontalAlignment").toInt(); }

    // Sizes the content like the card does: width from the host, height from the page.
    void size(qreal width)
    {
        m_content->setPosition(QPointF(0, 0));
        m_content->setWidth(width);
        qreal height = 0;
        for (int i = 0; i < 6; ++i) {
            settle(30);
            height = m_content->implicitHeight();
            m_content->setHeight(height);
            m_hostItem->setSize(QSizeF(width, height));
        }
        m_window.resize(int(std::ceil(width)), int(std::ceil(height)));
        if (!m_window.isVisible()) {
            m_window.show();
        }
        settle(120);
    }

    QJsonObject render()
    {
        const QImage frame = m_window.grabWindow();
        return QJsonObject{{"frame_width", frame.width()}, {"frame_height", frame.height()}, {"frame_null", frame.isNull()}};
    }

private:
    QQuickWindow m_window;
    QQuickItem *m_content;
    std::unique_ptr<QObject> m_host;
    QQuickItem *m_hostItem = nullptr;
    std::unique_ptr<QObject> m_sentinel;
    QQuickItem *m_sentinelItem = nullptr;
};

QJsonObject layoutPass(QQmlEngine &engine, QObject *module, const QString &page, qreal cardWidth, bool rtl)
{
    module->setProperty("cardWidth", cardWidth);
    auto *content = contentOf(module);
    Stage stage(engine, content, rtl);
    stage.size(cardWidth);
    QJsonObject result = measure(content, page);
    result.insert(QStringLiteral("card_width"), cardWidth);
    result.insert(QStringLiteral("rtl"), rtl);
    result.insert(QStringLiteral("sentinel_effective_alignment"), stage.sentinelAlignment()); // Text.AlignLeft 1, AlignRight 2
    result.insert(QStringLiteral("render"), stage.render());
    return result;
}

// Models the wizard's Back/forward handling: call the hook when the page defines
// one (6.8.2 also runs it on Back) and re-show the page. Nothing may change.
QJsonObject reactivationPass(QQmlEngine &engine, QObject *module, const QString &page)
{
    module->setProperty("cardWidth", 480.0);
    auto *content = contentOf(module);
    const bool hasHook = module->metaObject()->indexOfMethod("onPageActivated()") >= 0;
    Stage stage(engine, content, false);
    stage.size(480);
    const QJsonObject baselineState = stateOf(module, page);
    const QJsonObject baselineLayout = measure(content, page);
    int steps = 0;
    bool unchanged = true;
    QString difference;
    // While hidden, effective visibility legitimately differs; only logical state is compared.
    auto check = [&](bool shown) {
        settle(80);
        ++steps;
        const QJsonObject state = stateOf(module, page);
        const QJsonObject layout = shown ? measure(content, page) : baselineLayout;
        const bool same = state == baselineState && contentOf(module) == content && layout == baselineLayout;
        if (!same && unchanged) {
            difference = QStringLiteral("step %1: state %2 vs %3; layout %4 vs %5")
                             .arg(steps)
                             .arg(QString::fromUtf8(QJsonDocument(state).toJson(QJsonDocument::Compact)),
                                  QString::fromUtf8(QJsonDocument(baselineState).toJson(QJsonDocument::Compact)),
                                  QString::fromUtf8(QJsonDocument(layout).toJson(QJsonDocument::Compact)),
                                  QString::fromUtf8(QJsonDocument(baselineLayout).toJson(QJsonDocument::Compact)));
        }
        unchanged = unchanged && same;
    };
    auto activate = [&] {
        if (hasHook) {
            require(QMetaObject::invokeMethod(module, "onPageActivated"), QStringLiteral("onPageActivated failed"));
        }
    };
    activate();                 // forward onto the page
    check(true);
    content->setVisible(false); // forward off the page
    check(false);
    content->setVisible(true);  // Back onto the page
    activate();
    check(true);
    content->setParentItem(nullptr); // card re-creates its content slot
    check(false);
    content->setParentItem(stage.host());
    stage.size(480);
    activate();
    activate();                 // repeated hook calls
    check(true);
    return QJsonObject{{"has_onPageActivated", hasHook}, {"steps", steps}, {"state_unchanged", unchanged}, {"difference", difference}};
}
} // namespace

int runPageProbe(QGuiApplication &app)
{
    qInstallMessageHandler(recordMessage);
    try {
        const auto arguments = app.arguments();
        auto option = [&](const QString &name) {
            const int index = arguments.indexOf(name);
            return index >= 0 ? arguments.value(index + 1) : QString();
        };
        const QString page = option(QStringLiteral("--page"));
        const int expectedWeight = option(QStringLiteral("--weight")).toInt();
        QList<qreal> widths;
        for (const QString &width : option(QStringLiteral("--card-widths")).split(QLatin1Char(','), Qt::SkipEmptyParts)) {
            widths.append(width.toDouble());
        }
        require(!page.isEmpty() && !widths.isEmpty(), QStringLiteral("usage: --page NAME --weight N --card-widths A,B"));
        const QString id = QStringLiteral("org.ro.plasmasetup.") + page;

        // The host's own domain; the page must select its own through i18nd().
        KLocalizedString::setApplicationDomain("org.kde.plasmasetup");
        if (!option(QStringLiteral("--locale-dir")).isEmpty()) {
            KLocalizedString::addDomainLocaleDir("org.ro.plasmasetup", option(QStringLiteral("--locale-dir")));
        }
        // Same steps as the upstream language page's applyLanguageForCurrentSession().
        const QString language = option(QStringLiteral("--language"));
        if (!language.isEmpty()) {
            qputenv("LANGUAGE", language.toUtf8());
            qputenv("LANG", language.toUtf8());
            QLocale::setDefault(QLocale(language));
            QEvent localeChangeEvent(QEvent::LocaleChange);
            QCoreApplication::sendEvent(QCoreApplication::instance(), &localeChangeEvent);
            QEvent languageChangeEvent(QEvent::LanguageChange);
            QCoreApplication::sendEvent(QCoreApplication::instance(), &languageChangeEvent);
        }

        const auto packages = KPackage::PackageLoader::self()->listKPackages(QStringLiteral("KDE/PlasmaSetup"));
        KPackage::Package package;
        QJsonArray pages;
        for (const auto &candidate : packages) {
            const auto meta = candidate.metadata();
            const auto weight = meta.rawData().value(QStringLiteral("X-KDE-Weight"));
            require(weight.isDouble() && std::floor(weight.toDouble()) == weight.toDouble(), meta.pluginId() + QStringLiteral(": invalid integer weight"));
            require(candidate.isValid() && !candidate.filePath("mainscript").isEmpty(), meta.pluginId() + QStringLiteral(": invalid KPackage/mainscript"));
            pages.append(QJsonObject{{"id", meta.pluginId()}, {"weight", weight.toInt()}});
            if (meta.pluginId() == id) {
                package = candidate;
            }
        }
        require(package.isValid(), id + QStringLiteral(" not discovered by Fedora KDE/PlasmaSetup package structure"));
        require(package.metadata().rawData().value(QStringLiteral("X-KDE-Weight")).toInt() == expectedWeight, QStringLiteral("wrong discovered weight"));

        QQmlEngine engine;
        KLocalization::setupLocalizedContext(&engine);
        QQmlComponent component(&engine, QUrl::fromLocalFile(package.filePath("mainscript")));
        require(component.isReady(), QStringLiteral("QML imports/load failed: ") + component.errorString());

        // Discovery builds an instance and discards it; display builds another.
        QJsonArray instances;
        std::unique_ptr<QObject> module;
        for (int instance = 0; instance < 2; ++instance) {
            module = createModule(component);
            instances.append(stateOf(module.get(), page));
            if (instance == 0) {
                module.reset();
            }
        }

        QJsonArray layouts;
        for (const qreal width : widths) {
            layouts.append(layoutPass(engine, module.get(), page, width, false));
        }
        const QJsonObject rtl = layoutPass(engine, module.get(), page, widths.last(), true);
        const QJsonObject reactivation = reactivationPass(engine, module.get(), page);
        module.reset();

        QJsonObject output{{"status", "passed"}, {"page", id}, {"languages", QJsonArray::fromStringList(KLocalizedString::languages())}, {"pages", pages}, {"instances", instances},
                           {"layouts", layouts}, {"rtl", rtl}, {"reactivation", reactivation},
                           {"messages", recordedMessages}};
        QTextStream(stdout) << QJsonDocument(output).toJson();
        return 0;
    } catch (const std::exception &error) {
        QTextStream(stderr) << "FAIL: " << error.what() << '\n';
        for (const auto &message : recordedMessages) {
            QTextStream(stderr) << "  message: " << message.toObject().value(QStringLiteral("text")).toString() << '\n';
        }
        return 1;
    }
}
