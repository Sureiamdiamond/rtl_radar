"""Records the example app's guided scenes as GIFs and phone-size stills.

Runs in GitHub Actions (see .github/workflows/media.yaml):

    python tool/record_media.py example/build/web doc/media

Each scene is played by the example itself (example/lib/demo/scenes.dart,
opened with ?scene=<name>), so no clicks are scripted here: this file only
serves the web build, records the browser and converts the video.
"""

import asyncio
import functools
import http.server
import pathlib
import shutil
import subprocess
import sys
import tempfile
import threading
import time

from playwright.async_api import async_playwright

PORT = 8765
WIDTH, HEIGHT = 390, 844  # logical phone screen
SCALE = 2  # stills are taken at 2x for sharp text

# Scene name -> (seconds to keep after the scene starts,
#                {still name: seconds after the scene starts}).
SCENES = {
    "overview": (7.0, {"overview": 5.8}),
    "details": (10.5, {"details": 4.3}),
    "list": (9.5, {"list": 4.6}),
    "flip": (10.5, {"flipped": 4.6}),
    "fix": (8.0, {"fixed": 5.0}),
    "tour": (38.5, {}),
}


def serve(directory: pathlib.Path) -> None:
    handler = functools.partial(
        http.server.SimpleHTTPRequestHandler, directory=str(directory)
    )
    server = http.server.ThreadingHTTPServer(("127.0.0.1", PORT), handler)
    threading.Thread(target=server.serve_forever, daemon=True).start()


async def record(browser, scene, keep, stills, tmp, out):
    # The video is recorded in CSS pixels, so it must match the viewport.
    context = await browser.new_context(
        viewport={"width": WIDTH, "height": HEIGHT},
        device_scale_factor=SCALE,
        record_video_dir=str(tmp),
        record_video_size={"width": WIDTH, "height": HEIGHT},
    )
    page = await context.new_page()
    opened = time.monotonic()
    started = asyncio.get_running_loop().create_future()

    def on_console(msg):
        if "rtl-radar-demo: scene" in msg.text and not started.done():
            started.set_result(time.monotonic() - opened)

    page.on("console", on_console)
    await page.goto(f"http://127.0.0.1:{PORT}/?scene={scene}")
    start = await asyncio.wait_for(started, timeout=60)
    scene_t0 = opened + start
    for name, at in sorted(stills.items(), key=lambda kv: kv[1]):
        delay = scene_t0 + at - time.monotonic()
        if delay > 0:
            await page.wait_for_timeout(int(delay * 1000))
        await page.screenshot(path=str(out / f"{name}.png"))
    rest = scene_t0 + keep + 0.5 - time.monotonic()
    if rest > 0:
        await page.wait_for_timeout(int(rest * 1000))
    await context.close()
    video = pathlib.Path(await page.video.path())
    return video, start


def to_gif(video: pathlib.Path, start: float, keep: float, out: pathlib.Path):
    graph = (
        "fps=12,scale=360:-1:flags=lanczos,split[a][b];"
        "[a]palettegen=max_colors=128:stats_mode=diff[p];"
        "[b][p]paletteuse=dither=bayer:bayer_scale=4:diff_mode=rectangle"
    )
    subprocess.run(
        ["ffmpeg", "-y", "-loglevel", "error", "-ss", f"{start:.2f}",
         "-t", f"{keep:.2f}", "-i", str(video), "-vf", graph, str(out)],
        check=True,
    )


async def main() -> None:
    web, out = pathlib.Path(sys.argv[1]).resolve(), pathlib.Path(sys.argv[2])
    out.mkdir(parents=True, exist_ok=True)
    serve(web)
    tmp = pathlib.Path(tempfile.mkdtemp())
    async with async_playwright() as p:
        browser = await p.chromium.launch(args=["--use-gl=angle", "--use-angle=swiftshader"])
        for scene, (keep, stills) in SCENES.items():
            video, start = await record(browser, scene, keep, stills, tmp, out)
            # The scene starts 1.5 s after the first frame, so starting the
            # GIF a little after the start line skips the page load.
            to_gif(video, start + 0.2, keep - 0.2, out / f"{scene}.gif")
            print(f"{scene}: started at {start:.2f}s -> {scene}.gif")
        await browser.close()
    shutil.rmtree(tmp, ignore_errors=True)
    for f in sorted(out.iterdir()):
        print(f"{f.name}: {f.stat().st_size // 1024} KB")


if __name__ == "__main__":
    asyncio.run(main())
