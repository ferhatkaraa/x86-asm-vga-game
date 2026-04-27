# 320x200 Mouse Click Game

A classic DOS-based mouse clicking game written in x86 assembly language using TASM (Turbo Assembler). The game features a moving square that the player must click on to score points within a time limit.

## 🎮 Game Description

This is a real-time mouse clicking game where players must click on a moving blue square to earn points. The square moves randomly around the screen and changes direction when it hits the edges or when clicked successfully.

### Game Rules
- **Time Limit**: 60 seconds per game
- **Scoring**: +10 points for each successful click
- **Win Condition**: Reach 100 points (10 successful clicks)
- **Difficulty**: The square gets smaller and moves faster with each successful hit
- **Controls**: Left mouse click to target the square, ESC key to exit

## 🚀 Features

- **Real-time Graphics**: VGA 320x200 resolution with 256 colors
- **Mouse Support**: Full mouse input handling with cursor tracking
- **Dynamic Difficulty**: Progressive difficulty increase as you score
- **Random Movement**: Unpredictable square movement patterns
- **Boundary Detection**: Square bounces off screen edges
- **HUD Display**: Real-time score and remaining time display
- **Game States**: Win/lose conditions with appropriate messages

## 📋 System Requirements

- **Operating System**: MS-DOS or DOS-compatible environment
- **Processor**: 8086 or higher (x86 compatible)
- **Graphics**: VGA card supporting 320x200 256-color mode
- **Input**: Mouse driver required
- **Memory**: Minimal RAM requirements (DOS era specifications)

## 🛠️ Technical Details

### Architecture
- **Assembly Language**: x86 assembly (TASM syntax)
- **Memory Model**: Small memory model
- **Graphics Mode**: VGA mode 13h (320x200, 256 colors)
- **Mouse Interface**: DOS interrupt 33h
- **Timer**: BIOS interrupt 1Ah (18.2 ticks/second)

### Key Components

#### Data Structures
- Game state variables (position, score, timing)
- Mouse coordinate tracking
- Movement direction and step counting
- Message strings for user interface

#### Core Functions
- `main_loop`: Primary game loop with input handling
- `draw_square`: VGA graphics rendering
- `process_click`: Mouse click detection and scoring
- `move_square_random`: Movement logic with boundary detection
- `update_elapsed`: Time tracking using BIOS timer

#### Graphics System
- Direct VGA memory access (segment A000h)
- Pixel-level rendering for the game square
- Real-time screen clearing and redrawing
- HUD overlay for game information

## 📦 Installation & Running

### Prerequisites
1. DOS environment (DOSBox recommended for modern systems)
2. Mouse driver installed
3. TASM assembler (for source compilation)

### Quick Start
1. **Using DOSBox** (recommended):
   ```bash
   # Mount the game directory
   mount c c:\path\to\mygame
   c:
   
   # Run the game
   mygame.exe
   ```

2. **Using the provided batch file**:
   ```bash
   run_mygame_dosbox.bat
   ```

### Compilation (from source)
If you want to compile the assembly source:
```bash
# Assemble the code
tasm mygame.asm
# Link the object file
tlink mygame.obj
```

## 🎯 How to Play

1. **Start the Game**: Run `mygame.exe` in DOS
2. **Objective**: Click the blue moving square with your mouse
3. **Scoring**: Each successful click adds 10 points
4. **Winning**: Reach 100 points before time runs out
5. **Challenge**: The square gets smaller and faster as you progress
6. **Exit**: Press ESC key anytime to quit

### Strategy Tips
- Anticipate the square's movement direction
- Click quickly but accurately
- The square changes direction when it hits edges
- Each successful hit makes the next one harder

## 🔧 Configuration

### Game Constants (in source code)
- `GAME_TICKS`: Time limit (1092 ticks = 60 seconds)
- `square_size`: Initial square size (50 pixels)
- `delay_val`: Initial movement speed (250 loops)
- `HUD_TOP`: Height of the information display area

### Adjustable Parameters
- Time limit can be modified by changing `GAME_TICKS`
- Initial difficulty through `square_size` and `delay_val`
- Screen boundaries for movement constraints

## 🐛 Troubleshooting

### Common Issues
1. **Mouse not working**: Ensure mouse driver is loaded before starting
2. **Graphics problems**: Verify VGA compatibility and DOSBox settings
3. **Performance issues**: Adjust CPU cycles in DOSBox if running too fast/slow

### DOSBox Configuration
Recommended DOSBox settings for optimal performance:
```
cycles=auto
fullscreen=false
output=overlay
```

## 📝 Development Notes

### Code Structure
- **Segmented Memory Architecture**: Small memory model with separate code/data segments
- **Interrupt-driven I/O**: Uses DOS and BIOS interrupts for system services
- **Procedural Programming**: Modular function design with clear separation of concerns
- **Real-time Constraints**: Optimized for smooth 60 FPS gameplay

### Technical Highlights
- Direct VGA memory manipulation for performance
- Efficient collision detection algorithms
- Random number generation using system timer
- State machine design for game flow control

## 📄 File Structure

```
mygame/
├── mygame.asm          # Main assembly source code
├── mygame.exe          # Compiled executable
├── run_mygame_dosbox.bat  # DOSBox launch script
├── README.md           # This documentation
├── Proje Raporu.docx  # Project report (Turkish)
└── Proje Raporu.pdf   # Project report (PDF)
```

## 🤝 Contributing

This is a retro gaming project showcasing assembly language programming. Feel free to:
- Study the code for learning assembly language
- Modify game parameters for different difficulty levels
- Add new features like sound effects or multiple levels
- Port to other assembly assemblers (MASM, NASM)

## 📜 License

This project is provided for educational purposes. Feel free to use and modify the code for learning and experimentation.

## 🙏 Acknowledgments

- Classic DOS game development techniques
- VGA graphics programming references
- TASM assembler documentation
- DOSBox team for preserving DOS gaming environment

---

**Happy Gaming! 🎮** 

*Experience the nostalgia of DOS-era gaming with this handcrafted assembly language masterpiece.*
