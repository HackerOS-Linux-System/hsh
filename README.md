# hsh

Shell dla HackerOS napisany w H# (edition 2027). Procesy, potoki i przekierowania
obsługuje sam (`fork`/`execvp`/`pipe`), bez `sh -c` dla wpisywanych poleceń.

## Budowanie

```sh
scripts/build.sh                                       # assets.h# + bit build --release
python3 tests/features.py cache/build/release/hsh      # flagi, .hk, historia, z, wtyczki
wren tests/run.wren cache/build/release/hsh            # testy różnicowe z bashem
```

Potrzebne: `bit`, `h#`, `python3`.

Do pobierania wtyczek potrzebny jest `git`. `zsh` nie musi być zainstalowany: `scripts/build.sh` dokleja
`runtime/zsh-<arch>.tar.gz` (brakujący buduje `scripts/build-zsh.sh`).

## Użycie

```
hsh [-l] [-i] [-s] [-e] [-u] [-x] [-f] [-o NAZWA] [--norc] [--noprofile] [--rcfile PLIK] [--restricted]
hsh -c 'polecenie' [nazwa args...]
hsh skrypt.sh args...
hsh -n skrypt.sh
```

Powłoka logowania (`-l`, `--login` albo `-hsh` w `argv[0]`) czyta `/etc/profile`, a potem
`~/.hsh_profile` lub, gdy go nie ma, `~/.profile`. Tryb interaktywny (i `-ic`) czyta
`/etc/hsh/hshrc`, a potem `~/.hshrc`.

## ~/.hshrc (format .hk)

To plik konfiguracyjny, nie skrypt ([opis formatu](https://hackeros-linux-system.github.io/HackerOS-Website/tools-docs/hk.html)).
Komentarz to cała linia od `!` — wykrzyknik po wartości jest częścią wartości.

```
[shell]
-> theme => hacker
-> edit_mode => emacs
-> autocd => true
-> history_ignore_space => true
-> audit_log => true
-> source => ["~/moje.sh"]

[aliases]
-> ll => ls -lah --color=auto

[scripts]
-> script1 => apt update
-> upgrade => ["sudo apt update", "sudo apt upgrade $@"]

[env]
-> EDITOR => nvim

[path]
-> prepend => ["~/.local/bin"]

[hooks]
-> chpwd => ls

[prompt]
-> format => {time} {green}{user}{reset} {dir}{git}{status} {char}
```

| Sekcja | Klucze |
|---|---|
| `[shell]` | `theme`, `edit_mode`, `history_limit`, `errexit`, `xtrace`, `nounset`, `autocd`, `history_ignore_space`, `audit_log`, `plugins`, `source` |
| `[scripts]` | każdy klucz staje się poleceniem; lista = kolejne linie; argumenty w `$1`, `$@` |
| `[hooks]` | `precmd`, `preexec` (`$1` = wpisana linia), `chpwd`; można też zdefiniować funkcje o tych nazwach |
| `[prompt]` | `format`: `{time} {date}` `{user} {host}` `{dir} {basename}` `{git} {status} {duration} {jobs} {depth} {venv}` `{symbol} {char} {nl}` i kolory `{red} {green} {yellow} {blue} {magenta} {cyan} {white} {gray} {bold} {reset}` |
| `[safety]` | `confirm_dangerous`, `deny_commands` |
| `[completion]` | `max_completions` |

Stary plik w formacie INI jest przepisywany automatycznie (kopia: `~/.hshrc.ini.bak`).
Przykład ustawień systemowych dla HackerOS: `etc/hshrc` i `etc/hackeros.hsh`
(oba do `/etc/hsh/`).

## Polecenia hsh

| Polecenie | Działanie |
|---|---|
| `hsh-settings` | ekran ustawień, zapisuje do `~/.hshrc` |
| `hsh-theme [NAZWA]` | wbudowane motywy promptu |
| `hsh-store` | wtyczki i motywy zsh (opis niżej) |
| `hsh-reload` | wczytuje konfigurację od nowa |
| `hsh-scripts` | lista skrótów z `[scripts]` |
| `hsh-hook precmd\|preexec\|chpwd 'kod'` | dodaje hook |
| `hsh-audit`, `hsh-version` | dziennik audytu, wersja |
| `z słowo...`, `z -l` | skok do często odwiedzanego katalogu |

`hsh-zsh` to polecenie wewnętrzne, którym wtyczki wywołują swoje funkcje.

## hsh-store

Indeksem jest [awesome-zsh-plugins](https://github.com/unixorn/awesome-zsh-plugins); wszystko trafia do
`~/.hackeros/hsh/plugins/`. Samo `hsh-store` otwiera pełnoekranowy menedżer:

`↑↓` wybór, `←→` zakładki, `/` szukanie, `enter` instaluj / włącz / wyłącz, `t` motyw,
`d` usuń, `u` aktualizuj, `r` odśwież indeks, `q` wyjście.

```
hsh-store refresh | search SŁOWO | info NAZWA | list
hsh-store install NAZWA|URL [plugin|theme]
hsh-store remove|enable|disable|update NAZWA
hsh-store theme NAZWA|off
```

**Wtyczka to obcy kod** uruchamiany przy każdym starcie powłoki. Indeks jest listą z internetu
i nikt go tu nie sprawdza, więc instaluj tylko to, czemu ufasz.

### Co działa, a co nie

hsh ma własny, statyczny zsh doklejony do binarki (`scripts/build.sh`); zsh w systemie nie jest potrzebny.
Przy pierwszym użyciu rozpakowuje się do `~/.hackeros/hsh/runtime/` (potrzebne `tail`, `head`, `tar`, `gzip`).
Gdy włączona jest wtyczka, motyw lub uzupełnienie, ten zsh edytuje linię, a polecenia wykonuje hsh.
`[shell] -> editor => hsh` wraca do edytora hsh, `zsh` wymusza silnik.

| Element | Stan |
|---|---|
| `zsh-autosuggestions`, `zsh-syntax-highlighting` | sprawdzone w terminalu |
| aliasy, zmienne, `PATH`, funkcje wtyczek | działają; każde wywołanie funkcji uruchamia osobny `zsh` |
| motywy i uzupełnienia zsh w silniku | zaimplementowane, **jeszcze nieprzetestowane** |
| inne widgety ZLE (`fzf-tab`, powerlevel10k…) | **nieprzetestowane** |
| frameworki (oh-my-zsh jako całość, zinit, prezto) | tylko pobierane |

Samo `bit build` daje binarkę bez silnika (używa wtedy systemowego `zsh`, jeśli jest).

## Historia i sekrety

- `~/.hsh_history` i `~/.hsh-audit.log` są czytelne tylko dla właściciela.
- Linia zaczynająca się od spacji nie trafia do historii ani do logu.
- Hasła i tokeny w typowych zapisach (`--password=`, `TOKEN=`, `sshpass -p`, `curl -u`, adresy z hasłem,
  klucze GitHub/AWS/Slack, JWT) są zastępowane `[REDACTED]`. To filtr wzorców, nie gwarancja.
- `!!` i `!$` działają w dowolnym miejscu linii (np. `sudo !!`), poza apostrofami.

## Moduły (`source-code/`)

| Plik | Zawartość |
|---|---|
| `main.h#` | start, pętla interaktywna |
| `sys.h#` | C interop z libc |
| `lex.h#`, `parse.h#` | lekser i parser |
| `check.h#` | analiza skryptu przed uruchomieniem |
| `diag.h#` | raporty błędów przez `nidus` |
| `expand.h#`, `arith.h#` | rozwijanie słów, arytmetyka |
| `cond.h#` | `[[ ]]` |
| `run.h#` | wykonanie, potoki, przekierowania, job control, trapy |
| `builtins.h#` | polecenia wbudowane |
| `textcmds.h#` | `test`/`[`, `echo`, `printf`, `read`, `mapfile` |
| `state.h#` | zmienne, aliasy, funkcje, zadania |
| `complete.h#` | uzupełnianie Tab (reguły w `completions/`) |
| `hk.h#`, `config.h#`, `startup.h#` | format .hk, konfiguracja, pliki startowe |
| `plugins.h#`, `plugins_ui.h#` | wtyczki zsh i ich menedżer; skrypty zsh w `zsh/` |
| `jumpdir.h#` | `z` |
| `assets.h#` | generowany przez `scripts/gen.py` |
| `execute`, `helper`, `jobs`, `path_cache`, `vars` | stary kod, nieimportowany |
| `history.h#`, `git_info.h#` | jeden plik historii; `git status` w tle |
| `config`, `security`, `prompt`, `theme`, `git_info`, `settings`, `docs`, `smarthints`, `util` | jak dotąd, zmigrowane |

## Analiza i błędy

Skrypt (plik, `-c`, stdin, `source`) jest najpierw w całości analizowany: składnia oraz wnętrza
`$(...)` i backticków. Przy błędzie nic się nie wykonuje (kod 2). `hsh -n` tylko analizuje
i dodatkowo ostrzega o `break`/`continue` poza pętlą.

Błędy składni i wykonania pokazuje `nidus`: plik, linia, podkreślone miejsce i podpowiedź.
W trybie interaktywnym błędy wykonania zostają jednoliniowe. `HSH_DIAG=plain` przywraca krótkie
komunikaty wszędzie, `NIDUS_STYLE` wybiera styl, `NO_COLOR` wyłącza kolory.

## MOTD

Powłoka interaktywna (na terminalu) uruchamia na starcie `/usr/libexec/hackeros-motd`, jeśli plik istnieje.

## Historia, prompt, uzupełnianie

- Plik historii: `~/.hsh_history`, każde polecenie dopisywane pod blokadą. Stary `.hsh_history.rich`
  jest przenoszony automatycznie (kopie zostają jako `*.bak`). Terminal widzi wpisy innych
  po ponownym uruchomieniu; polecenie `history` czyta plik na bieżąco.
- Git: prompt czeka do 120 ms, potem dorysowuje wynik; po 5 s `git` jest przerywany.
- Uzupełnianie: `completions/README.md`. Bez zainstalowanych reguł Tab podpowiada komendy i pliki.
- Tryb vi: `set -o vi` albo `-> edit_mode => vi` w sekcji `[shell]` pliku `~/.hshrc`.

## Błędy wewnętrzne

Panika (np. indeks poza tablicą) przerywa tylko bieżące polecenie: w trybie interaktywnym
shell działa dalej, skrypt kończy się kodem 70 (wykonuje się jeszcze `trap EXIT`).
Nie chroni to przed przepełnieniem stosu ani awarią wewnątrz kodu C.

## Czego jeszcze nie ma

- extglob: wzorzec z `/` wewnątrz grupy nie działa przy globowaniu plików
- `shopt` obsługuje `extglob` (zawsze włączony), `nullglob`, `failglob` i `globstar`
- `trap` nie obsługuje `RETURN`
- `declare -f` pokazuje źródło funkcji w oryginalnym zapisie, nie przeformatowane jak w bashu
- `set -e` i `IFS` pokrywają typowe przypadki, nie wszystkie subtelności POSIX
- brak trybu `--posix` (opcja jest przyjmowana i ignorowana); hsh nie zastępuje `/bin/sh`
- `--restricted` to ochrona przed pomyłkami, nie sandbox
- runtime H# 1.1 nie zwalnia napisów, więc pamięć długich pętli i sesji rośnie

Testowane dla HackerOS.
