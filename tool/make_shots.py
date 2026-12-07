"""Framed screenshots, cover and logo for the README, from the video frames.

  flutter test tool/video_test.dart          (frames)
  flutter test tool/video_stage_test.dart    (caption backgrounds + bezel)
  python tool/make_shots.py

Writes docs/screenshots/shot-1..6.png, cover.png, logo.png and demo.gif.
"""
import os
import shutil
import subprocess
import sys

V = 'build/video'
OUT = 'docs/screenshots'
FFMPEG = shutil.which('ffmpeg') or sys.exit('ffmpeg not found')
SCREEN = (160, 360, 760, 1520)  # same phone slot as the video

# (section, frame) for each README screenshot, in the README's order.
SHOTS = [
    ('03_home', 60),
    ('06_results', 100),
    ('08_place', 60),
    ('09_route', -1),
    ('12_weather', 90),
    ('14_prayer', 80),
]


def run(args):
    subprocess.run([FFMPEG, '-y', '-loglevel', 'error', *args], check=True)


def frame(section, n):
    files = sorted(f for f in os.listdir(os.path.join(V, section)) if f.endswith('.png'))
    return os.path.join(V, section, files[n])


def main():
    os.makedirs(OUT, exist_ok=True)
    x, y, w, h = SCREEN
    shots = []
    for i, (section, n) in enumerate(SHOTS, 1):
        out = os.path.join(OUT, f'shot-{i}.png')
        run(['-i', frame(section, n), '-i', os.path.join(V, f'{section}.bg.png'), '-i', os.path.join(V, 'bezel.png'),
             '-filter_complex', f'[0:v]scale={w}:{h}:flags=lanczos[app];[1:v][app]overlay={x}:{y}[t];[t][2:v]overlay=0:0,scale=720:-1:flags=lanczos',
             '-frames:v', '1', out])
        shots.append(out)
    # Cover: the first five side by side.
    inputs = [a for s in shots[:5] for a in ('-i', s)]
    run([*inputs, '-filter_complex', 'hstack=inputs=5,scale=1800:-1:flags=lanczos', '-frames:v', '1',
         os.path.join(OUT, 'cover.png')])
    shutil.copy('android/app/src/main/res/mipmap-xxxhdpi/ic_launcher.png', os.path.join(OUT, 'logo.png'))
    if os.path.exists('store/place-finder-demo.gif'):
        shutil.copy('store/place-finder-demo.gif', os.path.join(OUT, 'demo.gif'))
    print('wrote', OUT)


if __name__ == '__main__':
    main()
