# shovel girl

## about

a little wario land 4/pizza tower inspired game. it will feature a similar atmosphere and premise to portal 2, run-down overgrown lab type of stuff, y'know.

it's not much for now, but development on the player character and making her feel nice to control comes first!

CONTROLS:

- left arrow ~ move left
- right arrow ~ move right
- shift ~ hold to run
- z ~ (TO BE IMPLEMENTED) jump

## credits

- i, [cut_the_freakin_steak](https://codeberg.org/cut-the-freakin-steak), will do all of the programming, technical decisions, and some of the ideas, alongside music.
- my wonderful friend [chinby](https://github.com/Chinby-art) will have most of the ideas, and will be in charge of most concept art and art direction.
- my amazing friend [luna (aka millow)](https://www.youtube.com/channel/UCkJXDIKEHeUz-dlINq9z8hA) will be drawing the sprite art in the game, including characters, objects, and backgrounds.
- my other great friend eli (100the1st on many platforms) helped with some of the concept art for the game.

## troubleshooting

### windows

it's not a virus pleeeease trust me pleeease i cannot afford a codesign im sorrryyy :c

just open anyway when windows defender prompts you, it's ok you can trust me :3

### macos

uuughh this again. alright, i promise you this game is NOT, and i repeat, NOT a virus. got it? alright, here's how you fix me not having money to buy a codesign:

1. try to open the .app
2. fail because macos tells you that it could not verify that shovel_girl "is free of malware that may harm your Mac or compromise your privacy."
3. press "done"
4. go to your mac's system settings
5. on the sidebar on the left, go to "privacy & security"
6. scroll all the way down
7. under the "security" header, you should see "{app name} was blocked to protect your mac."
8. click "open anyway"
9. on the popup, click "open anyway" (again)
10. put in your fingerprint or password or something
11. kabooooom you're good :thumbs_up:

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
