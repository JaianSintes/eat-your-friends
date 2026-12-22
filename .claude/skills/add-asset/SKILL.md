---
name: add-asset
description: Search for, propose or add an asset (model, texture, music, sound effect, font, shader), third-party or made in Blender, following the licence rules of this project. Use it before any asset enters assets/.
argument-hint: "[what is needed]"
---

Need: $ARGUMENTS

Read `docs/CODING_GUIDELINES.md` §10 completely first: it is the rule, this is only the order of work.

1. **Search** in the sources of §10.2. Check the licence **on the page of that file**, not on the site's.
2. **Classify the licence** (§10.1):
   - **Green:** go on. For a site's own licence, answer the five questions quoting its text. One doubtful answer makes it amber.
   - **Amber:** a question for the author in an issue with the label `needs-author`, quoting the exact sentence in doubt. Meanwhile use a green placeholder and go on.
   - **Red:** discard it. No exceptions, not even for a placeholder.
3. **Download** the candidates to `_candidates/`, which is not versioned. Never write a download directly to `assets/`.
4. **Propose 3 options per need** in the issue: link, author, licence, length or size, and why it fits. **You cannot hear audio:** never claim that a sound is good. The author listens, looks and chooses. Label the issue `needs-author`, use a green placeholder and go on with other work.
   - Exception: placeholders of M0 to M5 can enter without a choice, always with a licence file and an accepted licence.
   - Assets made in Blender: show images from several angles in the issue and use a placeholder until the author approves (§10.5). Keep the `.blend` in `art_source/`.
   - Images, music, effects or voices from AI generators need express approval every time.
5. **Prepare the chosen one:** name `<type>_<subject>_<variant>` (§1), and the formats of §10.4: effects in WAV 48 kHz 16 bits, mono if positional; music in OGG; models in `.glb`. 50 MB at most. Converting audio needs `ffmpeg`: if it is missing, it is one more question for the author in an issue; keep the original format meanwhile in `_candidates/`.
6. **Licence file:** `<full file name>.license.txt` next to the asset, or one `LICENSE_SOURCE.txt` per folder in a pack, with **all** these fields (`none` when nothing applies):

   ```
   title:
   author:
   source_url:
   license:
   license_url:
   origin:             (third_party / original / original_ai)
   downloaded_on:      (YYYY-MM-DD)
   modifications:
   ai_tool:
   ```

   For a site's own licence, save a copy of its text next to the asset.
7. **Third-party:** add a row to `CREDITS.md` with the file path (the folder, in a pack).
8. `python tools/verify.py` checks licence files and credits. Then use `close-pr`: it is one more task, with its issue and its branch.
