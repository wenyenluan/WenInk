# WenInk design and pre-implementation review

Local Git fork of OpenVanilla/McBopomofo at 154a553. The upstream Xcode 26+ installer uses Python 3.9+, a nib, AppDelegate, IMKServer and a Swift InputMethodController. KeyHandler.mm drives the Mandarin reading buffer and Gramambular2 reading grid over memory-mapped McBopomofoLM data. InputState and CandidateKit control marked text and selection. Conversion can occur in the model or at insertText. AppDelegate checks for updates via URLSession. Dictionary services, phrase hooks, and the original installer carry dependencies or side effects outside this scope.

## Phase 1 target

The local machine has Apple Command Line Tools and no full Xcode. Build a separate nib-free AppKit and InputMethodKit executable using Swift 5 language mode, Clang C++20, make, Python 3.9+, and the upstream data.txt compiler. Reuse the engine through a minimal Objective-C++ adapter and reuse OpenCC from upstream's SwiftyOpenCC dependency. Resolve dependencies at build time only. Keep upstream sources and notices intact. Never run the upstream installer or Data _install.

Use one IMK controller session per client, one grid per session and a local candidate panel. Only committed text passes through OpenCC. Direct English input passes to the client. Settings store output mode and optional per-client overrides. Load only manually authored local phrases. Exclude update checks, URL lookups, hooks, service providers, learning, diagnostic collectors and upstream preferences from the target. No keyboard monitors or Secure Input changes.

## Implemented build

Run `bash Yen/build.sh` at the fork root with Apple Command Line Tools, Swift 6.x, the macOS SDK, Bash, make, Python 3.9+, plutil, codesign and ditto. Verified on arm64 macOS 27.3 with Swift 6.4.2. The deployment target is 13.0. Older OS releases and Intel builds are untested. Local development uses ad hoc signing. A fresh build needs no network. Selected OpenCC C++ sources, Marisa, and dictionary assets are vendored under Yen/OpenCC. Commit IDs and license texts are in Yen/Notices. No SwiftPM resolution or separate OpenCC installation is required.

The signed bundle is staged in a temporary folder and archived in .yen-build/WenInk.zip to keep Finder metadata in synced workspaces out of the signature. The installer lives next to the archive. Build output includes the engine, notices, two OpenCC dictionaries and a filtered copy of the stock model. filter.py drops entries containing a character whose OpenCC reverse mapping excludes itself. Ambiguous shared forms remain. Custom phrases are trusted as written.

Yen/main.swift starts IMKServer. Controller.swift receives focused client events, updates marked text, displays candidates and calls insertText. Session.swift owns transient composition, selection and the commit boundary. Engine.mm wraps upstream StandardLayout, ReadingGrid, McBopomofoLM and the OpenCC t2s segmentation and phrase-first conversion chain. The converter uses fixed bundle paths. The client receives unmodified keystrokes in ABC mode. Addresses embedded in converted text use a protective pattern for common URL and mail forms, not a full RFC parser.

The app and TIS source use local.yen.inputmethod.WenInk. The Zhuyin mode adds .Zhuyin. The server uses WenInk_1_Connection. Standard defaults in the app domain store output.default and optional output.app.<bundle ID> flags. No history or adaptive phrase writes. The only user file read is ~/Library/Application Support/WenInk/UserPhrases.txt. Neither the original app nor its preferences are migration sources.

## Verification

The build runs --test in a separate test executable before linking the smaller release executable. Native objects are built in a fresh temporary directory to avoid duplicate object files. Run `bash Yen/verify.sh` after building for isolated installation, upgrade, signature verification and a GUI-session IMK smoke test. This uses a temporary HOME and checks IMKServer initialization and controller class lookup. It does not exercise live text delivery. It does not register a TIS source or send keystrokes to another app. Real client behavior requires the manual matrix.
