"""Zamienia ikony SS14 (folder .rsi: meta.json + PNG na stan) na plik .dmi.

Użycie: python tools/planets/rsi_to_dmi.py <folder.rsi> <plik.dmi> [stan[=nowa_nazwa] ...]
Bez listy stanów kopiuje wszystkie. Kilka folderów .rsi do jednego pliku: podaj je po przecinku
(rozmiar klatki musi być ten sam). Kolejność kierunków RSI (S, N, E, W) jest ta sama co w DMI,
ale RSI trzyma klatki kierunek po kierunku, a DMI klatka po klatce, więc klatki są przestawiane.
Opóźnienia RSI są w sekundach, DMI w deci-sekundach.
"""
import json
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import dmilib  # noqa: E402
from dmilib import Image  # noqa: E402


def read_rsi(folder):
	with open(os.path.join(folder, 'meta.json'), encoding='utf-8-sig') as handle:
		meta = json.load(handle)
	width = meta['size']['x']
	height = meta['size']['y']
	states = {}
	for state in meta['states']:
		name = state['name']
		dirs = state.get('directions', 1)
		delays = state.get('delays') or [[1.0]] * dirs
		frames = len(delays[0])
		sheet = Image.open(os.path.join(folder, name + '.png')).convert('RGBA')
		cols = max(1, sheet.width // width)
		rsi_frames = []
		for index in range(dirs * frames):
			x = (index % cols) * width
			y = (index // cols) * height
			rsi_frames.append(sheet.crop((x, y, x + width, y + height)))
		images = []
		for frame in range(frames):
			for direction in range(dirs):
				images.append(rsi_frames[direction * frames + frame])
		body = ['\tdirs = %d' % dirs, '\tframes = %d' % frames]
		if frames > 1:
			ticks = [max(1, int(math.ceil(delay * 10 - 1e-6))) for delay in delays[0]]
			body.append('\tdelay = ' + ','.join(str(tick) for tick in ticks))
		states[name] = ('\n'.join(body), images)
	return width, height, states


def main():
	if len(sys.argv) < 3:
		raise SystemExit(__doc__)
	folders = sys.argv[1].split(',')
	merged = {}
	size = None
	for folder in folders:
		width, height, states = read_rsi(folder)
		if size and size != (width, height):
			raise SystemExit('różne rozmiary klatek: %s' % folder)
		size = (width, height)
		merged.update(states)
	picks = sys.argv[3:] or list(merged)
	out = []
	for pick in picks:
		name, _, new_name = pick.partition('=')
		if name not in merged:
			raise SystemExit('brak stanu %s' % name)
		body, images = merged[name]
		out.append((new_name or name, body, images))
	dmilib.save(sys.argv[2], size[0], size[1], out)
	print('%s: %d stanów' % (sys.argv[2], len(out)))


if __name__ == '__main__':
	main()
