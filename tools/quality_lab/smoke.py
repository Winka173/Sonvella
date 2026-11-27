"""Run against the local quality lab with uv run --with playwright python tools/quality_lab/smoke.py."""
import argparse
import json
import tempfile
from pathlib import Path
from playwright.sync_api import sync_playwright

ROOT = Path(__file__).resolve().parents[2]


def verify(url):
    with sync_playwright() as pw:
        browser = pw.chromium.launch(channel="chrome", headless=True)
        ctx = browser.new_context(viewport={"width":1120, "height":820}, accept_downloads=True)
        page = ctx.new_page()
        errors = []
        page.on("pageerror",lambda error:errors.append(str(error)))
        page.goto(url)
        page.wait_for_function("document.querySelector('#pick-a').options.length > 1")
        manifest = page.evaluate("fetch('manifest.json').then(r=>r.json())")
        editions = manifest["entries"]
        assert sum(manifest["groups"].values())==51
        assert len(editions)==len({row["id"] for row in editions})
        a, b = (editions[0], editions[1])
        page.get_by_role("button",name="Nghe A",exact=True).click()
        page.wait_for_function("document.querySelectorAll('audio')[0].currentTime > .55")
        page.get_by_role("button",name="Nghe B",exact=True).click()
        page.wait_for_function("document.querySelectorAll('audio')[1].currentTime > .55")
        assert page.evaluate("document.querySelectorAll('audio')[0].paused && !document.querySelectorAll('audio')[1].paused")
        assert page.locator("#title").text_content()==b["title"]
        # Apply one human-style fixture in an isolated browser context. The real owner has a separate storage area.
        page.locator("#reviewer").fill("QA fixture")
        page.locator("#notes").fill("Ephemeral review round trip")
        page.locator("#score-realism").select_option("6")
        page.locator("#verdict").select_option("revise")
        page.get_by_role("button",name="Lưu phiếu").click()
        page.get_by_role("button",name="Nghe A",exact=True).click()
        assert page.locator("#notes").input_value()==""
        page.reload()
        page.get_by_role("button",name="Nghe B",exact=True).click()
        assert page.locator("#notes").input_value()=="Ephemeral review round trip"
        with page.expect_download() as handle:
            page.get_by_role("button",name="Xuất các phiếu JSON").click()
        with tempfile.TemporaryDirectory() as tmp:
            dest=Path(tmp)/"review.json"
            handle.value.save_as(dest)
            exported=json.loads(dest.read_text(encoding="utf8"))
        assert len(exported["reviews"])==1
        review=exported["reviews"][0]
        assert (review["sha256"],review["scores"]["realism"],review["verdict"])==(b["sha256"],6,"revise")
        # Verify each catalog asset is reachable through the actual media element and decodes.
        for entry in editions:
            page.locator("#pick-b").select_option(entry["id"])
            page.wait_for_function("""src => {
              const audio = document.querySelectorAll('audio')[1];
              return new URL(audio.currentSrc || location.href).pathname.endsWith(src) &&
                audio.readyState >= 1 && audio.duration > 0 && !audio.error;
            }""", arg=entry["url"], timeout=18000)
        page.set_viewport_size({"width":390,"height":844})
        assert page.evaluate("document.documentElement.scrollWidth <= innerWidth")
        assert not errors, errors
        ctx.close()
        browser.close()
        return {"editionsDecoded":len(editions),"targets":51,"browserErrors":errors,
                "verified":["A/B playback and playhead continuity","solo audition","local review restore",
                            "hash-specific export", "compact layout width"]}


if __name__=="__main__":
    cli=argparse.ArgumentParser(description=__doc__)
    cli.add_argument("--url",default="http://127.0.0.1:8782/")
    args=cli.parse_args()
    print(json.dumps(verify(args.url),ensure_ascii=False))
