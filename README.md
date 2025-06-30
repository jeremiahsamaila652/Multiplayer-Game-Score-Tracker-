# 🎮 Multiplayer Game Score Tracker

A Clarity smart contract for tracking scores across multiplayer games on the Stacks blockchain. Perfect for tournaments, competitions, and collaborative gaming experiences! 🏆

## ✨ Features

- 🎯 **Game Creation**: Create custom games with configurable player limits
- 👥 **Player Management**: Join/leave games with real-time tracking  
- 📊 **Score Tracking**: Submit and update scores during active games
- 🏅 **Leaderboards**: Automatic ranking and winner determination
- 🎮 **Game States**: Manage game lifecycle (created → active → ended)
- 📈 **Statistics**: View detailed game stats and player performance

## 🚀 Quick Start

### Creating a Game

```clarity
(contract-call? .multiplayer-game-score-tracker create-game "Epic Tournament" u10)
```

### Joining a Game

```clarity
(contract-call? .multiplayer-game-score-tracker join-game u1)
```

### Starting a Game

```clarity
(contract-call? .multiplayer-game-score-tracker start-game u1)
```

### Submitting Scores

```clarity
(contract-call? .multiplayer-game-score-tracker submit-score u1 u850)
```

### Ending a Game

```clarity
(contract-call? .multiplayer-game-score-tracker end-game u1)
```

## 📋 Game Workflow

1. 🎲 **Create** - Game creator sets up a new game with name and max players
2. 🔗 **Join** - Players join the game (minimum 2 required to start)
3. ▶️ **Start** - Creator activates the game for score submissions
4. 🎯 **Play** - Players submit their scores during active gameplay
5. 🏁 **End** - Creator ends the game and winner is determined

## 🔍 Read-Only Functions

### Get Game Information
```clarity
(contract-call? .multiplayer-game-score-tracker get-game u1)
```

### Check Player Score
```clarity
(contract-call? .multiplayer-game-score-tracker get-player-score u1 'SP1234...)
```

### View Leaderboard
```clarity
(contract-call? .multiplayer-game-score-tracker get-game-leaderboard u1)
```

### Get Player's Games
```clarity
(contract-call? .multiplayer-game-score-tracker get-player-games 'SP1234...)
```

### View Active Games
```clarity
(contract-call? .multiplayer-game-score-tracker get-active-games)
```

### Get Game Statistics
```clarity
(contract-call? .multiplayer-game-score-tracker get-game-stats u1)
```

## 🎮 Game States

- **created** 🆕 - Game exists, players can join
- **active** ⚡ - Game in progress, players can submit scores  
- **ended** 🏁 - Game finished, winner determined

## 🔧 Configuration

- **Max Players**: 1-20 players per game
- **Max Score**: Up to 1,000,000 points
- **Player Limit**: Each player can join up to 50 games
- **Leaderboard**: Top 20 scores tracked per game

## 🛡️ Security Features

- Only game creators can start/end games
- Players can only submit scores to games they've joined
- Scores can only be submitted during active games
- Automatic validation of all inputs and game states

## 📊 Data Structures

### Game Data
- Creator address
- Game name (up to 50 characters)
- Player count and limits
- Current state and timestamps
- Winner information

### Player Data  
- Individual scores per game
- Join and update timestamps
- Game participation history

### Leaderboard
- Real-time ranking by score
- Automatic winner determination
- Historical performance tracking

## 🎯 Use Cases

- 🏆 **Esports Tournaments** - Track competitive gaming scores
- 🎲 **Board Game Nights** - Digital scorekeeping for physical games
- 🎮 **Gaming Communities** - Organize community competitions
- 📚 **Educational Quizzes** - Gamify learning with score tracking
- 🏃 **Fitness Challenges** - Track progress in group activities

## 🧪 Testing

Run tests with Clarinet:

```bash
clarinet test
```

## 🚀 Deployment

Deploy to testnet/mainnet:

```bash
clarinet deploy --testnet
```

## 📄 License

MIT License - Build amazing games! 🌟
