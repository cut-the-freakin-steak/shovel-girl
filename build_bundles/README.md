# bundle builder

;alsdjgkasdjfsdhnb;psad

## required programs

- the odin compiler (obviously)
- imagemagick

-- WINDOWS ONLY --

- the visual studio sdk or something?? idk i'm not a windows dev, please correct this if needed, it's just for the resource embedding, and odin may do it by default, that's what im confused about. have it just in case, smile.

-- MAC ONLY --

- codesign
- iconutil
- xcode cli tools (the above two should come from this one i think, i didn't test :p)

both of these have to be on the path

## manifest spec

very simple:

```json
{
  "name": "app name",
  "executable": "executable_name",
  "id": "com.thing.app",
  "version": "0.1.0", // use "x.y.z"
  "authors": "app authors",
  "description": "app description",
  // according to the freedesktop category spec. the trailing semicolon (;) is required.
  "categories": "AppCategory1; AppCategory2; AppCategory3;",
  // only png and jpeg supported, 512x512 or 1024x1024 resolutions required
  "icon": "app_icon.png",
  "copyright": "Copyright (c) 2026 Your Name. Licensed under LICENSE.",
  // whether a terminal will be spawned when opening the app
  "terminal": false
}
```

[here's what can go into "categories"](https://specifications.freedesktop.org/menu/latest/category-registry.html)

## REMEMBER:

- you must **manually** put your .icns next to your Info.plist, and your .png next to your app.desktop.
- for now, windows and linux only have option to compile to x64, and mac will compile only to arm (this will be changed in the future if someone asks for support, i just don't _have_ to do it right now, so i won't)
- you **have** to put the thing you're building in ../src/, there may or may not be a way to customize this in the future
- -o:speed is applied by default, so don't pass it again
- _**RUN THIS PROGRAM FROM THE BASE DIRECTORY, WHERE build_bundles.odin IS**_

have a good day.
