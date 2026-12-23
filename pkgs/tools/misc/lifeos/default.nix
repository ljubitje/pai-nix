# lifeos-nix — packages upstream LifeOS v7.1.1 as a Nix derivation.
# Rebased from the v5.0.0 PAI packaging. Privacy-hardened + reproducible-vendored.
# System of record: pai-nix/ISA.md. Privacy-hardened (F4: ElevenLabs + self-update egress
# killed) on top of the vendored-deps skeleton + f2 deps-model patch.
{
  lib,
  stdenvNoCC,
  fetchFromGitHub,
  bun,
  makeWrapper,
  bash,
  nodejs,
  git,
  claude-code,
}:
let
  version = "7.40.4.27"; # <upstream LifeOS version>.<lifeos-nix packaging patch level>; .27 = f-inference-classifier-model: optional model_classifier= → CLAUDE_CODE_AUTO_MODE_MODEL on the local target only (fast local classifier alias, Klemen 2026-12-22); 146/146; .26 = model=auto keeps the mode's Anthropic fallback when the server is down (502/503/504, timeout, stalled body, empty list = down), misconfiguration incl. 429/500/501 still refuses; .25's local-or-nothing was a misread (Klemen 2026-12-22); Max review 4; 144/144, 6/6 mutations; .25 = f-inference-model-auto: model=auto resolves the local server's one model at /v1/models (gate + Inference.ts), any failure refuses, never Anthropic, no Anthropic leg under auto (Klemen 2026-12-22; Max review 2); 133/133; .24 = claude-code pin 2.1.285 -> 2.1.310, bun pin + hook PATH (packaging, were unversioned), WebFetch stays on under local-only (Klemen 2026-10-26); 112/112; .23 = review 10 found nothing against the bar; minor polish (second install by settings, same-tree skip, UTF-8 stderr, header); 112/112; .22 = review 9 under the bar (69016ac..84b343c): any HTTP answer = up, unset token_env refuses, second install compared by text, UTF-8 query decode, agreement tests under UTF-8; 111/111; .21 = review 8 under the agreed bar: pure-bash parse (anthropic-only 20 -> 10 ms/exec), absence decided before reading, CLAUDE_CONFIG_DIR compared by mode, ASCII-only byte rules shared by shell and TS, async recorded wrapper query in Inference.ts; 87/87; .20 = review 7 of the inference gate (23654f1..): SHELLOPTS reset, one read one rule (stdin to the gate, wrapper query for Inference.ts), dangling links and a second CLAUDE_CONFIG_DIR refuse, fallbackTimeoutMs tested; 81/81; .19 = inference settings move to their own inference.conf (key=value), read exactly by the claude wrapper from the passwd home — no TOML heuristics, no env steering, anthropic-only costs no bun again; 59/59, 7/7 mutations; .18 = inference gate simplified to routing (Klemen 2026-10-07): enumeration lists, sticky marker, saved values, health pre-check and the grep fast path removed; local-only detection fail-closed (grep errors, \\u escapes, $HOME root); tests isolated with a fake passwd; 56/56, 7/7 mutations; .17 = review 4 of the inference gate, one fix per commit (b1d2701..): argv/cloud entry points, settings scan, passwd only under local-only, TOML error scoping, no credential restore, health before local, test baseline from source, anthropic-only fast path; tests 80/80; .16 = review of .15: dry-run eval check actually works (was dead left of ||), inherited saved record dropped under local-only, print mode is never a subcommand; tests 67/67, 4/4 mutations killed; .15 = inference gate after review 3: store-path getent (Pulse spawns were ungated), trailing-dot host, no API key in local-only env, argv-wide subcommand check, dry-run eval; tests 66/66, 4/4 new mutations killed; .14 = inference gate after review 2: bunfig-proof fd-3 protocol with sentinel, passwd-home gate lookup, GATE=off refused under local-only, Anthropic subcommands + settings re-routes refused, parsed base_url, Bedrock/Vertex off on local, user values restored on fallback, 30 s health cache; tests 62/62, 8/8 new mutations killed; .13 = inference gate v2 after code review (gate runs at every claude exec from the claude-code wrapper, local-only fail-closed: strict keys, sticky marker, WebFetch off; Anthropic fallback strips local vars) + f-siri-retire + claude telemetry off (DISABLE_TELEMETRY/ERROR_REPORTING in the wrapper); tests/inference-provider 46/46, 9/9 mutations killed; .12 = f-inference-provider (local LLM server via [inference] in LIFEOS_CONFIG.toml, three modes, Anthropic as fallback; tests/inference-provider 25/25, 5/5 mutations killed); .11 = payload-sync auto-run: launcher syncs store→live on version change (council-designed success-gate — MARKER advances only on sync exit 0, else stale-MARKER retries next launch; flock, 30s budget, LIFEOS_SKIP_SYNC=1 hatch, exec always fires) + payload-sync atomic tmp-rename writes, explicit exit-code contract, durable REVIEW surface (MEMORY/STATE/payload-sync-review.json — Iris: MARKER now means "official set synced", not "all bits == payload"); .10 = fabric + yt-dlp shipped and the transcript path made to actually work (module systemPackages, a tmpfiles-created ~/.config/fabric/.env because fabric refuses to start without the file even for the credential-free -y leg, with fabric's stdin-blocking defect left unfixed and documented in flake.nix after a patch for it was reverted on evidence; tests/fabric-test.sh guards what shipped); .9 = f-root-bun-types + per-call `patches` on vendorTree (ambient Bun types vendored into the root tree so `Bun` resolves from the tree, not by accident out of one skill's node_modules); .8 = typecheck-layer (root tsconfig.json shipped into the payload so the ~600 .ts files bun runs by stripping types are checkable at all; report-only, no gate; measured 500/584 files covered, 63 real errors); .7 = f-private-zones (private zones counted never quoted: USER register + library for probes + Read/Grep/Glob lane; Bash out of scope; no upstream file modified); .6 = payload-sync obseg iz manifesta (root fajli primerjani, namerne odsotnosti poročane); .5 = f-verification-rule8 (falsifier fidelity = rule 8; a probe whose expected side derives from the code under test cannot fail — only mutation proves it can); .4 = f-incidents-retire (INCIDENTS narrative surface retired — declared, never populated, and redundant with FAILURES/ + RecurrenceLedger; Klemen 2026-09-01); .3 = f4-e AtlasEventCapture hook unregistered (Atlas off in one piece); .2 = f4-d Atlas no-graph-egress (Inference hard-kill in PULSE/modules/atlas.ts + atlas/atlas_insights off until inference is local); .1 = claude-code 2.1.251 pinned as SoT (vendored derivation + Pulse unit path + update.sh fix); .0 = fresh upstream base (7.1.1.1 → 7.40.4 migration, patches re-triaged: 19→13, 6 DISSOLVE dropped)
  src = fetchFromGitHub {
    owner = "danielmiessler";
    repo = "LifeOS";
    rev = "be9e8ef889f00a29f4fd677dee4772fdf32e07ce"; # v7.40.4 release tag (2026-08-27 migration re-pin from v7.1.1 a4e8e74)
    hash = "sha256-+tgdaJuKQx2uPIS0xWiQWu7hLNRcVV/rfACSr7OcaXU=";
  };

  # ── (b) reproducible-vendored deps ──────────────────────────────────────────
  # One fixed-output derivation per package.json tree. --ignore-scripts (no
  # postinstall beacons, invisible to the hash), --frozen-lockfile (no float),
  # NEXT_TELEMETRY_DISABLED (next build phones home). Lockless trees (root/tools/
  # tokenxray) get a committed lock injected; pulse/obs carry their own in src.
  # Hashes captured x86_64-linux, reproducibility-verified (vendor-locks/HASHES.txt).
  # `patches` is per-call because a vendored tree is built from the RAW src: the main
  # derivation's patches have not run yet here, so a lock that declares a dependency the
  # upstream package.json lacks fails `--frozen-lockfile`. Patch the source for that tree
  # instead of loosening the gate.
  #
  # WARNING, and it is the whole cost of this argument: these are fixed-output
  # derivations, addressed by CONTENT. Change a patch or a lock and leave `hash` alone and
  # nix serves the OLD node_modules from the store — the build goes green while the
  # delivered tree is stale. So on every change here, deliberately falsify `hash` (all-A
  # SRI) to force the rebuild, read the real hash out of the mismatch, and only then set
  # it. See OPERATIONAL_RULES: "Ob spremembi locka za FOD hash namenoma ponaredi".
  vendorTree = { name, subdir, hash, lockFile ? null, patches ? [ ] }: stdenvNoCC.mkDerivation {
    name = "lifeos-deps-${name}";
    inherit src patches;
    nativeBuildInputs = [ bun ];
    buildPhase = ''
      export HOME=$TMPDIR NEXT_TELEMETRY_DISABLED=1
      ( cd LifeOS/install/${subdir}
        ${lib.optionalString (lockFile != null) "cp ${lockFile} bun.lock"}
        bun install --frozen-lockfile --ignore-scripts )
    '';
    installPhase = "cp -r LifeOS/install/${subdir}/node_modules $out";
    # Keep raw bun output: patchShebangs would inject build-host store refs
    # (FOD-illegal) and pin shebangs to the builder — non-portable for a shipped tree.
    dontFixup = true;
    outputHashMode = "recursive";
    outputHashAlgo = "sha256";
    outputHash = hash;
  };
  deps = {
    root      = vendorTree { name = "root";      subdir = ".";                          hash = "sha256-hcC4I2yK4fcXn65bFjTM297goQDJh4uyO6dLBHwDPx0="; lockFile = ./vendor-locks/root.bun.lock; patches = [ ./patches/f-root-bun-types.patch ]; };
    tools     = vendorTree { name = "tools";     subdir = "LIFEOS/TOOLS";               hash = "sha256-bvIBhAQrcnkZI7qyvheZ91kZCjox8qine/CMqOYbL30="; lockFile = ./vendor-locks/tools.bun.lock; };
    pulse     = vendorTree { name = "pulse";     subdir = "LIFEOS/PULSE";               hash = "sha256-J36HjqO9TjaLe3+M2VyGQIq1cOua20cXqDegGQQBQAU="; };
    obs       = vendorTree { name = "obs";       subdir = "LIFEOS/PULSE/Observability"; hash = "sha256-dzvmq20UIVDwc9Ui0nrPzckwIH9zT5pADgYaeTI/aRk="; };
    tokenxray = vendorTree { name = "tokenxray"; subdir = "LIFEOS/TOOLS/TokenXray";      hash = "sha256-VZFZ8RyMavdtBaUnkswSlv2tBcPEteCO5EOqb60HJlI="; lockFile = ./vendor-locks/tokenxray.bun.lock; };
    # Skill-tool trees whose .ts run IN-PLACE (direct package imports) — vendored so they work under Nix.
    # (7.40.4 migration: of 8 candidate skill trees, only these 2 import deps in-place; Telos Dashboard/Report +
    #  Remotion are runtime-instantiated templates [cp + `bun install`], LifeOS/install is the installer path — none need baking.)
    evals     = vendorTree { name = "evals";     subdir = "skills/Evals";                     hash = "sha256-bssfF6GwCBLgE9EiYAdS5EEccnc+MU00ONHheRKqG1E="; lockFile = ./vendor-locks/evals.bun.lock; };
    prompting = vendorTree { name = "prompting"; subdir = "skills/Prompting/Templates/Tools";  hash = "sha256-q7zyO94vL/Rw7KfF06YDbTb1E7ed0DFFa3tVeqNTnXU="; };
  };
in
stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "lifeos";
  inherit version src;

  patches = [
    ./patches/f2-deploycore-skip-npm.patch       # RedTeam CR-3: stop runtime bun install (deps vendored+bridged)
    ./patches/f4-a-neutralize-update-check.patch # f4-A: no external update-check (updates via Nix)
    ./patches/f4-b-elevenlabs-killswitch.patch   # Klemen B: ElevenLabs egress dead regardless of key
    ./patches/f4-c-pulse-disable-default-active.patch # RedTeam (a) + LOS-recon: 6 egress modules default-off (voice/telegram/morning-brief + local_intelligence/airgradient-poll/memory-consolidation)
    ./patches/f4-d-atlas-no-graph-egress.patch # f4-d: Atlas graph makes no egress (Inference hard-kill) + tab off until inference is local
    ./patches/f4-e-atlas-unregister-event-hook.patch # f4-e: unregister AtlasEventCapture hook (Atlas off means off; overlay can only add, so it must be dropped here)
    ./patches/0029-fix-pulse-graceful-shutdown-on-sigterm.patch # F3 re-cut: Pulse graceful SIGTERM (no 60s hang / mid-op SIGKILL)
    ./patches/f-derived-watch-wire.patch    # f-derived-watch: wire DerivedWatch (inotify on-change regen) into pulse.ts loadModules
    ./patches/f-derived-watch-config.patch  # f-derived-watch: [derived_watch] enabled=true in base PULSE.toml
    ./patches/f-launcher-cwd-default.patch  # f-launcher-cwd: `lifeos` stays in cwd by default (dev-first); --claude-dir/-c opts into ~/.claude
    ./patches/f-mergesettings-preserve-hooks.patch # f-mergesettings: MergeSettings re-attaches hooks from canonical hooks/hooks.json (else user overlay → SessionStart array dropped 5→0)
    ./patches/f-pulse-unit-nixos-skip.patch # f-pulse-unit: on NixOS skip installer unit-gen; nix module owns com.lifeos.pulse.service (correct PATH — else jobs ENOENT /bin/bash)
    ./patches/f-incidents-retire.patch  # f-incidents-retire: retire the INCIDENTS narrative surface (4 write-paths severed)
    ./patches/f-private-zones.patch  # f-private-zones: declare private zones in a USER register; archive sweeps COUNT them but never QUOTE them (LIFEOS/TOOLS/PrivateZones.ts), and a Read/Grep/Glob PreToolUse lane refuses a field naming one. Narrated artifacts may cross, raw records may not. Bash deliberately out of scope. Modifies no upstream file.
    ./patches/f-verification-rule8.patch  # f-verification-rule8: rule 8 falsifier fidelity (MUST stay after f-incidents-retire — both touch algorithm-tab.ts)
    ./patches/f-projects-dormant.patch # f-projects-dormant: do not force-load USER/PROJECTS.md (unbounded growth → ~53% startup ctx); opt-in via manual uncomment, on-demand via ContextSearch
    ./patches/f-projects-no-memory-writes.patch # f-projects-no-mem-writes: retire memory machinery around PROJECTS.md (reviewer proposals/tier-b/GC/freshness) — companion to dormant
    ./patches/f-root-bun-types.patch  # f-root-bun-types: @types/bun as a devDependency of the shipped root package.json; ALSO passed to the root vendorTree, so the vendored node_modules and the delivered package.json agree
    ./patches/f-mergesettings-hooks-overlay.patch # f-mergesettings-hooks-overlay: compose LIFEOS/USER/CONFIG/hooks.user.json over official hooks.json (our hooks leave the official file → syncs cleanly, no B∩C)
    ./patches/f-inference-provider.patch # f-inference-provider: LIFEOS/USER/CONFIG/inference.conf (mode=anthropic-only | local-with-fallback | local-only + local server); the claude-code wrapper reads the mode exactly and routes every exec (anthropic-only = upstream path, no bun); OAuth never sent to the local server
    ./patches/f-inference-model-auto.patch # f-inference-model-auto: model=auto = the one model the local server lists at /v1/models (gate + Inference.ts); an ambiguous answer refuses, no answer = down
    ./patches/f-inference-classifier-model.patch # f-inference-classifier-model: optional model_classifier= in inference.conf → CLAUDE_CODE_AUTO_MODE_MODEL on the local target only (fast local classifier alias)
    ./patches/f-siri-retire.patch # f-siri-retire: Pulse no longer loads the Siri endpoint (tunnel-exposed; Agent SDK bypasses the claude gate)
  ];

  # `diff -ruN` cannot carry a mode, so f-private-zones' new hook lands 0644 while every
  # sibling hook is 0755. A hook registered as a `command` is exec'd directly: without +x it
  # fails with 126, which reads as a non-blocking hook ERROR, and the control is a silent
  # no-op. Measuring the dev copy hid this — the recipe was executable, the product was not.
  postPatch = ''
    chmod +x LifeOS/install/hooks/PrivateZoneEgressGuard.hook.ts
    chmod +x LifeOS/install/LIFEOS/TOOLS/PrivateZones.ts
  '';

  nativeBuildInputs = [ makeWrapper ];
  buildInputs = [ bun nodejs bash git claude-code ]; # electron/curl/jq dropped
  dontBuild = true;
  dontConfigure = true;
  # Ship the skill tree with upstream's portable `#!/usr/bin/env bun` shebangs intact.
  # Without this, stdenv's fixupPhase auto-runs patchShebangs over $out and rewrites
  # them to a builder store path (…/bun-X.Y.Z/bin/bun). That path dies on the next bun
  # bump + `nix-collect-garbage`, ENOENT-ing on-demand skill tools mid-run. env-bun
  # resolves against PATH and stays valid across bumps. The $out/bin/lifeos launcher is
  # substitute-pinned below (@bash@ → ${bash}), not shebang-patched, so it is unaffected.
  dontPatchShebangs = true;

  installPhase = ''
    runHook preInstall

    # 1) Store-copy the LifeOS skill+runtime payload.
    install -dm755 $out/share/lifeos
    cp -r LifeOS $out/share/lifeos/
    chmod -R u+w $out/share/lifeos

    # 1b) DerivedWatch — Linux event-driven regen module (launchd WatchPaths equivalent).
    # Not in upstream (macOS uses launchd); shipped by lifeos-nix, wired into pulse.ts
    # loadModules via the derived-watch patch. inotify + debounce, runs in the Pulse process.
    install -m 0644 ${./files/derived-watch.ts} \
      $out/share/lifeos/LifeOS/install/LIFEOS/PULSE/modules/derived-watch.ts

    # 1c) payload-sync — lifeos-nix store→live durability tool. Deploy is copy-missing-only,
    # so a rebuilt store never refreshes EXISTING live files; this classifies each and, with
    # --apply, deterministically syncs changes into ~/.claude (backup + verify). lifeos-nix-
    # specific (vanilla edits live directly, no store↔live split) → shipped, not patched.
    install -m 0755 ${./files/payload-sync.ts} \
      $out/share/lifeos/LifeOS/install/LIFEOS/TOOLS/payload-sync.ts

    # 1d) Root tsconfig — the tree ships ~600 .ts files that bun runs by stripping
    # types; without a config nothing type-checks them. Report-only by design.
    install -m 0644 ${./files/tsconfig.json} \
      $out/share/lifeos/LifeOS/install/tsconfig.json

    # 2) Place vendored node_modules per tree (bridged into $CFG at runtime).
    cp -r ${deps.root}      $out/share/lifeos/LifeOS/install/node_modules
    cp -r ${deps.pulse}     $out/share/lifeos/LifeOS/install/LIFEOS/PULSE/node_modules
    cp -r ${deps.obs}       $out/share/lifeos/LifeOS/install/LIFEOS/PULSE/Observability/node_modules
    cp -r ${deps.tools}     $out/share/lifeos/LifeOS/install/LIFEOS/TOOLS/node_modules
    cp -r ${deps.tokenxray} $out/share/lifeos/LifeOS/install/LIFEOS/TOOLS/TokenXray/node_modules
    # Skill-tool trees that run in-place (7.40.4 vendor pass — Evals + Prompting tools import deps directly).
    cp -r ${deps.evals}     $out/share/lifeos/LifeOS/install/skills/Evals/node_modules
    cp -r ${deps.prompting} $out/share/lifeos/LifeOS/install/skills/Prompting/Templates/Tools/node_modules
    chmod -R u+w $out/share/lifeos

    # 2b) Build the Observability dashboard → static export (out/), fully offline
    # (proven: the build exits 0 inside a deny-all netns). The SWC native binary is
    # vendored, there is no next/font/google fetch, telemetry is disabled. Pin the
    # build ID — upstream's Date.now()-based generateBuildId would make the output
    # non-reproducible — and drop the .next cache so only the static `out/` ships.
    substituteInPlace $out/share/lifeos/LifeOS/install/LIFEOS/PULSE/Observability/next.config.ts \
      --replace-fail 'build-''${Date.now()}' 'build-lifeos'
    ( cd $out/share/lifeos/LifeOS/install/LIFEOS/PULSE/Observability
      export HOME=$TMPDIR NEXT_TELEMETRY_DISABLED=1 PATH=${nodejs}/bin:${bun}/bin:$PATH
      # Run next's JS entrypoint directly with store node — the vendored `.bin/next`
      # shebang is `/usr/bin/env node`, which the pure build sandbox lacks, and we
      # deliberately do NOT patchShebangs the shipped tree (would pin builder refs).
      ${nodejs}/bin/node node_modules/next/dist/bin/next build
      rm -rf .next tsconfig.tsbuildinfo )

    # 3) Editor-junk / broken-symlink / *.orig strip (retained from v5.0).
    find $out/share/lifeos -type d -name '.cursor' -exec rm -rf {} + 2>/dev/null || true
    find $out/share/lifeos -xtype l -delete 2>/dev/null || true
    find $out/share/lifeos -name '*.orig' -delete 2>/dev/null || true

    # 3b) Normalize bash shebangs to env-portable form (companion to dontPatchShebangs +
    # the upstream `#!/usr/bin/env bun` policy). NixOS has NO /bin/bash; upstream ships some
    # .sh with `#!/bin/bash`, which ENOENTs for DIRECTLY-executed scripts (ContextReduction.hook.sh
    # via CC hook, LIFEOS_StatusLine.sh via statusLine). /usr/bin/env is guaranteed and bash is on
    # the CC-inherited PATH (more reliable than the env-bun already trusted). Scope *.sh only —
    # `#!/bin/bash` also appears in Fabric pattern DATA (content, never executed). Cross-platform safe
    # (macOS keeps working). Council-ratified 2026-08-24 (#1: sed + loud-fail assertion).
    find $out/share/lifeos -type f -name '*.sh' \
      -exec sed -i '1s@^#!/bin/bash$@#!/usr/bin/env bash@' {} +
    # Loud fail-safe: fail the build if any executed .sh still ships a dead /bin/bash shebang.
    # errexit-independent (explicit `exit 1`, NOT `! grep` — bash exempts `!`-negation from set -e),
    # and LINE-1 scoped to match the sed above (an unanchored grep would false-fail on a `#!/bin/bash`
    # that legitimately appears mid-file, e.g. a heredoc that emits a bootstrap script).
    bad=$(find $out/share/lifeos -type f -name '*.sh' \
      -exec sh -c 'head -1 "$1" | grep -q "^#!/bin/bash$" && echo "$1"; true' _ {} \; || true)
    if [ -n "$bad" ]; then
      echo "ERROR: dead /bin/bash shebang survived normalization (NixOS has no /bin/bash):" >&2
      printf '%s\n' "$bad" >&2
      exit 1
    fi

    # 3c) MANIFEST.sha256 — official-file fingerprints for payload-sync A/C detection (B2).
    # payload-sync distinguishes official files (safe to sync store→live) from ours (leave/
    # merge) by hash: on the list → official, off it → ours. Comprehensive: EVERY shipped
    # payload file EXCEPT vendored deps, generated build output, and the user-data zone
    # (USER/MEMORY are scaffolded per-install, never synced). MUST be the last payload
    # mutation so hashes reflect the final bytes (post-shebang-normalization). Reproducible:
    # %P (no leading ./) + LC_ALL=C sort → stable order; standard `sha256sum` format (-c verifiable).
    ( cd $out/share/lifeos/LifeOS/install
      find . -type f \
        ! -path '*/node_modules/*' ! -path '*/Observability/out/*' ! -path '*/.next/*' \
        ! -path './USER/*' ! -path '*/USER/*' ! -path '*/MEMORY/*' \
        ! -name MANIFEST.sha256 \
        -printf '%P\n' | LC_ALL=C sort | xargs sha256sum > MANIFEST.sha256 )

    # 3d) Packaging-version marker = the SYNC trigger, DISTINCT from LIFEOS/VERSION (the UPSTREAM
    # version freeze-guard/upgrade tooling read). The whole point of payload-sync is delivering
    # packaging fixes (.N bumps) that do NOT move upstream VERSION — so the launcher gates auto-sync
    # on THIS file, not VERSION. Written AFTER the manifest ⇒ not fingerprinted; launcher-owned,
    # never synced (payload-sync excludes it via LAUNCHER_OWNED). `echo -n` matches the launcher's
    # newline-free `printf '%s'` write so cat-compares are exact.
    echo -n "${version}" > $out/share/lifeos/LifeOS/install/LIFEOS/.pkg-version

    # 4) The `lifeos` launcher on PATH (no rc mutation, no alias).
    install -dm755 $out/bin
    cat > $out/bin/lifeos << 'WRAP'
    #!@bash@/bin/bash
    set -euo pipefail
    export PATH="@bun@/bin:@nodejs@/bin:@git@/bin:@claude-code@/bin:$PATH"
    export NEXT_TELEMETRY_DISABLED=1
    SKILL="@out@/share/lifeos/LifeOS"
    CFG="''${CLAUDE_CONFIG_DIR:-$HOME/.claude}"
    WANT="$(cat "$SKILL/install/LIFEOS/VERSION")"
    MARKER="$CFG/LIFEOS/VERSION"
    # Sync trigger = packaging version (moves on every .N fix), NOT upstream VERSION (rarely moves).
    PKG_WANT="$(cat "$SKILL/install/LIFEOS/.pkg-version" 2>/dev/null || echo "$WANT")"
    PKG_MARKER="$CFG/LIFEOS/.pkg-version"

    # FREEZE-GUARD: refuse a pre-7.x PAI/LifeOS tree (structurally protects a 5.0.0 dev box).
    if [ -e "$CFG/.pai-version" ] || [ -d "$CFG/PAI" ]; then
      echo "lifeos: refusing — a pre-7.x PAI/LifeOS tree exists at $CFG (install would clobber it)." >&2
      exit 3
    fi

    bridge_node_modules() {
      ln -sfn "$SKILL/install/node_modules"                            "$CFG/node_modules"
      ln -sfn "$SKILL/install/LIFEOS/PULSE/node_modules"               "$CFG/LIFEOS/PULSE/node_modules"
      ln -sfn "$SKILL/install/LIFEOS/PULSE/Observability/node_modules" "$CFG/LIFEOS/PULSE/Observability/node_modules"
      ln -sfn "$SKILL/install/LIFEOS/TOOLS/node_modules"               "$CFG/LIFEOS/TOOLS/node_modules"
      ln -sfn "$SKILL/install/LIFEOS/TOOLS/TokenXray/node_modules"     "$CFG/LIFEOS/TOOLS/TokenXray/node_modules"
      # In-place skill trees whose .ts import deps directly (7.40.4 vendor pass). Bridged
      # here so their vendored node_modules resolve offline — DeployCore's per-tree install
      # is neutralized (f2 step e), so this symlink is the sole delivery path.
      ln -sfn "$SKILL/install/skills/Evals/node_modules"                     "$CFG/skills/Evals/node_modules"
      ln -sfn "$SKILL/install/skills/Prompting/Templates/Tools/node_modules" "$CFG/skills/Prompting/Templates/Tools/node_modules"
    }

    install_core() {
      bun "$SKILL/Tools/DeployCore.ts"      --skill-root "$SKILL" --config-root "$CFG" --apply
      bun "$SKILL/Tools/ScaffoldUser.ts"    --skill-root "$SKILL" --config-root "$CFG" --apply
      bun "$SKILL/Tools/LinkUser.ts"        --skill-root "$SKILL" --config-root "$CFG" --apply
      [ -e "$CFG/CLAUDE.md" ] || install -m 0644 "$SKILL/install/CLAUDE.template.md" "$CFG/CLAUDE.md"
      bun "$SKILL/Tools/InstallSettings.ts" --skill-root "$SKILL" --config-root "$CFG" --apply
      bun "$SKILL/Tools/InstallHooks.ts"    --skill-root "$SKILL" --config-root "$CFG" --apply
      bun "$SKILL/Tools/ActivateImports.ts" --skill-root "$SKILL" --config-root "$CFG" --apply
      bridge_node_modules
      bun "$SKILL/Tools/DeployComponents.ts" --config-root "$CFG" --components statusline,tooltips,spinnerverbs,agents,commands --apply || true
      # Files copied out of the store keep its read-only 444 mode; BOTH write targets —
      # the config-root and the XDG user-config dir ScaffoldUser populates (95 files incl.
      # LIFEOS_CONFIG.toml + CREDENTIALS) — must be user-writable, or config edits and
      # ActivateImports' CLAUDE.md rewrite EACCES. chmod -R ignores symlinks, so the
      # store node_modules bridges stay untouched.
      USERCFG="''${LIFEOS_CONFIG_DIR:-$HOME/.config/LIFEOS}"
      chmod -R u+w "$CFG"
      [ -d "$USERCFG" ] && chmod -R u+w "$USERCFG" || true
      bash "$CFG/LIFEOS/PULSE/manage.sh" install || true
      bun "$CFG/LIFEOS/TOOLS/Doctor.ts" decline voice      || true
      bun "$CFG/LIFEOS/TOOLS/Doctor.ts" decline cloudflare  || true
      bun "$CFG/LIFEOS/TOOLS/Doctor.ts"                     || true
    }

    if [ ! -f "$MARKER" ]; then
      install_core
    elif [ "$(cat "$PKG_MARKER" 2>/dev/null || echo none)" != "$PKG_WANT" ]; then
      echo "lifeos: package updated ($(cat "$PKG_MARKER" 2>/dev/null || echo none) -> $PKG_WANT)."
      # Auto-sync store→live (payload-sync): overwrite official-stale files (backup+verify+atomic),
      # never touch ours (REVIEW → surfaced durably). Council-designed success-gate: MARKER advances
      # to WANT ONLY on sync exit 0; a failed/timed-out/skipped sync leaves MARKER stale so the NEXT
      # launch retries (no bash retry loop — stale MARKER IS the retry). flock so two launches don't
      # race; 30s wall-clock budget; LIFEOS_SKIP_SYNC=1 escape hatch. The `exec` below ALWAYS fires —
      # a broken sync must never make LifeOS unlaunchable (degraded > dead).
      if [ "''${LIFEOS_SKIP_SYNC:-}" = "1" ]; then
        echo "  LIFEOS_SKIP_SYNC=1 — auto-sync skipped; MARKER left stale (retries next launch)." >&2
      elif ( flock -n 9 || exit 99
             timeout 30 bun "$SKILL/install/LIFEOS/TOOLS/payload-sync.ts" --new "$SKILL/install" --live "$CFG" --apply
           ) 9>"$CFG/LIFEOS/.payload-sync.lock"; then
        # Guarded: a MARKER-write failure (read-only/full disk) must NOT abort the wrapper under
        # set -e before the exec below — leave MARKER stale (retries next launch) and launch anyway.
        { printf '%s' "$PKG_WANT" > "$PKG_MARKER" && echo "  sync ok → pkg-marker advanced to $PKG_WANT"; } \
          || echo "  sync ok but pkg-marker write failed — left stale; retries next launch." >&2
      else
        rc=$?
        [ "$rc" = 99 ] && echo "  another launch holds the sync lock — skipped; it will advance MARKER." >&2 \
                       || echo "  sync incomplete (rc=$rc) — MARKER left stale; retries next launch." >&2
      fi
      timeout 20 bun "$CFG/LIFEOS/TOOLS/LifeosUpgrade.ts" --dry-run 2>/dev/null || true
    fi

    exec bun "$CFG/LIFEOS/TOOLS/lifeos.ts" -s "$CFG/LIFEOS/LIFEOS_SYSTEM_PROMPT.md" "$@"
    WRAP
    substituteInPlace $out/bin/lifeos \
      --replace '@bash@' "${bash}" \
      --replace '@bun@' "${bun}" \
      --replace '@nodejs@' "${nodejs}" \
      --replace '@git@' "${git}" \
      --replace '@claude-code@' "${claude-code}" \
      --replace '@out@' "$out"
    chmod +x $out/bin/lifeos

    runHook postInstall
  '';

  meta = with lib; {
    description = "LifeOS — the Life Operating System, packaged for Nix (privacy-hardened, reproducible)";
    homepage = "https://ourlifeos.ai/";
    changelog = "https://github.com/danielmiessler/LifeOS/releases/tag/v${finalAttrs.version}";
    license = with licenses; [ mit agpl3Only ]; # MIT LifeOS + AGPL packaging
    platforms = [ "x86_64-linux" ];              # hash is x86_64-linux-specific; friend is NixOS
    mainProgram = "lifeos";
  };
})
