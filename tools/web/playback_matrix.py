"""Probe real Flutter mixer output on additional browser engines."""
import argparse
import json
from pathlib import Path

from playwright.sync_api import sync_playwright

from browser_qa import METER, ROOT, enable_semantics


def probe(playwright, engine, url):
    result = {"engine": engine, "checks": [], "runtimeErrors": []}
    try:
        browser = getattr(playwright, engine).launch(headless=True)
        result["version"] = browser.version
        context = browser.new_context(viewport={"width": 390, "height": 844}, locale="en-US")
        context.add_init_script(METER)
        page = context.new_page()
        page.on("pageerror", lambda error: result["runtimeErrors"].append(str(error)))
        page.on("console", lambda message: result["runtimeErrors"].append(message.text)
                if message.text.startswith("Sonvella audio transport failed:") else None)
        try:
            page.goto(url)
            if not page.evaluate("typeof AudioContext === 'function'"):
                result["status"] = "This browser harness does not expose Web Audio"
                return result
            enable_semantics(page)
            page.get_by_role("button", name="Studio", exact=True).press("Enter")
            page.get_by_role("checkbox", name="Window", exact=True).press("Enter")
            page.get_by_text("Rain against a windowpane · alxl", exact=True).wait_for()
            result["checks"].append("Selected the window recording in compact Studio")
            result["audioBackend"] = page.evaluate("window.flutter_soloud_build")
            page.get_by_role("button", name="Listen now", exact=True).first.press("Enter")
            page.wait_for_function("window.sonvellaPeak() > .0001", timeout=60000)
            result["onlinePeak"] = page.evaluate("window.sonvellaPeak()")
            result["checks"].append("Window recording produced Web Audio output")

            page.wait_for_function("navigator.serviceWorker.controller?.scriptURL.endsWith('/sonvella-sw.js')",
                                   timeout=100000)
            context.set_offline(True)
            page.reload(wait_until="load")
            enable_semantics(page)
            page.get_by_role("button", name="Studio", exact=True).press("Enter")
            page.get_by_text("Rain against a windowpane · alxl", exact=True).wait_for()
            resume = page.get_by_role("button", name="Resume", exact=True)
            listen = page.get_by_role("button", name="Listen now", exact=True)
            resume.or_(listen).first.press("Enter")
            page.wait_for_function("window.sonvellaPeak() > .0001", timeout=60000)
            result["offlinePeak"] = page.evaluate("window.sonvellaPeak()")
            result["checks"].append("Reopened offline and resumed audio from the bundled cache")
        finally:
            browser.close()
    except Exception as error:
        result["failure"] = str(error).splitlines()[0]
    return result


if __name__ == "__main__":
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("--url", default="http://127.0.0.1:8786/")
    cli.add_argument("--report", type=Path, default=ROOT / "docs/evidence/web-engine-matrix.json")
    cli.add_argument("engines", nargs="*", choices=("chromium", "firefox", "webkit"))
    args = cli.parse_args()
    with sync_playwright() as pw:
        results = [probe(pw, name, args.url) for name in (args.engines or ["firefox", "webkit"])]
    args.report.write_text(json.dumps(results, indent=2) + "\n", encoding="utf-8")
    print(json.dumps(results))
    if any(row.get("failure") or row["runtimeErrors"] for row in results):
        raise SystemExit(1)
