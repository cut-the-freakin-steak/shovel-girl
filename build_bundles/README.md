# bundle builder

;alsdjgkasdjfsdhnb;psad

## required programs

- imagemagick
- libicns (for png2icns)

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

remember, you must **manually** put your .icns next to your Info.plist, and your .png next to your app.desktop.

have a good day.
