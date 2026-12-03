# AI Image Studio

An open-source Android image-to-image client built with Flutter. The app connects to a user-operated AUTOMATIC1111-compatible Stable Diffusion WebUI API. It does not include paid APIs, subscriptions, or bundled model weights.

## Important: free GPU hosting

The Android app is free and open source. A permanently available, unlimited cloud GPU is not realistically available for free. Free notebook providers may offer temporary GPU sessions with quotas, idle timeouts, and changing availability. Run a compatible image-generation server in a notebook session you control, expose its API securely, then enter that temporary endpoint in the app. Never publish an unauthenticated generation endpoint or commit API keys.

## Requirements

- Flutter stable SDK
- Android SDK (GitHub Actions workflow builds a debug APK)
- A running AUTOMATIC1111-compatible API server with `--api` enabled and `/sdapi/v1/img2img` available

## Run

```bash
flutter pub get
flutter run
```

In the app, open Settings and enter your server base URL (for example, a private HTTPS tunnel URL). Optionally enter an API key if your reverse proxy requires one. Use HTTPS; do not expose a GPU notebook directly to the public internet without authentication.

## Content and consent

The app provides a content-mode preference, but the actual output is controlled by the model and server configuration. Use only images you own or have permission to edit. Do not create or distribute sexual images of minors, non-consensual intimate imagery, or deceptive sexual depictions of real people. Respect provider terms and local law.

## License

MIT. Model weights and third-party services have their own licenses and terms; this repository does not redistribute model weights.
