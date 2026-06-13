set shell := ["cmd.exe", "/c"]

default:
    just --list
install:
    rokit install
    pesde install
sourcemap:
    rojo sourcemap default.project.json -o sourcemap.json
serve:
    rojo serve
