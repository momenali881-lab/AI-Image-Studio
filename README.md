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

## Multi-engine roadmap

The Android client now exposes an engine selector:
- **SDXL on Kaggle** is the currently connected engine and uses the existing authenticated-compatible image-to-image endpoint.
- **ComfyUI** is shown as a planned open-source workflow backend for inpainting, ControlNet, and other graph-based pipelines. It is not connected by this UI change alone.
- **GPT Image 2.5** (Sunburst/Flare) is a paid hosted provider and must be called through a secure server-side adapter. Never place an OpenAI API key in the Android app.
- **Seedream 4.5** is a paid hosted provider. A Vercel AI Gateway listing currently advertises $0.04 per output image; actual cost depends on the selected provider and its current terms.

The GPT Image and Seedream choices are currently informational placeholders; generation is intentionally blocked until secure server-side adapters, provider credentials, pricing disclosure, and policy checks are implemented. The app does not bypass provider safety systems. Provider availability and content rules vary; do not assume NSFW support.

## Privacy and security

Do not embed provider secrets in the APK or store them in client-side preferences. Paid-provider calls should go through a backend that keeps credentials server-side, applies per-user quotas, validates uploads, and returns a cost estimate/confirmation before submitting a billable job.
