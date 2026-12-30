#!/usr/bin/env python3
"""Wbudowuje pliki `completions/` i `zsh/` w binarkę: tworzy source-code/assets.h#."""
import pathlib

root = pathlib.Path(__file__).resolve().parent.parent


def lit(text):
    out = text.replace("\\", "\\\\").replace('"', '\\"')
    out = out.replace("{", "{{").replace("}", "}}")
    return '"' + out.replace("\t", "\\t").replace("\n", "\\n") + '"'


code = ["using: 2027", ";; WYGENEROWANE przez scripts/gen.py - nie edytować ręcznie", ""]
code.append("pub fn completion(cmd: string) -> string is")
for f in sorted((root / "completions").iterdir()):
    if f.name != "README.md":
        code.append(f'    if cmd == "{f.name}" is return {lit(f.read_text())} end')
code += ['    return ""', "end", "", "pub fn zsh_script(name: string) -> string is"]
for f in sorted((root / "zsh").glob("*.zsh")):
    code.append(f'    if name == "{f.stem}" is return {lit(f.read_text())} end')
code += ['    return ""', "end", ""]
(root / "source-code" / "assets.h#").write_text("\n".join(code))
