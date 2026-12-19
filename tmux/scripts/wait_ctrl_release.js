// macOS only; run with osascript -l JavaScript.
//   wait_ctrl_release.js        exits once Ctrl is no longer held
//   wait_ctrl_release.js held   prints true or false
ObjC.import('CoreGraphics');
ObjC.import('Foundation');

const COMBINED_SESSION_STATE = 0; // kCGEventSourceStateCombinedSessionState
const CONTROL_MASK = 0x40000; // kCGEventFlagMaskControl

function ctrlHeld() {
  return ($.CGEventSourceFlagsState(COMBINED_SESSION_STATE) & CONTROL_MASK) !== 0;
}

function run(argv) {
  if (argv[0] === 'held') return ctrlHeld();
  while (ctrlHeld()) $.NSThread.sleepForTimeInterval(0.01);
}
