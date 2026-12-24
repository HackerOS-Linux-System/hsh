# hsh 0.5.0

Shell dla HackerOS napisany w H# (edition 2027). Procesy, potoki i przekierowania
obsługuje sam (`fork`/`execvp`/`pipe`), bez `sh -c` dla wpisywanych poleceń.

## Budowanie

Katalogi `hsh-main` i `hprompt-main` muszą leżeć obok siebie (`Bit.hk` wskazuje `../hprompt-main`).

```sh
h# compile source-code/main.h# -o build/hsh --release
tests/run.sh build/hsh                # testy różnicowe z bashem
python3 tests/pty_test.py build/hsh   # tryb interaktywny na pty
python3 tests/pty_extra.py build/hsh  # vi, undo, git w tle, historia (wymaga git)
./install.sh                          # binarka do ~/.local/bin + reguły uzupełniania
```

## Użycie

`hsh` · `hsh -c 'polecenie' [nazwa args...]` · `hsh skrypt.sh args...` · `hsh -e -u -x --restricted`

## Moduły (`source-code/`)

| Plik | Zawartość |
|---|---|
| `main.h#` | start, pętla interaktywna |
| `sys.h#` | C interop z libc |
| `lex.h#`, `parse.h#` | lekser i parser |
| `expand.h#`, `arith.h#` | rozwijanie słów, arytmetyka |
| `cond.h#` | `[[ ]]` |
| `run.h#` | wykonanie, potoki, przekierowania, job control, trapy |
| `builtins.h#` | polecenia wbudowane |
| `state.h#` | zmienne, aliasy, funkcje, zadania |
| `complete.h#` | uzupełnianie Tab (reguły w `completions/`) |
| `history.h#`, `git_info.h#` | jeden plik historii; `git status` w tle |
| `config`, `security`, `prompt`, `theme`, `git_info`, `settings`, `docs`, `smarthints`, `util` | jak dotąd, zmigrowane |

## Historia, prompt, uzupełnianie

- Historia: `~/.hsh_history`, każde polecenie dopisywane pod blokadą. Stary `.hsh_history.rich`
  jest przenoszony automatycznie (kopie zostają jako `*.bak`). Terminal widzi wpisy innych
  po ponownym uruchomieniu; polecenie `history` czyta plik na bieżąco.
- Git: prompt czeka do 120 ms, potem dorysowuje wynik; po 5 s `git` jest przerywany.
- Uzupełnianie: `completions/README.md`. Bez zainstalowanych reguł Tab podpowiada komendy i pliki.
- Tryb vi: `set -o vi` albo `edit_mode = "vi"` w sekcji `[shell]` pliku `~/.hshrc`.

## Czego jeszcze nie ma

- `$'...'`, `<(...)`, `${!ref}`, `${v^^}`, `mapfile`, `declare -p`, `printf -v`, `select`, extglob
- `set -o` poza `pipefail`, `errexit`, `nounset`, `xtrace`, `vi`, `emacs`
- `trap` obsługuje tylko `EXIT`, `INT`, `TERM`, `HUP`
- `set -e` i `IFS` pokrywają typowe przypadki, nie wszystkie subtelności POSIX
- `--restricted` to ochrona przed pomyłkami, nie sandbox

Testowane dla HackerOS.
