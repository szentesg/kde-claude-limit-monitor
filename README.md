# Claude Usage – KDE Plasma 6 panel widget

**English** | [Magyar](#magyar)

Shows how much of your Claude subscription's **5-hour** and **weekly** limits you have used,
right in the panel (`5h 42% · wk 18%`), with small colour-coded bars. Click it for a detailed
view of every limit window, including the weekly Opus/Sonnet limits if your account has them,
and when each one resets.

![The widget on the panel with the detailed view open (Hungarian interface)](docs/screenshot.png)

The interface is available in English and Hungarian, following your system language.

This is an unofficial community project, not affiliated with or endorsed by Anthropic.
Using GNOME? See [gnome-claude-limit-monitor](https://github.com/szentesg/gnome-claude-limit-monitor).

> **Before you use it:** this project reads the login token of your Claude subscription from Claude
> Code. Anthropic's [terms on credential use](https://code.claude.com/docs/en/legal-and-compliance)
> say subscription logins are meant for Claude Code and Anthropic's own apps, and restrict their use
> by third-party developers. They do not mention local, read-only tools like this one, so it is
> unclear whether it is allowed, and Anthropic may enforce its terms without notice. Use it at your
> own risk.

## Requirements

- KDE Plasma 6
- `python3` (standard library only)
- Claude Code, logged in with a **subscription account** (`claude` → `/login`), so that
  `~/.claude/.credentials.json` exists. API key logins do not work.

## Installation

```sh
git clone https://github.com/szentesg/kde-claude-limit-monitor.git
cd kde-claude-limit-monitor
./install.sh
```

Then right-click the panel → *Add Widgets…* → **Claude Usage**
(**Claude limitek** on a Hungarian system).

**Updating:** run `git pull` and `./install.sh` again, then restart the shell:

```sh
systemctl --user restart plasma-plasmashell
```

**Uninstalling:**

```sh
kpackagetool6 -t Plasma/Applet -r hu.procoder.claudeusage
```

**Trying it without a panel** (needs the `plasma-sdk` package): `plasmoidviewer -a package`

## Usage

- **Left click**: detailed view
- **Middle click**: refresh now
- **Right click**: refresh, open the usage page on claude.ai, or configure the widget

| Setting | Default |
| --- | --- |
| Refresh interval | 5 minutes |
| Show the weekly limit on the panel | on |
| Mini bars below the numbers | on |
| Yellow from | 75% |
| Red from | 90% |

## How it works

`package/contents/code/fetch_usage.py` reads Claude Code's OAuth access token and queries
`https://api.anthropic.com/api/oauth/usage`, the same endpoint Claude Code's `/usage` command
uses. The last successful response is saved to `~/.cache/claude-usage-plasmoid/usage.json`; if a
request fails, the widget shows that data dimmed.

### Privacy and your token

- The token is **only read**. The widget never refreshes it or writes it back, so it does not
  interfere with Claude Code's own token renewal.
- The token is sent only to the Anthropic endpoint above, and is not saved in the cache.
- The widget collects no telemetry.

## Troubleshooting

- **The token has expired** (after a few hours without using Claude Code): start `claude` once and
  it will renew the token.
- **HTTP 429**: requests are too frequent, so increase the refresh interval.
- **Anything else**: run the script by hand from the repository folder and check the `error` field:

  ```sh
  python3 package/contents/code/fetch_usage.py | python3 -m json.tool
  ```

The endpoint is internal and undocumented. If Anthropic changes it, the widget may show an error
until it is updated.

## Contributing

Bug reports and pull requests are welcome on
[GitHub](https://github.com/szentesg/kde-claude-limit-monitor). Translations are
especially useful: copy `po/hu.po` to `po/<language>.po`, translate it, then run
`./po/build.sh` (needs `gettext`) and commit the generated `.mo` file too.

## License

Free to use, modify and share under the [MIT License](LICENSE).

---

# Magyar

[English](#claude-usage--kde-plasma-6-panel-widget) | **Magyar**

A panelen kiírja a Claude előfizetés **5 órás** és **heti** limitjének kihasználtságát
(`5ó 42% · hét 18%`), színes mini sávval. Kattintásra részletes nézet nyílik az összes
ablakkal (Opus/Sonnet heti limit is, ha a fiókodnál van), a visszaállás idejével.

![A widget a panelen, megnyitott részletes nézettel](docs/screenshot.png)

A felület angol és magyar nyelvű, a rendszer nyelvét követi.

Nem hivatalos, közösségi projekt, nem áll kapcsolatban az Anthropickal.
GNOME-ot használsz? Nézd meg ezt: [gnome-claude-limit-monitor](https://github.com/szentesg/gnome-claude-limit-monitor).

> **Használat előtt:** ez a projekt a Claude-előfizetésed belépési tokenjét olvassa ki a Claude
> Code-ból. Az Anthropic [erre vonatkozó szabályai](https://code.claude.com/docs/en/legal-and-compliance)
> szerint az előfizetéses belépés a Claude Code-hoz és az Anthropic saját alkalmazásaihoz való, és
> korlátozzák, hogy külső fejlesztők használják. Az ilyen helyi, csak olvasó eszközöket nem említik,
> ezért nem egyértelmű, hogy szabad-e, és az Anthropic előzetes értesítés nélkül is felléphet.
> Csak saját felelősségre használd.

## Előfeltételek

- KDE Plasma 6
- `python3` (csak a standard könyvtár kell)
- Claude Code, **előfizetéses fiókkal** belépve (`claude` → `/login`), hogy legyen
  `~/.claude/.credentials.json`. API-kulcsos belépéssel nem működik.

## Telepítés

```sh
git clone https://github.com/szentesg/kde-claude-limit-monitor.git
cd kde-claude-limit-monitor
./install.sh
```

Utána: jobb klikk a panelen → *Widgetek hozzáadása…* → **Claude limitek**
(nem magyar rendszeren **Claude Usage**).

**Frissítés:** `git pull`, majd újra `./install.sh`, végül a plasmashell újraindítása:

```sh
systemctl --user restart plasma-plasmashell
```

**Eltávolítás:**

```sh
kpackagetool6 -t Plasma/Applet -r hu.procoder.claudeusage
```

**Kipróbálás panel nélkül** (a `plasma-sdk` csomag kell hozzá): `plasmoidviewer -a package`

## Használat

- **Bal klikk**: részletes nézet
- **Középső klikk**: azonnali frissítés
- **Jobb klikk**: frissítés, a claude.ai használati oldala, beállítások

| Beállítás | Alapérték |
| --- | --- |
| Frissítési időköz | 5 perc |
| Heti limit a panelen | be |
| Mini sávok a számok alatt | be |
| Sárga ettől | 75% |
| Piros ettől | 90% |

## Hogyan működik

A `package/contents/code/fetch_usage.py` beolvassa a Claude Code OAuth access tokenjét, és lekéri
a `https://api.anthropic.com/api/oauth/usage` végpontot (ugyanezt használja a Claude Code
`/usage` parancsa). Az utolsó sikeres választ a `~/.cache/claude-usage-plasmoid/usage.json`-ba
menti, hiba esetén azt mutatja halványítva.

### Adatvédelem és a token

- A tokent **csak olvassa**: nem frissíti és nem írja vissza, így nem akad össze a Claude Code
  saját token-megújításával.
- A tokent csak a fenti Anthropic-végpontnak küldi el, a cache-be nem menti.
- A widget nem gyűjt telemetriát.

## Hibaelhárítás

- **Lejárt a token** (néhány óra használaton kívül): indítsd el egyszer a `claude`-ot, az megújítja.
- **HTTP 429**: túl sűrű a lekérdezés, növeld a frissítési időközt.
- **Bármi más**: futtasd kézzel a szkriptet a repó mappájából, és nézd meg az `error` mezőt:

  ```sh
  python3 package/contents/code/fetch_usage.py | python3 -m json.tool
  ```

A végpont belső és nem dokumentált. Ha az Anthropic megváltoztatja, a widget hibát jelezhet, amíg
nem frissül.

## Közreműködés

Hibajelentést és pull requestet szívesen fogadok a
[GitHubon](https://github.com/szentesg/kde-claude-limit-monitor). Új fordítás különösen
hasznos: másold a `po/hu.po` fájlt `po/<nyelv>.po` néven, fordítsd le, majd futtasd a
`./po/build.sh`-t (`gettext` kell hozzá), és a létrejött `.mo` fájlt is commitold.

## Licenc

Az [MIT licenc](LICENSE) alapján szabadon használható, módosítható és terjeszthető.
