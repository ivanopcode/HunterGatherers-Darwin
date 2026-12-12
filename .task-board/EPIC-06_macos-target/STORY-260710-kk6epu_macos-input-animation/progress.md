# Progress — Phase 2 input + animation

- Status: in_progress (implemented; pending interactive tuning)
- BoardGestureView: NSViewRepresentable backend — magnify=zoom, scroll=pan, scroll+opt/cmd=zoom, click-drag=pan; anchor math shared via BoardGestureMath.
- DisplayLinkView: NSView.displayLink(target:selector:) (macOS 14+).
- Compiles + launches (ad-hoc smoke). No click-through conflict (gestureLayer below interactive overlays).
- TODO: tune scroll direction/sensitivity + click-drag against real trackpad/mouse; consider +/- keyboard zoom.
