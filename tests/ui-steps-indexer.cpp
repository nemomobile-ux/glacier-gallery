/*
 * This library is free software; you can redistribute it and/or
 * modify it under the terms of the GNU Library General Public
 * License as published by the Free Software Foundation; either
 * version 2 of the License, or (at your option) any later version.
 *
 * This library is distributed in the hope that it will be useful,
 * but WITHOUT ANY WARRANTY; without even the implied warranty of
 * MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the GNU
 * Library General Public License for more details.
 *
 * You should have received a copy of the GNU Library General Public License
 * along with this library; see the file COPYING.LIB.  If not, write to
 * the Free Software Foundation, Inc., 51 Franklin Street, Fifth Floor,
 * Boston, MA 02110-1301, USA.
 */

// Stand-in for the file indexer in the UI steps test: draws a few pictures into a folder, puts them into an index
// in memory with the data the indexer would store, offers the index on the session bus under the name of the
// indexer, then runs the application and returns its exit code.
// Usage: ui-steps-indexer [--empty | --many COUNT] FOLDER APPLICATION [ARGUMENTS...]
// --empty: no files, for the steps of an empty gallery. Run it in its own session bus (dbus-run-session).
// --many COUNT: COUNT more pictures, so that the grid still loads thumbnails for a while.

#include <gio/gio.h>
#include <libtracker-sparql/tracker-sparql.h>

#include <QColor>
#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QGuiApplication>
#include <QImage>
#include <QPainter>
#include <QProcess>
#include <QTextStream>
#include <QUrl>

struct Picture {
    const char* name;
    int width;
    int height;
    QRgb color;
    const char* modified;
};

// Names, sizes and dates differ, so that the sorting by name and by date gives another order than the index.
static const Picture pictures[] = {
    { "harbour.png", 640, 480, 0xff2a6fdb, "2026-03-01T10:00:00Z" },
    { "forest.png", 480, 640, 0xff2f9e44, "2026-01-15T08:30:00Z" },
    { "sunset.png", 800, 450, 0xffe8590c, "2026-02-20T18:45:00Z" },
    { "snow.png", 500, 500, 0xffdee2e6, "2026-04-02T12:00:00Z" },
    { "night.png", 640, 360, 0xff1c1f4a, "2025-12-24T22:10:00Z" },
};

static bool update(TrackerSparqlConnection* index, const QString& sparql)
{
    GError* error = nullptr;
    tracker_sparql_connection_update(index, sparql.toUtf8().constData(), nullptr, &error);
    if (error) {
        QTextStream(stderr) << "index update failed: " << error->message << Qt::endl;
        g_error_free(error);
        return false;
    }
    return true;
}

// A picture with a frame and a circle, so that rotations and flips of the editor are visible.
static bool drawPicture(const Picture& picture, const QString& path)
{
    QImage image(picture.width, picture.height, QImage::Format_RGB32);
    image.fill(picture.color);
    QPainter painter(&image);
    painter.setPen(QPen(Qt::white, 12));
    painter.drawRect(image.rect().adjusted(6, 6, -6, -6));
    painter.setBrush(QColor(255, 255, 255, 160));
    painter.drawEllipse(QPoint(picture.width / 4, picture.height / 4), picture.height / 6, picture.height / 6);
    painter.end();
    return image.save(path);
}

// The class of the resource must be one that the properties in extra apply to: nmm:Photo or nmm:Video
static bool addFile(TrackerSparqlConnection* index, const QString& path, const QString& type, const QString& mimeType,
    const QString& modified, const QString& extra)
{
    const QString url = QUrl::fromLocalFile(path).toString();
    const QString name = QFileInfo(path).fileName();
    const QString resource = "urn:ui-steps:" + name;
    const QString sparql = "INSERT DATA { <" + url + "> a nfo:FileDataObject ; nie:url '" + url + "' ; nfo:fileName '"
        + name + "' ; nfo:fileSize " + QString::number(QFileInfo(path).size()) + " ; nfo:fileLastModified '" + modified
        + "'^^xsd:dateTime ; nie:interpretedAs <" + resource + "> . <" + resource + "> a " + type
        + " ; nie:mimeType '" + mimeType + "' ; nie:isStoredAs <" + url + "> " + extra
        + " }";
    return update(index, sparql);
}

int main(int argc, char* argv[])
{
    QGuiApplication app(argc, argv);
    QStringList arguments = app.arguments().mid(1);
    const bool empty = !arguments.isEmpty() && arguments.first() == "--empty";
    if (empty) {
        arguments.removeFirst();
    }
    int moreCount = 0;
    if (arguments.size() > 1 && arguments.first() == "--many") {
        moreCount = arguments.at(1).toInt();
        arguments.remove(0, 2);
    }
    if (arguments.size() < 2) {
        QTextStream(stderr) << "usage: ui-steps-indexer [--empty | --many COUNT] FOLDER APPLICATION [ARGUMENTS...]"
                            << Qt::endl;
        return 2;
    }
    const QString folder = arguments.takeFirst();
    const QString application = arguments.takeFirst();

    GDBusConnection* bus = g_bus_get_sync(G_BUS_TYPE_SESSION, nullptr, nullptr);
    GFile* ontology = tracker_sparql_get_ontology_nepomuk();
    TrackerSparqlConnection* index
        = tracker_sparql_connection_new(TRACKER_SPARQL_CONNECTION_FLAGS_NONE, nullptr, ontology, nullptr, nullptr);
    g_object_unref(ontology);
    if (!bus || !index) {
        QTextStream(stderr) << "no session bus or no index" << Qt::endl;
        return 2;
    }

    // Start from an empty folder, so that a file saved by the editor in the last run does not stay
    QDir(folder).removeRecursively();
    QDir().mkpath(folder);
    if (!empty) {
        for (const Picture& picture : pictures) {
            const QString path = folder + "/" + picture.name;
            if (!drawPicture(picture, path) || !addFile(index, path, "nmm:Photo", "image/png", picture.modified, "")) {
                return 2;
            }
        }
        for (int i = 0; i < moreCount; ++i) {
            const Picture picture = { "more.png", 1200, 900, 0xff868e96, "2024-01-01T00:00:00Z" };
            const QString path = folder + QString("/more-%1.png").arg(i, 3, 10, QChar('0'));
            if (!drawPicture(picture, path) || !addFile(index, path, "nmm:Photo", "image/png", picture.modified, "")) {
                return 2;
            }
        }
        // Camera data for the details page of the first picture
        const QString camera = "nfo:orientation nfo:orientation-top ; nmm:fnumber 2.8 ; nmm:focalLength 4.2 ; "
                               "nmm:exposureTime 0.01 ; nfo:equipment [ a nfo:Equipment ; nfo:manufacturer 'Pine64' ; "
                               "nfo:model 'PinePhone' ] ; slo:location [ a slo:GeoLocation ; slo:latitude 49.2 ; "
                               "slo:longitude 16.6 ; slo:altitude 237.4 ]";
        if (!update(index, "INSERT DATA { <urn:ui-steps:harbour.png> " + camera + " }")) {
            return 2;
        }
        // A video, only in the index and as a file without a picture format: enough for the list, the filter and
        // the details page; it does not play
        const QString video = folder + "/clip.mp4";
        QFile videoFile(video);
        if (!videoFile.open(QIODevice::WriteOnly) || videoFile.write("not a real video") < 0) {
            return 2;
        }
        videoFile.close();
        const QString videoData = "; nfo:duration 75 ; nfo:frameRate 30.0";
        if (!addFile(index, video, "nmm:Video", "video/mp4", "2026-05-05T09:00:00Z", videoData)) {
            return 2;
        }
    }

    TrackerEndpointDBus* endpoint = tracker_endpoint_dbus_new(index, bus, nullptr, nullptr, nullptr);
    GVariant* reply = g_dbus_connection_call_sync(bus, "org.freedesktop.DBus", "/org/freedesktop/DBus",
        "org.freedesktop.DBus", "RequestName", g_variant_new("(su)", "org.freedesktop.Tracker3.Miner.Files", 0u),
        nullptr, G_DBUS_CALL_FLAGS_NONE, -1, nullptr, nullptr);
    if (!endpoint || !reply) {
        QTextStream(stderr) << "cannot offer the index on the bus" << Qt::endl;
        return 2;
    }
    g_variant_unref(reply);

    // The endpoint answers from the GLib main loop, which the Qt event loop runs
    QProcess process;
    process.setProcessChannelMode(QProcess::ForwardedChannels);
    QObject::connect(&process, &QProcess::finished, &app, [&app, &process]() {
        app.exit(process.exitStatus() == QProcess::NormalExit ? process.exitCode() : 3);
    });
    QObject::connect(&process, &QProcess::errorOccurred, &app, [&app](QProcess::ProcessError error) {
        if (error == QProcess::FailedToStart) {
            app.exit(3);
        }
    });
    process.start(application, arguments);
    const int result = app.exec();

    g_object_unref(endpoint);
    g_object_unref(index);
    g_object_unref(bus);
    return result;
}
