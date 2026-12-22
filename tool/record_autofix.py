"""Makes doc/media/autofix.gif: the fix command next to the app it changes.

Runs in GitHub Actions (see .github/workflows/media.yaml):

    python tool/record_autofix.py <work folder> doc/media

The work folder holds what really happened, nothing here is made up:
before/ and after/ are web builds of the example made before and after
`dart run rtl_radar:fix --apply`, and preview.txt and apply.txt are the output
of the command.
"""

import asyncio
import base64
import functools
import http.server
import json
import os
import pathlib
import shutil
import subprocess
import sys
import tempfile
import threading

from playwright.async_api import async_playwright

FPS = 12
SECONDS = 12.5
STILL_AT = 5.0  # the pub.dev screenshot
WIDTH, HEIGHT = 960, 600

PAGE = """<!doctype html><meta charset="utf-8"><style>
* { box-sizing: border-box; margin: 0 }
body { width: 960px; height: 600px; background: #0a1326; display: flex;
  gap: 28px; padding: 24px 28px; font-family: "DejaVu Sans", sans-serif }
#term { flex: 1; background: #101c36; border: 1px solid #24365f;
  border-radius: 12px; overflow: hidden }
#bar { height: 30px; background: #182747; display: flex; gap: 7px;
  align-items: center; padding: 0 12px }
#bar i { width: 10px; height: 10px; border-radius: 5px; background: #3b5287 }
pre { font: 12px/18.6px "DejaVu Sans Mono", monospace; color: #c6d4f0;
  padding: 10px 14px }
.p { color: #40c4ff } .m { color: #ff8a80 } .a { color: #7ee2a8 }
.h { color: #fff; font-weight: bold } .ok { color: #7ee2a8 }
#phone { width: 238px; display: flex; flex-direction: column; gap: 12px;
  align-items: center }
#screen { position: relative; width: 238px; height: 515px; border-radius: 20px;
  border: 4px solid #2b3f6e; overflow: hidden }
#screen img { position: absolute; inset: 0; width: 100%; height: 100% }
#label { color: #fff; font-size: 14px; font-weight: bold }
</style>
<div id="term"><div id="bar"><i></i><i></i><i></i></div><pre id="out"></pre></div>
<div id="phone"><div id="screen"><img src="BEFORE"><img id="after" src="AFTER">
</div><div id="label"></div></div>
<script>
const preview = PREVIEW, applied = APPLIED;
const esc = s => s.replace(/&/g, '&amp;').replace(/</g, '&lt;');
function paint(line) {
  const c = /^ *[0-9]+ - /.test(line) ? 'm' : /^ *[0-9]+ [+] /.test(line) ? 'a'
    : /[.]dart  /.test(line) ? 'h' : /^Applied/.test(line) ? 'ok' : '';
  return `<span class="${c}">${esc(line)}</span>`;
}
const clamp = x => Math.max(0, Math.min(1, x));
function command(text, t, start) {
  const n = Math.round(text.length * clamp((t - start) / 1.2));
  return '<span class="p">$</span> ' + text.slice(0, n)
    + (t < start + 1.4 ? '\u2588' : '');
}
window.seek = t => {
  const lines = [];
  if (t < 6.2) {
    lines.push(command('dart run rtl_radar:fix', t, 0.3));
    const n = Math.round(preview.length * clamp((t - 1.8) / 0.9));
    lines.push(...preview.slice(0, n).map(paint));
  } else {
    lines.push(command('dart run rtl_radar:fix --apply', t, 6.4));
    if (t > 8) lines.push(...applied.map(paint));
  }
  out.innerHTML = lines.join('\\n');
  after.style.opacity = clamp((t - 8.3) / 0.5);
  label.textContent = t < 8.5 ? 'Before' : 'After';
};
</script>"""


def serve(directory: pathlib.Path, port: int) -> None:
    handler = functools.partial(
        http.server.SimpleHTTPRequestHandler, directory=str(directory)
    )
    server = http.server.ThreadingHTTPServer(("127.0.0.1", port), handler)
    threading.Thread(target=server.serve_forever, daemon=True).start()


async def shoot(browser, directory: pathlib.Path, port: int) -> str:
    """A screenshot of the app as a data URL. A folder may hold app.png."""
    ready = directory / "app.png"
    if not ready.exists():
        serve(directory, port)
        context = await browser.new_context(
            viewport={"width": 390, "height": 844}, device_scale_factor=2
        )
        page = await context.new_page()
        started = asyncio.get_running_loop().create_future()
        page.on(
            "console",
            lambda m: "rtl-radar-demo: scene" in m.text
            and not started.done()
            and started.set_result(True),
        )
        await page.goto(f"http://127.0.0.1:{port}/?scene=still")
        await asyncio.wait_for(started, timeout=60)
        await page.wait_for_timeout(4000)
        await page.screenshot(path=str(ready))
        await context.close()
    data = base64.b64encode(ready.read_bytes()).decode()
    return f"data:image/png;base64,{data}"


def output(path: pathlib.Path) -> list:
    lines = path.read_text(encoding="utf-8").splitlines()
    # `dart run` may first say that it builds the command.
    return [x for x in lines if not x.startswith(("Building ", "Built "))]


async def main() -> None:
    work, out = pathlib.Path(sys.argv[1]), pathlib.Path(sys.argv[2])
    tmp = pathlib.Path(tempfile.mkdtemp())
    async with async_playwright() as p:
        browser = await p.chromium.launch(
            args=["--use-gl=angle", "--use-angle=swiftshader"],
            executable_path=os.environ.get("CHROME"),
        )
        before = await shoot(browser, work / "before", 8771)
        after = await shoot(browser, work / "after", 8772)
        applied = [
            x for x in output(work / "apply.txt") if x.startswith(("Applied", "Next"))
        ]
        html = (
            PAGE.replace("BEFORE", before)
            .replace("AFTER", after)
            .replace("PREVIEW", json.dumps(output(work / "preview.txt")))
            .replace("APPLIED", json.dumps(applied))
        )
        page = await browser.new_page(viewport={"width": WIDTH, "height": HEIGHT})
        await page.set_content(html)
        await page.wait_for_timeout(500)
        for i in range(int(FPS * SECONDS)):
            await page.evaluate(f"seek({i / FPS})")
            await page.screenshot(path=str(tmp / f"{i:04}.png"))
        await page.evaluate(f"seek({STILL_AT})")
        await page.screenshot(path=str(out / "autofix.png"))
        await browser.close()
    subprocess.run(
        ["ffmpeg", "-y", "-loglevel", "error", "-framerate", str(FPS),
         "-i", str(tmp / "%04d.png"), "-vf",
         "split[a][b];[a]palettegen=max_colors=128[p];"
         "[b][p]paletteuse=dither=none:diff_mode=rectangle",
         str(out / "autofix.gif")],
        check=True,
    )
    shutil.rmtree(tmp, ignore_errors=True)
    print(f"autofix.gif: {(out / 'autofix.gif').stat().st_size // 1024} KB")


asyncio.run(main())
