"""Media servers on the network (DLNA / UPnP AV): a NAS, Plex, Jellyfin,
Synology Audio Station, a Windows PC sharing music.

Finding them: an SSDP search for MediaServer devices on 239.255.255.250:1900.
Browsing: the ContentDirectory service's Browse action (SOAP), which returns
folders and songs as DIDL-Lite. Only Python's own library is needed.
"""

import socket
import threading
import time
import urllib.parse
import urllib.request
import xml.etree.ElementTree as ET
from xml.sax.saxutils import escape

from PySide6.QtCore import QObject, Property, Signal, Slot

from lychee_app import _

SSDP = ("239.255.255.250", 1900)
SEARCH = ("M-SEARCH * HTTP/1.1\r\nHOST: 239.255.255.250:1900\r\nMAN: \"ssdp:discover\"\r\n"
          "MX: 2\r\nST: urn:schemas-upnp-org:device:MediaServer:1\r\n\r\n")
NS = {"d": "urn:schemas-upnp-org:device-1-0",
      "didl": "urn:schemas-upnp-org:metadata-1-0/DIDL-Lite/",
      "dc": "http://purl.org/dc/elements/1.1/",
      "upnp": "urn:schemas-upnp-org:metadata-1-0/upnp/"}
CD = "urn:schemas-upnp-org:service:ContentDirectory:1"
AGENT = "LycheeDesktop-Music/1.0 UPnP/1.0"


def get(url, data=None, headers=None, timeout=6):
    req = urllib.request.Request(url, data=data, headers={"User-Agent": AGENT, **(headers or {})})
    with urllib.request.urlopen(req, timeout=timeout) as r:
        return r.read()


def discover(wait=3.0):
    """The description URLs of the media servers that answer."""
    found = set()
    sock = socket.socket(socket.AF_INET, socket.SOCK_DGRAM, socket.IPPROTO_UDP)
    sock.setsockopt(socket.IPPROTO_IP, socket.IP_MULTICAST_TTL, 2)
    sock.settimeout(0.5)
    try:
        for _i in range(2):            # twice: UDP may lose one
            sock.sendto(SEARCH.encode(), SSDP)
        end = time.time() + wait
        while time.time() < end:
            try:
                data, _addr = sock.recvfrom(65507)
            except socket.timeout:
                continue
            for line in data.decode("utf-8", "replace").split("\r\n"):
                key, _sep, value = line.partition(":")
                if key.strip().lower() == "location" and value.strip():
                    found.add(value.strip())
    except OSError:                    # no network: no servers, and you can search again later
        pass
    finally:
        sock.close()
    return sorted(found)


def describe(location):
    """Name, icon and the ContentDirectory control URL of one server, or None."""
    root = ET.fromstring(get(location))
    base = root.findtext("d:URLBase", default="", namespaces=NS) or location
    dev = root.find("d:device", NS)
    if dev is None:
        return None
    control = ""
    # The service may be on an embedded device too
    for svc in root.iter("{urn:schemas-upnp-org:device-1-0}service"):
        if svc.findtext("d:serviceType", default="", namespaces=NS).startswith("urn:schemas-upnp-org:service:ContentDirectory:"):
            control = urllib.parse.urljoin(base, svc.findtext("d:controlURL", default="", namespaces=NS))
            break
    if not control:
        return None
    icon = ""
    for ic in dev.findall("d:iconList/d:icon", NS):
        if ic.findtext("d:mimetype", default="", namespaces=NS) in ("image/png", "image/jpeg"):
            icon = urllib.parse.urljoin(base, ic.findtext("d:url", default="", namespaces=NS))
            break
    return {"name": dev.findtext("d:friendlyName", default="", namespaces=NS) or urllib.parse.urlparse(location).hostname,
            "udn": dev.findtext("d:UDN", default=location, namespaces=NS),
            "control": control, "icon": icon}


def seconds(text):
    """'0:03:25.000' → 205.0"""
    try:
        parts = [float(p) for p in text.split(":")]
    except ValueError:
        return 0.0
    total = 0.0
    for p in parts:
        total = total * 60 + p
    return total


def browse(control, object_id):
    """Folders and songs in one folder of a server: (folders, songs)."""
    folders, songs = [], []
    start, total = 0, 1
    while start < total and start < 5000:
        body = (f'<?xml version="1.0"?><s:Envelope xmlns:s="http://schemas.xmlsoap.org/soap/envelope/" '
                f's:encodingStyle="http://schemas.xmlsoap.org/soap/encoding/"><s:Body>'
                f'<u:Browse xmlns:u="{CD}"><ObjectID>{escape(object_id)}</ObjectID>'
                f'<BrowseFlag>BrowseDirectChildren</BrowseFlag><Filter>*</Filter>'
                f'<StartingIndex>{start}</StartingIndex><RequestedCount>500</RequestedCount>'
                f'<SortCriteria></SortCriteria></u:Browse></s:Body></s:Envelope>')
        reply = ET.fromstring(get(control, body.encode(), {
            "Content-Type": 'text/xml; charset="utf-8"', "SOAPAction": f'"{CD}#Browse"'}, timeout=15))
        result = next((e.text for e in reply.iter() if e.tag.endswith("Result")), "") or ""
        total = int(next((e.text for e in reply.iter() if e.tag.endswith("TotalMatches")), "0") or 0)
        returned = int(next((e.text for e in reply.iter() if e.tag.endswith("NumberReturned")), "0") or 0)
        if not result:
            break
        didl = ET.fromstring(result)
        for c in didl.findall("didl:container", NS):
            folders.append({"id": c.get("id", ""), "title": c.findtext("dc:title", default="", namespaces=NS),
                            "count": int(c.get("childCount") or 0),
                            "art": c.findtext("upnp:albumArtURI", default="", namespaces=NS)})
        for it in didl.findall("didl:item", NS):
            res = None
            for r in it.findall("didl:res", NS):
                parts = r.get("protocolInfo", "").split(":")    # http-get:*:audio/mpeg:...
                if len(parts) > 2 and parts[2].startswith("audio/"):
                    res = r
                    break
            if res is None or not (res.text or "").strip():
                continue     # a picture or a video: not for a music player
            songs.append({
                "title": it.findtext("dc:title", default="", namespaces=NS),
                "artist": (it.findtext("upnp:artist", default="", namespaces=NS)
                           or it.findtext("dc:creator", default="", namespaces=NS)),
                "album": it.findtext("upnp:album", default="", namespaces=NS),
                "art": it.findtext("upnp:albumArtURI", default="", namespaces=NS),
                "uri": res.text.strip(), "length": seconds(res.get("duration", "")),
                "track": int(it.findtext("upnp:originalTrackNumber", default="0", namespaces=NS) or 0),
                "kind": "song"})
        if returned <= 0:
            break
        start += returned
    return folders, songs


class Network(QObject):
    """The media servers and the folder that is open on one of them."""
    changed = Signal()
    failed = Signal(str)

    def __init__(self):
        super().__init__()
        self._servers = []
        self._searching = False
        self._server = None      # the open server
        self._path = []          # [{id, title}] from the top
        self._folders = []
        self._songs = []
        self._loading = False
        self.search()

    @Slot()
    def search(self):
        if self._searching:
            return
        self._searching = True
        self.changed.emit()

        def work():
            servers = []
            for loc in discover():
                try:
                    s = describe(loc)
                except (OSError, ET.ParseError, ValueError):
                    s = None
                if s and not any(x["udn"] == s["udn"] for x in servers):
                    servers.append(s)
            servers.sort(key=lambda s: s["name"].lower())
            self._servers = servers
            self._searching = False
            self.changed.emit()
        threading.Thread(target=work, daemon=True).start()

    @Slot(str)
    def open(self, udn):
        """Opens a server at its top folder."""
        self._server = next((s for s in self._servers if s["udn"] == udn), None)
        self._path = [{"id": "0", "title": self._server["name"] if self._server else ""}]
        self._load()

    @Slot(str, str)
    def enter(self, object_id, title):
        self._path.append({"id": object_id, "title": title})
        self._load()

    @Slot(int)
    def back(self, depth):
        """Back to a folder higher up: depth 0 is the top of the server."""
        if 0 <= depth < len(self._path) - 1:
            self._path = self._path[:depth + 1]
            self._load()

    def _load(self):
        if not self._server:
            return
        self._folders, self._songs = [], []
        self._loading = True
        self.changed.emit()
        server, path = self._server, list(self._path)

        def work():
            try:
                folders, songs = browse(server["control"], path[-1]["id"])
            except (OSError, ET.ParseError, ValueError):
                folders, songs = [], []
                self.failed.emit(_("%1 does not answer.").replace("%1", server["name"]))
            if path == self._path:      # still the folder that is open
                self._folders, self._songs = folders, songs
            self._loading = False
            self.changed.emit()
        threading.Thread(target=work, daemon=True).start()

    servers = Property("QVariantList", lambda self: self._servers, notify=changed)
    searching = Property(bool, lambda self: self._searching, notify=changed)
    server = Property(str, lambda self: self._server["udn"] if self._server else "", notify=changed)
    path = Property("QVariantList", lambda self: self._path, notify=changed)
    folders = Property("QVariantList", lambda self: self._folders, notify=changed)
    songs = Property("QVariantList", lambda self: self._songs, notify=changed)
    loading = Property(bool, lambda self: self._loading, notify=changed)
