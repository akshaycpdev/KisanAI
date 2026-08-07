"""
dedupe_images.py
-----------------
Finds and removes duplicate / near-duplicate images from a dataset folder
structured as:

    dataset/
        class_a/
            img1.jpg
            img2.jpg
        class_b/
            img1.jpg
            ...

Uses perceptual hashing (via imagededup) so it catches resized/re-compressed
duplicates too, not just byte-identical files. This is important because
augmentation pipelines sometimes accidentally save the same source image
twice under different names.

Usage:
    python dedupe_images.py --dataset ./dataset --mode move --threshold 3

  --mode move   -> moves duplicates to ./dataset_duplicates/<class>/ (default, safe)
  --mode delete -> permanently deletes duplicates (use only after reviewing a move run)
  --threshold   -> max hamming distance to count as duplicate (0 = exact only, 3-10 = near-dupe)
"""

import argparse
import shutil
from pathlib import Path

from imagededup.methods import PHash


def dedupe_class_folder(class_dir: Path, out_root: Path, mode: str, threshold: int):
    phasher = PHash()
    # num_enc_workers/num_dist_workers=0 forces single-process execution.
    # imagededup's parallel workers each re-import torch, and several doing
    # this at once can exhaust Windows' paging file / cause DLL load
    # contention. PHash doesn't need multiprocessing to be fast at this scale.
    encodings = phasher.encode_images(image_dir=str(class_dir), num_enc_workers=0)
    duplicates = phasher.find_duplicates(encoding_map=encodings, max_distance_threshold=threshold, num_dist_workers=0)

    # Build a set of files to remove: keep the first occurrence in each duplicate group,
    # remove the rest.
    seen = set()
    to_remove = set()
    for fname, dupes in duplicates.items():
        if fname in to_remove:
            continue
        seen.add(fname)
        for d in dupes:
            if d not in seen:
                to_remove.add(d)

    if not to_remove:
        return 0

    dest_dir = out_root / class_dir.name
    if mode == "move":
        dest_dir.mkdir(parents=True, exist_ok=True)

    for fname in to_remove:
        src = class_dir / fname
        if not src.exists():
            continue
        if mode == "move":
            shutil.move(str(src), str(dest_dir / fname))
        elif mode == "delete":
            src.unlink()

    return len(to_remove)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--dataset", required=True, help="Path to dataset root (contains one folder per class)")
    ap.add_argument("--mode", choices=["move", "delete"], default="move")
    ap.add_argument("--threshold", type=int, default=3, help="0=exact duplicates only, higher=more aggressive")
    args = ap.parse_args()

    dataset_root = Path(args.dataset)
    out_root = dataset_root.parent / f"{dataset_root.name}_duplicates"

    class_dirs = [p for p in dataset_root.iterdir() if p.is_dir()]
    if not class_dirs:
        print(f"No class subfolders found in {dataset_root}. Expected dataset/class_name/*.jpg layout.")
        return

    total = 0
    for class_dir in class_dirs:
        n = dedupe_class_folder(class_dir, out_root, args.mode, args.threshold)
        if n:
            print(f"  {class_dir.name}: {n} duplicate(s) {'moved' if args.mode == 'move' else 'deleted'}")
        total += n

    print(f"\nDone. {total} duplicate image(s) processed across {len(class_dirs)} classes.")
    if args.mode == "move":
        print(f"Review them in: {out_root}")


if __name__ == "__main__":
    main()