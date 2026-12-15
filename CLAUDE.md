# CardPick

Solo iOS final project for CSC 660/680 at San Francisco State University.

- **Developer:** Krish Adya
- **Repository:** https://github.com/krishadya/CardPick.git

## Project overview

CardPick is an iOS application that helps users choose the best credit card they already own for a particular purchase, based on rewards, cashback and card benefits.

The app must **never** collect or store real credit card numbers or banking credentials.

## Technology stack

- Swift
- SwiftUI
- SwiftData
- Swift Testing
- Native Apple frameworks only (no external dependencies without approval)

## Project structure

- `CardPick/`: app target (SwiftUI views, SwiftData models, assets)
- `CardPickTests/`: unit tests (Swift Testing)
- `CardPickUITests/`: UI tests
- `CardPick.xcodeproj/`: Xcode project (scheme: `CardPick`)

## Build and test

```bash
xcodebuild -project CardPick.xcodeproj -scheme CardPick -destination 'platform=iOS Simulator,name=iPhone 18 Pro' build
```

```bash
xcodebuild -project CardPick.xcodeproj -scheme CardPick -destination 'platform=iOS Simulator,name=iPhone 18 Pro' test
```

## Current status

Project setup only. No application features have been implemented yet. Requirements, proposal, wireframes and design will be finalized before implementation begins.

## Permanent development rules

- Work incrementally in small, manageable steps.
- Commit and push to GitHub after every small, verified working change.
- Use meaningful and accurate commit messages.
- Build and run relevant tests after each implementation step.
- Fix build errors before proceeding.
- Never force-push or rewrite Git history.
- Never commit secrets, credentials or unnecessary generated files.
- Do not introduce external dependencies without the developer's approval.
- Do not make major feature, architecture or design decisions without discussing them with the developer first.
- Do not implement unrequested features.
- Keep the code clean, modular, maintainable and understandable for a university student.
- Explain completed changes in simple language so the developer can understand and demonstrate the code.
- Keep documentation accurate and disclose AI assistance.
- Never claim a feature is complete if it has not been implemented and verified.
- Stop after completing the requested task and wait for the next instructions.
