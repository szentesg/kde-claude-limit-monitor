#!/usr/bin/env python3
"""
Claude előfizetéses limitek lekérése a Claude Code OAuth tokenjével.

A tokent csak olvassuk a ~/.claude/.credentials.json-ból (nem frissítjük,
nem írjuk vissza) – a megújítást a Claude Code maga intézi, amikor fut.

Kimenet: mindig egyetlen JSON objektum a stdout-on, exit code 0:
  {"ok": true,  "data": {...}, "error": null,  "fetched_at": 1734630000.0}
  {"ok": false, "data": {...}|null, "error": "üzenet", "fetched_at": ...}
Hiba esetén a legutóbbi sikeres adatot adja vissza a cache-ből (ha van).
"""
import gettext
import json
import os
import sys
import time
import urllib.error
import urllib.request
from pathlib import Path

USAGE_URL = "https://api.anthropic.com/api/oauth/usage"
CONFIG_DIR = Path(os.environ.get("CLAUDE_CONFIG_DIR", str(Path.home() / ".claude")))
CRED_FILE = CONFIG_DIR / ".credentials.json"
CACHE_DIR = Path(os.environ.get("XDG_CACHE_HOME", str(Path.home() / ".cache"))) / "claude-usage-plasmoid"
CACHE_FILE = CACHE_DIR / "usage.json"


def ui_languages():
    """A beállított nyelvek sorrendben, az első angolig.

    A forrásszöveg angol, ahhoz nincs katalógus, így a gettext az "en_US:hu"
    listánál átugraná az angolt, és magyarul írna ki.
    """
    for var in ("LANGUAGE", "LC_ALL", "LC_MESSAGES", "LANG"):
        value = os.environ.get(var)
        if value:
            break
    else:
        return []
    langs = []
    for lang in value.split(":"):
        if lang.replace("-", "_").split("_")[0].split(".")[0].lower() in ("en", "c", "posix"):
            break
        if lang:
            langs.append(lang)
    return langs


# Ugyanaz a fordítási katalógus, mint a QML-é; ha nincs a nyelvhez, angol marad
_ = gettext.translation(
    "plasma_applet_hu.procoder.claudeusage",
    localedir=Path(__file__).resolve().parent.parent / "locale",
    languages=ui_languages(),
    fallback=True,
).gettext


class NoRedirect(urllib.request.HTTPRedirectHandler):
    """Az urllib átirányításkor az Authorization fejlécet is továbbküldené."""

    def redirect_request(self, *args, **kwargs):
        return None


def emit(ok, data=None, error=None, fetched_at=None):
    print(json.dumps({"ok": ok, "data": data, "error": error, "fetched_at": fetched_at}))
    sys.exit(0)


def load_cache():
    try:
        cached = json.loads(CACHE_FILE.read_text())
        return cached.get("data"), cached.get("fetched_at")
    except (OSError, ValueError):
        return None, None


def save_cache(data, ts):
    try:
        CACHE_DIR.mkdir(mode=0o700, parents=True, exist_ok=True)
        tmp = CACHE_FILE.with_suffix(".tmp")
        tmp.unlink(missing_ok=True)
        # Csak a felhasználó olvashatja
        fd = os.open(tmp, os.O_WRONLY | os.O_CREAT | os.O_EXCL, 0o600)
        with os.fdopen(fd, "w") as f:
            json.dump({"data": data, "fetched_at": ts}, f)
        os.replace(tmp, CACHE_FILE)
    except OSError:
        pass


def fail(message):
    data, ts = load_cache()
    emit(False, data, message, ts)


def read_token():
    try:
        creds = json.loads(CRED_FILE.read_text())
    except FileNotFoundError:
        fail(_("{path} not found – log in to Claude Code (claude → /login).").format(path=CRED_FILE))
    except (OSError, ValueError) as exc:
        fail(_("Cannot read the credentials file: {error}").format(error=exc))

    token = (creds.get("claudeAiOauth") or {}).get("accessToken")
    if not token:
        fail(_("No claude.ai OAuth token – log in to Claude Code with a subscription account, not an API key."))
    return token


def main():
    token = read_token()
    req = urllib.request.Request(
        USAGE_URL,
        headers={
            "Authorization": f"Bearer {token}",
            "anthropic-beta": "oauth-2025-04-20",
            "Accept": "application/json",
            "User-Agent": "claude-usage-plasmoid/1.0",
        },
    )
    try:
        with urllib.request.build_opener(NoRedirect).open(req, timeout=15) as resp:
            data = json.loads(resp.read().decode("utf-8"))
    except urllib.error.HTTPError as exc:
        if exc.code == 401:
            fail(_("The token has expired or is invalid – start claude once to renew it."))
        if exc.code == 429:
            fail(_("Too many requests (HTTP 429) – increase the refresh interval."))
        fail(_("The request failed with HTTP {code}.").format(code=exc.code))
    except (urllib.error.URLError, TimeoutError, OSError) as exc:
        fail(_("Network error: {error}").format(error=getattr(exc, "reason", exc)))
    except ValueError:
        fail(_("The server response is not JSON."))

    if not isinstance(data, dict):
        fail(_("Unexpected response format."))

    ts = time.time()
    save_cache(data, ts)
    emit(True, data, None, ts)


if __name__ == "__main__":
    main()
