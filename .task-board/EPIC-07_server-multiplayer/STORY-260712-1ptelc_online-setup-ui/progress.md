# Progress — Online setup option

- Status: done
- PlayerSetupView: 3rd mode "Online" + OnlineSetupView (room-code entry -> MultiplayerEffect.startRelaySession(room:), then a lobby reusing the transport-agnostic lobby state + Start Match/Leave callbacks). Saga swaps onto the relay engine and enters the shared lobby/match flow. iOS+macOS green; Online card visually confirmed.
