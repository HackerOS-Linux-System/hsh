# Reguły uzupełniania

Plik o nazwie polecenia w `~/.config/hsh/completions/` (albo `$HSH_COMPLETIONS`, `/usr/share/hsh/completions/`).

```
# komentarz
checkout<TAB>opis          propozycja z opisem (TAB albo dwie spacje)
-v<TAB>opis                opcja: widoczna po wpisaniu `-`
!polecenie                 każda linia wyniku to propozycja

[checkout switch]          sekcja dla argumentów po tych podpoleceniach
!git branch --format="%(refname:short)"
```

Linie `!` są wykonywane przy naciśnięciu Tab, więc instaluj tylko pliki, którym ufasz.

## Wbudowane w binarkę

`apt`, `systemctl`, `podman`, `flatpak`, `hpm`, `hacker`, `hsh-store`, `bit`, `git`, `h#`, `help`,
`kill` i `set` działają bez instalowania czegokolwiek. Plik o tej samej nazwie w jednym z katalogów
powyżej ma pierwszeństwo. Po zmianie plików tutaj: `python3 -I scripts/gen.py` (robi to też `scripts/build.sh`).
