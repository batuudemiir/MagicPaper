#!/usr/bin/env python3
"""Capture the shipped onboarding views on the requested simulator models."""

import json
from pathlib import Path
import subprocess
import sys
import time


def simctl(*args, timeout=90):
    return subprocess.check_output(["xcrun", "simctl", *args], text=True, timeout=timeout).strip()


def capture(device, output, name, args):
    launch = simctl("launch", "--terminate-running-process", device, "com.batu.magicpaper.v1",
                    "-AppleLanguages", "(tr)", "-mpStudyStoryFirst", "NO", *args)
    pid = int(launch.rsplit(":", 1)[-1])
    for _ in range(25):
        logs = simctl("spawn", device, "log", "show", "--last", "2m", "--style", "compact",
                      "--predicate", f'processIdentifier == {pid} AND eventMessage CONTAINS "MP_LAUNCH"')
        if "MP_LAUNCH config=" in logs:
            time.sleep(1)
            simctl("io", device, "screenshot", str(output / f"{name}.png"))
            print(name, flush=True)
            return
        time.sleep(2)
    raise RuntimeError(f"{name}: ilk gerçek uygulama karesi kaydedilemedi")


def main():
    app, output_dir = map(Path, sys.argv[1:3])
    output_dir.mkdir(parents=True, exist_ok=True)
    runtimes = json.loads(simctl("list", "runtimes", "-j"))["runtimes"]
    runtime = max((item for item in runtimes if item["isAvailable"] and item["platform"] == "iOS"),
                  key=lambda item: tuple(map(int, item["version"].split("."))))["identifier"]
    captures = [(str(i), ["-mpOnboardingStep", str(i)]) for i in range(4)]
    captures += [("giris", ["-mpOnboardingPreview", "signIn"]),
                 ("onay", ["-mpOnboardingPreview", "consent"]),
                 ("hareketi-azalt", ["-mpOnboardingStep", "3", "-mpIntroReduceMotion", "YES"])]
    for model, slug in (("iPhone-17-Pro", "17-pro"), ("iPhone-SE-3rd-generation", "se")):
        device = simctl("create", f"MagicPaper onboarding {slug}",
                       f"com.apple.CoreSimulator.SimDeviceType.{model}", runtime)
        try:
            simctl("boot", device)
            simctl("bootstatus", device, "-b", timeout=240)
            simctl("install", device, str(app), timeout=180)
            for name, args in captures:
                simctl("ui", device, "appearance", "dark" if name == "giris" else "light")
                capture(device, output_dir, f"{slug}-{name}", args)
            simctl("ui", device, "content_size", "accessibility-extra-extra-extra-large")
            for style in ("light", "dark"):
                simctl("ui", device, "appearance", style)
                capture(device, output_dir, f"{slug}-ax5-{style}", ["-mpOnboardingStep", "2"])
        finally:
            try:
                simctl("shutdown", device)
            finally:
                simctl("delete", device)


if __name__ == "__main__":
    main()
