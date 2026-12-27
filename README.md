# hsh v0.6

Shell dla HackerOS napisany w H# (edition 2027). Procesy, potoki i przekierowania
obsługuje sam (`fork`/`execvp`/`pipe`), bez `sh -c` dla wpisywanych poleceń.

## Budowanie

`Bit.hk` pobiera `hprompt` z indeksu, `tui` bierze z `vendor/tui`, a `nidus` z `vendor/nidus` (kopie zmigrowane do edycji 2027).

```sh
bit build --release
bash tests/run.wren cache/build/release/hsh            # testy różnicowe z bashem
python3 tests/pty_test.wren cache/build/release/hsh    # tryb interaktywny na pty
```

## Użycie

`hsh` · `hsh -c 'polecenie' [nazwa args...]` · `hsh skrypt.sh args...` · `hsh -n skrypt.sh` (tylko analiza) · `hsh -e -u -x --restricted`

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

- Historia: `~/.hsh_history`, każde polecenie dopisywane pod blokadą. Stary `.hsh_history.rich`
  jest przenoszony automatycznie (kopie zostają jako `*.bak`). Terminal widzi wpisy innych
  po ponownym uruchomieniu; polecenie `history` czyta plik na bieżąco.
- Git: prompt czeka do 120 ms, potem dorysowuje wynik; po 5 s `git` jest przerywany.
- Uzupełnianie: `completions/README.md`. Bez zainstalowanych reguł Tab podpowiada komendy i pliki.
- Tryb vi: `set -o vi` albo `edit_mode = "vi"` w sekcji `[shell]` pliku `~/.hshrc`.

## Ustawienia

`settings` otwiera ekran (biblioteka `tui`): motyw z podglądem, tryb emacs/vi, potwierdzanie
groźnych poleceń. `enter` zapisuje do `~/.hshrc`, `esc` anuluje.

## Błędy wewnętrzne

Panika (np. indeks poza tablicą) przerywa tylko bieżące polecenie: w trybie interaktywnym
shell działa dalej, skrypt kończy się kodem 70 (wykonuje się jeszcze `trap EXIT`).
Nie chroni to przed przepełnieniem stosu ani awarią wewnątrz kodu C.

## Czego jeszcze nie ma

- `declare -f` (jest `-F`), `declare -i`, `${!prefix*}`
- extglob: wzorzec z `/` wewnątrz grupy nie działa przy globowaniu plików
- `shopt` obsługuje tylko `extglob` (zawsze włączony), `nullglob` i `failglob`
- `trap` nie obsługuje `DEBUG` i `RETURN`
- `set -e` i `IFS` pokrywają typowe przypadki, nie wszystkie subtelności POSIX
- `--restricted` to ochrona przed pomyłkami, nie sandbox
- runtime H# 1.1 nie zwalnia napisów, więc pamięć bardzo długich pętli powoli rośnie

Testowane dla HackerOS.
