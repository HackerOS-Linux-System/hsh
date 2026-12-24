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
