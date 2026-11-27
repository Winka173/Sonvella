# /// script
# requires-python = ">=3.14,<3.15"
# dependencies = ["numpy==2.4.4","scipy==1.17.1","soundfile==0.13.1","mido==1.3.3","imageio-ffmpeg==0.6.0"]
# ///
"""Import previously recorded, hash-pinned stereo audio using an audited local profile."""
import argparse
import json
import math
import re
import shutil
from pathlib import Path

import numpy as np
import soundfile as sf
from scipy.signal import resample_poly

from produce import inspect, loudness, write_json
from publish import digest, production_lock, stage
from validate import ROOT, check_digest, safe_file, validate_entry


def prepare(profile, dest):
    source = check_digest(ROOT, profile["sourceFile"], profile["originalSha256"])
    safe_file(ROOT, profile["licenseEvidence"])
    safe_file(ROOT, profile["licenseText"])
    if profile["license"] not in {"CC0-1.0", "CC-BY-4.0"} or not profile["sourceUrl"].startswith("https://"):
        raise ValueError("The import profile must name a supported license and creator source")
    if profile["license"] == "CC-BY-4.0" and not profile.get("attribution"):
        raise ValueError("A complete attribution is required for CC BY")
    recorded = sf.info(source)
    if recorded.channels != 2 or recorded.samplerate not in (32000, 44100, 48000, 88200, 96000, 176400, 192000):
        raise ValueError(f"Unsupported source layout/rate: {recorded}")
    rate = recorded.samplerate
    music = profile["mode"] == "whole-performance"
    source_type = ("Licensed existing performance" if music else
                   profile.get("sourceType", "Licensed field recording"))
    notes = []
    if music:
        samples, _ = sf.read(source, dtype="float32", always_2d=True)
        notes.append("Retained the entire performance including entrance, pauses and tail.")
        loop_kind = "whole performance with its original ending"
    elif profile["mode"] == "ambience-loop":
        start = round(profile["startSeconds"] * rate)
        frames = round(profile["durationSeconds"] * rate)
        overlap = round(profile["crossfadeSeconds"] * rate)
        if start < 0 or not 0 < overlap < frames or start + frames + overlap > recorded.frames:
            raise ValueError("Recording does not cover requested loop and overlap")
        samples, _ = sf.read(source, start=start, frames=frames+overlap, dtype="float32", always_2d=True)
        theta = np.linspace(0, np.pi/2, overlap, dtype="float32")[:, None]
        # At the join the last sample of the body is followed by its own continuation.
        samples[:overlap] = samples[frames:] * np.cos(theta) + samples[:overlap] * np.sin(theta)
        samples = samples[:frames]
        notes.append(f"Selected source from {profile['startSeconds']} s and wrapped a {profile['durationSeconds']} s loop with {profile['crossfadeSeconds']} s of equal-power overlap.")
        loop_kind = "equal-power overlap with the recorded tail"
    else:
        raise ValueError("Expected ambience-loop or whole-performance")
    export_rate = profile.get("distributionSampleRate", rate)
    if export_rate not in (32000, 44100, 48000):
        raise ValueError("Specify a supported distributionSampleRate")
    if rate != export_rate:
        common = math.gcd(rate, export_rate)
        samples = resample_poly(samples, export_rate // common, rate // common,
                                axis=0, padtype="constant" if music else "wrap")
        notes.append(f"Resampled from {rate} Hz to {export_rate} Hz with a polyphase FIR filter.")
    samples -= samples.mean(axis=0, dtype="float64").astype("float32")
    rel = f"assets/audio/{profile['id']}.wav"
    path = dest / rel
    path.parent.mkdir(parents=True, exist_ok=True)
    scratch = path.with_suffix(".float.wav")
    try:
        sf.write(scratch, samples, export_rate, subtype="FLOAT")
        before = loudness(scratch)
        gain_db = min(profile["targetLufs"] - before["input_i"], profile["peakCeilingDbtp"] - before["input_tp"])
        sf.write(path, samples * 10**(gain_db/20), export_rate, subtype="PCM_16")
    finally:
        scratch.unlink(missing_ok=True)
    stats = inspect(path, expected_rate=export_rate, musical_rests=music)
    notes.extend(["Removed per-channel DC.", f"Applied constant {gain_db:+.3f} dB gain and encoded stereo PCM16 at {export_rate} Hz."])
    row = {k: profile[k] for k in ("id","title","category","subcategory","author","sourceUrl","mediaUrl",
            "license","licenseEvidence","licenseText","acquired","originalSha256","recordingMethod","sourcePerspective","acousticEnvironment")}
    row.update(kind="audio", sourceType=source_type,
               commercialUse="verified", redistribution="verified", verified=profile["acquired"],
               attributionRequired=profile["license"]=="CC-BY-4.0", attribution=profile.get("attribution"),
               originalFile=profile["sourceFile"], file=rel, sha256=digest(path), modifications=notes,
               model=None, version=None, prompt=None, seed=None, generationMethod=None, instrumentLibrary=None,
               modelLicense=None, outputRights=None, instrumentLicensing=None, qualityReview="pending",
               licenseReview="pending", approvalStatus="pending", reviewer="Technical checks and documented license scope; publisher listening and rights review pending.",
               humanReviewNotes=[], restrictions=["Review identifiable voices, third-party music and source authenticity before release."],
               placeholder=False, analysis=stats, codec="pcm_s16le", channelLayout="stereo",
               productionProfile=profile["mode"], sourceRealismCategory=("Recorded music" if music else
                   "Existing sound design" if source_type == "Licensed existing sound design" else "Location recording"),
               stereoType="Two-channel source preserved", spatialCompatibility="Native stereo bed; headphone/mono listening pending.",
               automatedValidationStatus="passed", loop={"startFrame":0,"endFrameExclusive":stats["frames"],"method":loop_kind},
               sourceMetadata={"sampleRate":rate, "subtype":recorded.subtype,"channels":2,"duration":recorded.duration},
               replacementHistory=[])
    return row


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("profile",type=Path)
    parser.add_argument("--commit",action="store_true",help="Publish this recorded source to the development inventory.")
    args=parser.parse_args()
    profile=json.loads(args.profile.read_text(encoding="utf-8-sig"))
    identifier=profile["id"]
    if not re.fullmatch(r"[a-z0-9_]+", identifier):
        raise ValueError("Invalid asset ID")
    dest=ROOT/"build/qa/imports"/identifier
    with production_lock(ROOT) as cache:
        reg=ROOT/"assets/registry/audio.json"
        registry=json.loads(reg.read_text(encoding="utf-8"))
        old=next((entry for entry in registry["assets"] if entry["id"]==identifier), None)
        fingerprint=digest(args.profile)
        if old and old.get("profileSha256")==fingerprint and old.get("importerSha256")==digest(Path(__file__)):
            validate_entry(ROOT,old,False)
            print(f"{identifier}: registered and hash validated")
            return
        row=prepare(profile,dest)
        row["profileSha256"]=fingerprint
        row["importerSha256"]=digest(Path(__file__))
        if old:
            row["replacementHistory"]=[*old.get("replacementHistory",[]),{"sha256":old["sha256"],"title":old["title"],"sourceType":old["sourceType"]}]
        staged_file = (dest / row["file"]).relative_to(ROOT).as_posix()
        validate_entry(ROOT, dict(row, file=staged_file), False)
        write_json(dest/"asset.json",row)
        if args.commit:
            with stage(ROOT,cache) as publication:
                if old:
                    prior=check_digest(ROOT,old["file"],old["sha256"])
                    saved=ROOT/"content/quarantine/pre-v2/audio"/prior.name
                    if not saved.exists() or digest(saved)!=old["sha256"]:
                        saved=publication/"content/quarantine/revisions"/identifier/old["sha256"]/prior.name
                        saved.parent.mkdir(parents=True,exist_ok=True)
                        shutil.copyfile(prior,saved)
                        write_json(saved.with_suffix(".json"),old)
                target=publication/row["file"]
                target.parent.mkdir(parents=True,exist_ok=True)
                shutil.copyfile(dest/row["file"],target)
                registry["assets"]=[row if r["id"]==identifier else r for r in registry["assets"]]
                if old is None:
                    registry["assets"].append(row)
                write_json(publication/"assets/registry/audio.json",registry)
        print(identifier, "published" if args.commit else "staged", row["analysis"]["duration"], row["analysis"]["integratedLUFS"], row["analysis"]["truePeakDBTP"])

if __name__=="__main__":
    main()
