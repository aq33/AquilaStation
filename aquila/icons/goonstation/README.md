# Sprite'y z Goonstation

Pliki w tym folderze pochodzą z Goonstation (https://github.com/goonstation/goonstation)
i są udostępniane na licencji Creative Commons Attribution-NonCommercial-ShareAlike 3.0 US
(https://creativecommons.org/licenses/by-nc-sa/3.0/us/), tak jak w oryginale.

- `salvager.dmi`: reklamator, teleporter ręczny, spawarka łukowa, gogle S.A.V., plecak złomiarza,
  terminal M4GP13 (u nas S.R.O.K.A.), paczka maszyny, urządzenie dwukonstrukcyjne.
- `salvager_lefthand.dmi`, `salvager_righthand.dmi`: sprite'y w dłoniach do tych przedmiotów.
- `swarmer_relay.dmi`: przekaźnik roju, czyli przekaźnik sygnału Flockminda (`icons/misc/featherzone-160x160.dmi`,
  stany `structure-relay`, `structure-relay-glow`, `structure-relay-sparks`), zmniejszony ze 160 do 96 pikseli
  i ograniczony do palety.
- `swarmer_relay_ui.dmi`: przycisk budowy przekaźnika w HUD rojowca (pierwsza klatka tego samego sprite'a, 32 piksele).

Kod złomiarzy i przekaźnika rojowców Aquili jest napisany od nowa i nie zawiera kodu Goonstation.
- `telescience.dmi`: telepad (`icons/obj/stationobjs.dmi`, stany `pad0`, `pad1`, `pad-noconnect`) i konsola telenauki
  (`icons/obj/computer.dmi`, stany `s_teleport`, `s_teleport0`, `s_teleportb`). Konsola jest rozbita na podstawę
  (`s_teleport0`), sam ekran (`s_teleport_screen`, piksele różniące `s_teleport` od `s_teleport0`) i stan zepsuty
  (`s_teleport0_broken`), żeby pasowała do nakładek ekranu naszych komputerów.
- `long_range_teleporter.dmi`: teleporter dalekiego zasięgu (`icons/misc/32x64.dmi`, stany `lrport`, `lrport-act`).

Kod telenauki (`aquila/code/modules/research/telescience/`) jest portem kodu Goonstation na tej samej licencji;
atrybucja jest w nagłówku każdego pliku.
