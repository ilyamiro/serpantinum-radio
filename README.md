# World radio

Radio stations from all over the world, in the bar of [Serpantinum](https://github.com/ilyamiro/serpantinum).

- A dial like on an old radio: drag it, let go, and it settles on the nearest station
- The song that is playing, next to the station
- A globe to spin, and to zoom with the wheel: the country it stops on is where the stations come from
- Search, genres, and a heart for the stations you want to keep
- A shuffle button that takes you somewhere you have never been

![World radio](preview.png)

## Install

```sh
serpantinum plugin install serpantinum.radio
```

Add **World radio** to the bar and click it, or open it from the launcher. A middle click starts and stops the radio, and scrolling changes its volume.

It plays with `ffmpeg` and `pw-play`, which Serpantinum already installs. They run only while the radio is on.

## Commands

```sh
serpantinum plugin ipc serpantinum.radio toggle
serpantinum plugin ipc serpantinum.radio next
serpantinum plugin ipc serpantinum.radio previous
serpantinum plugin ipc serpantinum.radio surprise
serpantinum plugin ipc serpantinum.radio status
serpantinum plugin popup serpantinum.radio radio toggle
```

## Privacy

The stations come from [Radio Browser](https://www.radio-browser.info), a free list kept by its community. It sees what you search for. The logos in the list are loaded from the websites of the stations, and the sound from the station you play. Your favourites stay on your computer.

The map of the globe is made from [Natural Earth](https://www.naturalearthdata.com), which is in the public domain.

It asks for the permission to run programs, for the player, for internet access, for the stations, and for audio, to change the volume of the radio.
