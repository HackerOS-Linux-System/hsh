#!/usr/bin/env wren
// Wbudowuje pliki `completions/` i `zsh/` w binarkę: tworzy source-code/assets.h#.
import "os" for Process
import "std/fs" for Fs
import "std/path" for Path

var root = Path.dirname(Path.dirname(Path.resolve(Process.allArguments[1])))

// literał H#: klamry są interpolacją, więc też je podwajamy
var lit = Fn.new {|text|
  var out = text.replace("\\", "\\\\").replace("\"", "\\\"")
  out = out.replace("{", "{{").replace("}", "}}")
  return "\"" + out.replace("\t", "\\t").replace("\n", "\\n") + "\""
}

var code = ["using: 2027", ";; WYGENEROWANE przez scripts/gen.wren - nie edytować ręcznie", ""]
code.add("pub fn completion(cmd: string) -> string is")
for (name in Fs.list(Path.join(root, "completions"))) {
  if (name != "README.md") {
    var text = Fs.read(Path.join(root, "completions/" + name))
    code.add("    if cmd == \"%(name)\" is return %(lit.call(text)) end")
  }
}
code = code + ["    return \"\"", "end", "", "pub fn zsh_script(name: string) -> string is"]
for (name in Fs.list(Path.join(root, "zsh"))) {
  if (name.endsWith(".zsh")) {
    var text = Fs.read(Path.join(root, "zsh/" + name))
    code.add("    if name == \"%(name[0...-4])\" is return %(lit.call(text)) end")
  }
}
code = code + ["    return \"\"", "end", ""]
Fs.write(Path.join(root, "source-code/assets.h#"), code.join("\n"))
