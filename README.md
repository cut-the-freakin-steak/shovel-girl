# shovel girl

little wario land 4/pizza tower inspired game.

## credits

- i, [cut_the_freakin_steak](https://codeberg.org/cut-the-freakin-steak), will do all of the programming, technical decisions, andsome of the ideas.
- my wonderful friend [chinby](https://github.com/Chinby-art) will have most of the ideas, and will be in charge of the art and art direction.
- my other great friend eli (100the1st on many platforms) helped with the concept art for the game.

## building from source

### prerequisites

for simple debug builds, you'll need:

- the odin compiler

otherwise, if you want to use the bundler (release builds), you'll need:

- the odin compiler (obviously)
- imagemagick

-- WINDOWS ONLY --

- the visual studio sdk or something?? idk i'm not a windows dev, please correct this if needed, it's just for the resource embedding, and odin may do it by default, that's what im confused about. have it just in case, smile.

-- MAC ONLY --

- codesign
- iconutil
- xcode cli tools (the above two should come from this one i think, i didn't test :p)

### building

clone the repository:
`git clone --recurse-submodules ssh://git@codeberg.org/cut-the-freakin-steak/shovel-girl.git`

if you want to just make a debug build:
`just run <args>`

if you want to bundle for a release build:
`just bundle <args>`

for more info on the bundler, check out odin-bundler/README.md.

## ai disclosure

this project will not use ai for any art, ideas, or code.
it may be used for sparse debugging sessions, as a last resort.

_**~ made with <3 in odin and raylib ~**_
