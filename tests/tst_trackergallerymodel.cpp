/*
 * SPDX-FileCopyrightText: 2026 Nemo Mobile contributors
 * SPDX-License-Identifier: BSD-3-Clause
 */

#include <gio/gio.h>
#include <libtracker-sparql/tracker-sparql.h>

#include "trackergallerymodel.h"

#include <QTest>

// Runs the model against an index with the data that localsearch stores when it may not read the files
class TestTrackerGalleryModel : public QObject {
    Q_OBJECT

private slots:
    void initTestCase();
    void filter_data();
    void filter();
    void cleanupTestCase();

private:
    void addFile(const QByteArray& name, const QByteArray& mimeType);

    GDBusConnection* m_bus = nullptr;
    TrackerSparqlConnection* m_index = nullptr;
    TrackerEndpointDBus* m_endpoint = nullptr;
};

void TestTrackerGalleryModel::initTestCase()
{
    m_bus = g_bus_get_sync(G_BUS_TYPE_SESSION, nullptr, nullptr);
    QVERIFY(m_bus);
    GFile* ontology = tracker_sparql_get_ontology_nepomuk();
    m_index = tracker_sparql_connection_new(TRACKER_SPARQL_CONNECTION_FLAGS_NONE, nullptr, ontology, nullptr, nullptr);
    g_object_unref(ontology);
    QVERIFY(m_index);

    addFile("b.jpg", "image/jpeg");
    addFile("a.png", "image/png");
    addFile("c.mp4", "video/mp4");
    addFile("d.mp3", "audio/mpeg");

    m_endpoint = tracker_endpoint_dbus_new(m_index, m_bus, nullptr, nullptr, nullptr);
    QVERIFY(m_endpoint);
    // The model asks for this name first
    GVariant* reply = g_dbus_connection_call_sync(m_bus, "org.freedesktop.DBus", "/org/freedesktop/DBus",
        "org.freedesktop.DBus", "RequestName", g_variant_new("(su)", "org.freedesktop.Tracker3.Miner.Files", 0u), nullptr,
        G_DBUS_CALL_FLAGS_NONE, -1, nullptr, nullptr);
    QVERIFY(reply);
    g_variant_unref(reply);
}

void TestTrackerGalleryModel::cleanupTestCase()
{
    g_clear_object(&m_endpoint);
    g_clear_object(&m_index);
    g_clear_object(&m_bus);
}

void TestTrackerGalleryModel::addFile(const QByteArray& name, const QByteArray& mimeType)
{
    const QByteArray url = "file:///pictures/" + name;
    const QByteArray update = "INSERT DATA { <" + url + "> a nfo:FileDataObject ; nie:url '" + url + "' ; nfo:fileName '" + name
        + "' ; nie:interpretedAs <urn:" + name + "> . <urn:" + name + "> a nie:InformationElement ; nie:mimeType '" + mimeType
        + "' ; nie:isStoredAs <" + url + "> }";
    GError* error = nullptr;
    tracker_sparql_connection_update(m_index, update.constData(), nullptr, &error);
    QVERIFY2(!error, error ? error->message : "");
}

void TestTrackerGalleryModel::filter_data()
{
    QTest::addColumn<QString>("mode");
    QTest::addColumn<QStringList>("names");
    QTest::newRow("all") << "all" << QStringList { "a.png", "b.jpg", "c.mp4" };
    QTest::newRow("images") << "images" << QStringList { "a.png", "b.jpg" };
    QTest::newRow("videos") << "videos" << QStringList { "c.mp4" };
}

void TestTrackerGalleryModel::filter()
{
    QFETCH(QString, mode);
    QFETCH(QStringList, names);

    TrackerGalleryModel model;
    model.setFilterMode(mode);
    QTRY_VERIFY(!model.loading());
    QVERIFY(!model.error());

    QStringList found;
    for (int i = 0; i < model.rowCount(); ++i) {
        found << model.get(i).value("fileName").toString();
    }
    QCOMPARE(found, names);
    QCOMPARE(model.isVideo(0), mode == "videos");
}

QTEST_GUILESS_MAIN(TestTrackerGalleryModel)

#include "tst_trackergallerymodel.moc"
