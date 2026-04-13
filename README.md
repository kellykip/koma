# Mwizi - The Thief Escape Game

A minimalist black and white endless runner game built with Flutter for Android and iOS.

## Game Description

**Mwizi** (Swahili for "thief") is a 2D endless runner where you play as a thief trying to escape from the police. The game features:

- **Minimalist Black & White Design**: Clean, monochromatic visual style
- **Dynamic News Backdrop**: Real-time news headlines displayed as banners on buildings
- **Multiple Characters**: Choose from 4 different thieves (2 male, 2 female) with unique stats
- **Endless Gameplay**: No levels - difficulty increases progressively
- **Obstacles**: Jump over cars, trash bags, barrels, and barriers
- **Collectibles**: Gather gold bars and dollar bills to increase your score
- **Controls**: Run, jump, crawl, and move left/right

## Features

### Characters
- **Shadow** (Male) - Balanced speed and jump
- **Ghost** (Male) - Faster but lower jump
- **Phantom** (Female) - Balanced with higher jump
- **Wraith** (Female) - Fastest with moderate jump

### Gameplay Mechanics
- **Running**: Automatic forward movement
- **Jumping**: Tap ↑ to jump over obstacles
- **Crawling**: Hold ↓ to crawl under certain obstacles
- **Movement**: Use ← → to adjust position
- **Scoring**: Collect gold bars (+100) and dollar bills (+50)

### Difficulty Progression
- Police presence increases over time
- Obstacles become more frequent
- Game speed gradually increases
- Score multiplier based on performance

### News Integration
- Live news headlines from around the world
- English-only content
- Displayed as scrolling ticker and building banners
- Updates every 30 seconds

## Installation

### Prerequisites
- Flutter SDK (>=3.0.0 <4.0.0)
- Android Studio / Xcode for mobile development
- Device or emulator

### Setup

1. Clone the repository:
```bash
cd /workspace
```

2. Install dependencies:
```bash
flutter pub get
```

3. Run on device/emulator:
```bash
flutter run
```

### Build for Production

#### Android
```bash
flutter build apk --release
# or for app bundle
flutter build appbundle --release
```

#### iOS
```bash
flutter build ios --release
```

## Controls

### Mobile
- **Left Arrow Button**: Move left
- **Right Arrow Button**: Move right
- **Up Arrow Button**: Jump
- **Down Arrow Button**: Crawl

### Keyboard (if supported)
- **Arrow Keys**: Movement and actions

## Game Structure

```
lib/
├── main.dart          # Main game code
assets/
├── images/            # Game sprites (procedurally generated)
└── fonts/             # Custom fonts (if any)
```

## Dependencies

- `http`: For fetching news headlines
- `html`: For parsing HTML content from news sources
- `shared_preferences`: For saving high scores
- `audioplayers`: For sound effects (optional)

## Future Enhancements

- Power-ups (speed boost, invincibility, magnet)
- Different environments (city, suburbs, industrial)
- Achievement system
- Leaderboards
- Sound effects and background music
- More character customization
- Daily challenges
- Social sharing

## License

This project is open source and available for educational purposes.

## Credits

Developed as a demonstration of Flutter game development capabilities.
