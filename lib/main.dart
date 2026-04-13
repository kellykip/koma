import 'package:flutter/material.dart';
import 'dart:async';
import 'dart:math' as math;
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:html/parser' as parser;

void main() {
  runApp(const MwiziGame());
}

class MwiziGame extends StatelessWidget {
  const MwiziGame({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Mwizi',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        primarySwatch: Colors.grey,
      ),
      home: const GameScreen(),
    );
  }
}

// Character models
enum CharacterType { thiefMale1, thiefMale2, thiefFemale1, thiefFemale2 }

class Character {
  final CharacterType type;
  final String name;
  final double speed;
  final double jumpHeight;
  
  const Character({
    required this.type,
    required this.name,
    required this.speed,
    required this.jumpHeight,
  });
}

final List<Character> characters = [
  const Character(type: CharacterType.thiefMale1, name: 'Shadow', speed: 1.0, jumpHeight: 1.0),
  const Character(type: CharacterType.thiefMale2, name: 'Ghost', speed: 1.1, jumpHeight: 0.9),
  const Character(type: CharacterType.thiefFemale1, name: 'Phantom', speed: 1.05, jumpHeight: 1.1),
  const Character(type: CharacterType.thiefFemale2, name: 'Wraith', speed: 1.15, jumpHeight: 0.95),
];

// News headline model
class NewsHeadline {
  final String text;
  final DateTime timestamp;
  
  NewsHeadline(this.text, this.timestamp);
}

// Game entities
enum EntityType { player, cop, car, trashBag, barrel, barrier, goldBar, dollarBill }

class Entity {
  EntityType type;
  double x;
  double y;
  double width;
  double height;
  double velocityX;
  double velocityY;
  bool isCrawling;
  bool collected;
  
  Entity({
    required this.type,
    required this.x,
    required this.y,
    required this.width,
    required this.height,
    this.velocityX = 0,
    this.velocityY = 0,
    this.isCrawling = false,
    this.collected = false,
  });
}

class GameScreen extends StatefulWidget {
  const GameScreen({super.key});

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> with TickerProviderStateMixin {
  // Game constants
  static const double groundHeight = 80;
  static const double gravity = 0.6;
  static const double jumpForce = -15;
  static const double crawlSpeed = 2;
  static const double runSpeed = 6;
  
  // Game state
  late Entity player;
  List<Entity> entities = [];
  List<NewsHeadline> headlines = [];
  int score = 0;
  int goldBars = 0;
  int dollarBills = 0;
  bool isGameOver = false;
  bool isPaused = false;
  bool isGameStarted = false;
  Character selectedCharacter = characters[0];
  int difficultyLevel = 1;
  double gameSpeed = 5;
  
  // Input state
  bool isJumping = false;
  bool isCrawling = false;
  bool movingLeft = false;
  bool movingRight = true;
  
  // News fetching
  Timer? newsTimer;
  Timer? gameLoopTimer;
  List<String> defaultHeadlines = [
    "BREAKING: Local Hero Saves Cat",
    "WEATHER: Sunny Skies Ahead",
    "SPORTS: Team Wins Championship",
    "TECH: New Phone Released",
    "WORLD: Peace Talks Continue",
    "BUSINESS: Markets Rise",
    "ENTERTAINMENT: Movie Breaks Records",
    "SCIENCE: Discovery Made",
    "POLITICS: Election Results In",
    "HEALTH: New Study Published",
  ];
  
  @override
  void initState() {
    super.initState();
    _initializeGame();
    _startNewsFetcher();
  }
  
  @override
  void dispose() {
    newsTimer?.cancel();
    gameLoopTimer?.cancel();
    super.dispose();
  }
  
  void _startGameLoop() {
    gameLoopTimer = Timer.periodic(const Duration(milliseconds: 16), (_) {
      setState(() {
        _updateGame(0.016);
      });
    });
  }
  
  void _initializeGame() {
    player = Entity(
      type: EntityType.player,
      x: 100,
      y: 300,
      width: 40,
      height: 60,
      velocityX: 0,
      velocityY: 0,
    );
    entities.clear();
    score = 0;
    goldBars = 0;
    dollarBills = 0;
    isGameOver = false;
    difficultyLevel = 1;
    gameSpeed = 5;
    
    // Initialize with some headlines
    for (var headline in defaultHeadlines.take(5)) {
      headlines.add(NewsHeadline(headline, DateTime.now()));
    }
  }
  
  void _startNewsFetcher() {
    // Try to fetch real news, fallback to defaults
    _fetchNews();
    newsTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      _fetchNews();
    });
  }
  
  Future<void> _fetchNews() async {
    try {
      // Using a simple RSS feed or news API would go here
      // For demo purposes, we'll use default headlines with some variation
      final random = math.Random();
      final newHeadlines = [
        "ALERT: ${_generateRandomHeadline()}",
        "UPDATE: ${_generateRandomHeadline()}",
        "NEWS: ${_generateRandomHeadline()}",
      ];
      
      setState(() {
        for (var headline in newHeadlines) {
          if (headlines.length < 10) {
            headlines.add(NewsHeadline(headline, DateTime.now()));
          }
        }
        // Keep only recent headlines
        if (headlines.length > 10) {
          headlines = headlines.sublist(headlines.length - 10);
        }
      });
    } catch (e) {
      // Fallback to default headlines on error
      print('News fetch error: $e');
    }
  }
  
  String _generateRandomHeadline() {
    final subjects = ['City', 'Government', 'Company', 'Police', 'Mayor', 'Bank', 'School'];
    final actions = ['Announces', 'Reports', 'Reveals', 'Confirms', 'Denies', 'Investigates'];
    final objects = ['New Policy', 'Major Change', 'Breaking Deal', 'Important Update', 'Critical Decision'];
    
    final random = math.Random();
    return '${subjects[random.nextInt(subjects.length)]} ${actions[random.nextInt(actions.length)]} ${objects[random.nextInt(objects.length)]}';
  }
  
  void _spawnEntity() {
    final random = math.Random();
    final entityTypeRoll = random.nextDouble();
    
    double x = MediaQuery.of(context).size.width + 50;
    double y = 350; // Ground level
    double width = 40;
    double height = 40;
    EntityType type;
    
    if (entityTypeRoll < 0.15 && !isGameOver) {
      // Spawn collectible (gold bar or dollar bill)
      type = random.nextBool() ? EntityType.goldBar : EntityType.dollarBill;
      y = 250 + random.nextDouble() * 100; // Random height
      width = 30;
      height = 20;
    } else if (entityTypeRoll < 0.35) {
      // Spawn cop
      type = EntityType.cop;
      height = 60;
    } else if (entityTypeRoll < 0.55) {
      // Spawn car
      type = EntityType.car;
      width = 80;
      height = 40;
      y = 360;
    } else if (entityTypeRoll < 0.75) {
      // Spawn trash bag
      type = EntityType.trashBag;
      width = 35;
      height = 35;
    } else if (entityTypeRoll < 0.90) {
      // Spawn barrel
      type = EntityType.barrel;
      width = 35;
      height = 50;
    } else {
      // Spawn barrier
      type = EntityType.barrier;
      width = 50;
      height = 30;
      y = 370;
    }
    
    entities.add(Entity(
      type: type,
      x: x,
      y: y,
      width: width,
      height: height,
      velocityX: -gameSpeed,
    ));
  }
  
  void _updateGame(double deltaTime) {
    if (isGameOver || isPaused || !isGameStarted) return;
    
    // Apply gravity to player
    if (player.y < 350 || player.velocityY != 0) {
      player.velocityY += gravity;
      player.y += player.velocityY;
      
      // Ground collision
      if (player.y >= 350) {
        player.y = 350;
        player.velocityY = 0;
        isJumping = false;
      }
    }
    
    // Player horizontal movement
    if (movingLeft && player.x > 0) {
      player.x -= crawlSpeed;
    }
    if (movingRight && player.x < 200) {
      player.x += crawlSpeed;
    }
    
    // Update entities
    for (var entity in entities) {
      entity.x += entity.velocityX;
      
      // Collision detection with player
      if (!entity.collected && _checkCollision(player, entity)) {
        if (entity.type == EntityType.goldBar) {
          entity.collected = true;
          goldBars++;
          score += 100;
        } else if (entity.type == EntityType.dollarBill) {
          entity.collected = true;
          dollarBills++;
          score += 50;
        } else if (entity.type == EntityType.cop) {
          // Game over if touching cop
          setState(() {
            isGameOver = true;
          });
        } else if (entity.type == EntityType.car || 
                   entity.type == EntityType.trashBag ||
                   entity.type == EntityType.barrel ||
                   entity.type == EntityType.barrier) {
          // Obstacle collision - game over or penalty
          if (!isCrawling || entity.type == EntityType.barrier) {
            setState(() {
              isGameOver = true;
            });
          }
        }
      }
    }
    
    // Remove off-screen and collected entities
    entities.removeWhere((e) => e.x < -100 || e.collected);
    
    // Increase difficulty
    if (score > difficultyLevel * 500) {
      difficultyLevel++;
      gameSpeed = 5 + (difficultyLevel * 0.5);
    }
    
    // Spawn new entities based on difficulty
    final spawnChance = 0.02 + (difficultyLevel * 0.005);
    if (math.Random().nextDouble() < spawnChance) {
      _spawnEntity();
    }
    
    // Auto-scroll background effect
    score++;
  }
  
  bool _checkCollision(Entity a, Entity b) {
    return a.x < b.x + b.width &&
           a.x + a.width > b.x &&
           a.y < b.y + b.height &&
           a.y + a.height > b.y;
  }
  
  void _jump() {
    if (!isJumping && isGameStarted && !isGameOver) {
      player.velocityY = jumpForce * selectedCharacter.jumpHeight;
      isJumping = true;
      isCrawling = false;
    }
  }
  
  void _crawl(bool crawling) {
    if (isGameStarted && !isGameOver) {
      isCrawling = crawling;
      if (crawling) {
        player.height = 30;
        player.y = 380;
      } else {
        player.height = 60;
      }
    }
  }
  
  void _setDirection(bool right) {
    movingRight = right;
    movingLeft = !right;
  }
  
  void _restartGame() {
    setState(() {
      _initializeGame();
      isGameStarted = true;
    });
  }
  
  void _selectCharacter(Character character) {
    setState(() {
      selectedCharacter = character;
    });
  }
  
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          // Game canvas
          CustomPaint(
            size: Size.infinite,
            painter: GamePainter(
              player: player,
              entities: entities,
              headlines: headlines,
              goldBars: goldBars,
              dollarBills: dollarBills,
              score: score,
              isGameOver: isGameOver,
              isGameStarted: isGameStarted,
              selectedCharacter: selectedCharacter,
            ),
          ),
          
          // UI Overlay
          Positioned(
            top: 20,
            right: 20,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                // Score display
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Column(
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.account_balance_wallet, color: Colors.amber, size: 20),
                          const SizedBox(width: 5),
                          Text(
                            '$goldBars',
                            style: const TextStyle(
                              color: Colors.amber,
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 5),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.money, color: Colors.green, size: 20),
                          const SizedBox(width: 5),
                          Text(
                            '$dollarBills',
                            style: const TextStyle(
                              color: Colors.green,
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                      const Divider(color: Colors.white30),
                      Text(
                        'Score: $score',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          
          // News ticker at bottom
          Positioned(
            bottom: groundHeight + 10,
            left: 0,
            right: 0,
            child: Container(
              height: 30,
              color: Colors.white.withOpacity(0.1),
              child: headlines.isNotEmpty
                  ? ListView.builder(
                      scrollDirection: Axis.horizontal,
                      itemCount: headlines.length,
                      itemBuilder: (context, index) {
                        return Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          child: Text(
                            headlines[index].text,
                            style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        );
                      },
                    )
                  : const Center(
                      child: Text(
                        'Loading news...',
                        style: TextStyle(color: Colors.white54),
                      ),
                    ),
            ),
          ),
          
          // Controls overlay
          if (isGameStarted && !isGameOver) ...[
            // Left/Right buttons
            Positioned(
              bottom: 120,
              left: 20,
              child: Row(
                children: [
                  GestureDetector(
                    onTapDown: (_) => _setDirection(false),
                    onTapUp: (_) => _setDirection(true),
                    child: Container(
                      width: 60,
                      height: 60,
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.3),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.arrow_left, color: Colors.white, size: 30),
                    ),
                  ),
                  const SizedBox(width: 10),
                  GestureDetector(
                    onTapDown: (_) => _setDirection(true),
                    onTapUp: (_) => _setDirection(false),
                    child: Container(
                      width: 60,
                      height: 60,
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.3),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.arrow_right, color: Colors.white, size: 30),
                    ),
                  ),
                ],
              ),
            ),
            
            // Jump and Crawl buttons
            Positioned(
              bottom: 120,
              right: 20,
              child: Row(
                children: [
                  GestureDetector(
                    onTapDown: (_) => _crawl(true),
                    onTapUp: (_) => _crawl(false),
                    child: Container(
                      width: 60,
                      height: 60,
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.3),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.arrow_downward, color: Colors.white, size: 30),
                    ),
                  ),
                  const SizedBox(width: 10),
                  GestureDetector(
                    onTap: _jump,
                    child: Container(
                      width: 70,
                      height: 70,
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.4),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.arrow_upward, color: Colors.white, size: 35),
                    ),
                  ),
                ],
              ),
            ),
          ],
          
          // Start screen
          if (!isGameStarted)
            Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text(
                    'MWIZI',
                    style: TextStyle(
                      fontSize: 60,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                      letterSpacing: 10,
                    ),
                  ),
                  const SizedBox(height: 20),
                  const Text(
                    'The Thief Escape',
                    style: TextStyle(
                      fontSize: 20,
                      color: Colors.white70,
                    ),
                  ),
                  const SizedBox(height: 40),
                  const Text(
                    'Select Your Character:',
                    style: TextStyle(
                      fontSize: 18,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 20),
                  Wrap(
                    spacing: 15,
                    runSpacing: 15,
                    alignment: WrapAlignment.center,
                    children: characters.map((char) {
                      final isSelected = char.type == selectedCharacter.type;
                      return GestureDetector(
                        onTap: () => _selectCharacter(char),
                        child: Container(
                          padding: const EdgeInsets.all(15),
                          decoration: BoxDecoration(
                            color: isSelected ? Colors.white : Colors.white.withOpacity(0.2),
                            borderRadius: BorderRadius.circular(15),
                            border: Border.all(
                              color: isSelected ? Colors.amber : Colors.white30,
                              width: 2,
                            ),
                          ),
                          child: Column(
                            children: [
                              Icon(
                                char.name.contains('Female') ? Icons.person_outline : Icons.person,
                                size: 40,
                                color: isSelected ? Colors.black : Colors.white,
                              ),
                              const SizedBox(height: 5),
                              Text(
                                char.name,
                                style: TextStyle(
                                  color: isSelected ? Colors.black : Colors.white,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 40),
                  ElevatedButton(
                    onPressed: () {
                      setState(() {
                        isGameStarted = true;
                      });
                      _startGameLoop();
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: Colors.black,
                      padding: const EdgeInsets.symmetric(horizontal: 50, vertical: 15),
                    ),
                    child: const Text(
                      'START GAME',
                      style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                    ),
                  ),
                  const SizedBox(height: 20),
                  const Text(
                    'Controls:\n↑ Jump  ↓ Crawl  ← → Move',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.white54, fontSize: 14),
                  ),
                ],
              ),
            ),
          
          // Game over screen
          if (isGameOver)
            Container(
              color: Colors.black.withOpacity(0.8),
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text(
                      'CAUGHT!',
                      style: TextStyle(
                        fontSize: 50,
                        fontWeight: FontWeight.bold,
                        color: Colors.red,
                      ),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      'Final Score: $score',
                      style: const TextStyle(
                        fontSize: 24,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.account_balance_wallet, color: Colors.amber),
                        Text(
                          ' Gold Bars: $goldBars',
                          style: const TextStyle(color: Colors.amber, fontSize: 18),
                        ),
                        const SizedBox(width: 20),
                        Icon(Icons.money, color: Colors.green),
                        Text(
                          ' Bills: $dollarBills',
                          style: const TextStyle(color: Colors.green, fontSize: 18),
                        ),
                      ],
                    ),
                    const SizedBox(height: 30),
                    ElevatedButton(
                      onPressed: () {
                        _restartGame();
                        _startGameLoop();
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: Colors.black,
                        padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 15),
                      ),
                      child: const Text(
                        'TRY AGAIN',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class GamePainter extends CustomPainter {
  final Entity player;
  final List<Entity> entities;
  final List<NewsHeadline> headlines;
  final int goldBars;
  final int dollarBills;
  final int score;
  final bool isGameOver;
  final bool isGameStarted;
  final Character selectedCharacter;
  
  GamePainter({
    required this.player,
    required this.entities,
    required this.headlines,
    required this.goldBars,
    required this.dollarBills,
    required this.score,
    required this.isGameOver,
    required this.isGameStarted,
    required this.selectedCharacter,
  });
  
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint();
    
    // Draw background gradient
    final bgPaint = Paint()
      ..shader = LinearGradient(
        colors: [Colors.black, Colors.grey.shade900],
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height), bgPaint);
    
    // Draw ground
    final groundPaint = Paint()..color = Colors.white.withOpacity(0.3);
    canvas.drawRect(
      Rect.fromLTWH(0, size.height - 80, size.width, 80),
      groundPaint,
    );
    
    // Draw road lines
    final linePaint = Paint()
      ..color = Colors.white.withOpacity(0.2)
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;
    
    for (double i = 0; i < size.width; i += 100) {
      canvas.drawLine(
        Offset(i, size.height - 40),
        Offset(i + 50, size.height - 40),
        linePaint,
      );
    }
    
    if (!isGameStarted) return;
    
    // Draw player (thief)
    final playerPaint = Paint()..color = Colors.white;
    final playerRect = Rect.fromLTWH(player.x, player.y, player.width, player.height);
    
    // Draw thief sprite based on character
    _drawThief(canvas, playerRect, playerPaint, player.isCrawling);
    
    // Draw entities
    for (var entity in entities) {
      if (entity.collected) continue;
      
      final entityPaint = Paint();
      final entityRect = Rect.fromLTWH(entity.x, entity.y, entity.width, entity.height);
      
      switch (entity.type) {
        case EntityType.cop:
          entityPaint.color = Colors.grey.shade400;
          _drawCop(canvas, entityRect, entityPaint);
          break;
        case EntityType.car:
          entityPaint.color = Colors.grey.shade500;
          _drawCar(canvas, entityRect, entityPaint);
          break;
        case EntityType.trashBag:
          entityPaint.color = Colors.grey.shade600;
          _drawTrashBag(canvas, entityRect, entityPaint);
          break;
        case EntityType.barrel:
          entityPaint.color = Colors.grey.shade700;
          _drawBarrel(canvas, entityRect, entityPaint);
          break;
        case EntityType.barrier:
          entityPaint.color = Colors.grey.shade500;
          _drawBarrier(canvas, entityRect, entityPaint);
          break;
        case EntityType.goldBar:
          entityPaint.color = Colors.amber;
          _drawGoldBar(canvas, entityRect, entityPaint);
          break;
        case EntityType.dollarBill:
          entityPaint.color = Colors.green.shade400;
          _drawDollarBill(canvas, entityRect, entityPaint);
          break;
        default:
          break;
      }
    }
    
    // Draw backdrop banners with news
    _drawNewsBanners(canvas, size);
  }
  
  void _drawThief(Canvas canvas, Rect rect, Paint paint, bool isCrawling) {
    // Simple stick figure thief
    final center = rect.center;
    
    // Body
    if (isCrawling) {
      canvas.drawRect(
        Rect.fromLTWH(rect.left, rect.top, rect.width, rect.height),
        paint,
      );
    } else {
      // Head
      canvas.drawCircle(Offset(center.dx, rect.top + 10), 10, paint);
      // Body
      canvas.drawRect(
        Rect.fromLTWH(center.dx - 8, rect.top + 20, 16, 25),
        paint,
      );
      // Legs
      canvas.drawLine(
        Offset(center.dx - 5, rect.top + 45),
        Offset(center.dx - 8, rect.bottom),
        paint,
      );
      canvas.drawLine(
        Offset(center.dx + 5, rect.top + 45),
        Offset(center.dx + 8, rect.bottom),
        paint,
      );
      // Arms
      canvas.drawLine(
        Offset(center.dx - 8, rect.top + 25),
        Offset(center.dx - 15, rect.top + 35),
        paint,
      );
      canvas.drawLine(
        Offset(center.dx + 8, rect.top + 25),
        Offset(center.dx + 15, rect.top + 35),
        paint,
      );
    }
    
    // Add a bag/mask detail
    final maskPaint = Paint()..color = Colors.black;
    canvas.drawRect(
      Rect.fromLTWH(center.dx - 6, rect.top + 8, 12, 6),
      maskPaint,
    );
  }
  
  void _drawCop(Canvas canvas, Rect rect, Paint paint) {
    // Cop sprite
    final center = rect.center;
    
    // Hat
    canvas.drawRect(
      Rect.fromLTWH(rect.left - 5, rect.top, rect.width + 10, 8),
      paint,
    );
    // Head
    canvas.drawCircle(Offset(center.dx, rect.top + 18), 10, paint);
    // Body
    canvas.drawRect(
      Rect.fromLTWH(center.dx - 10, rect.top + 28, 20, 30),
      paint,
    );
    // Badge
    final badgePaint = Paint()..color = Colors.yellow;
    canvas.drawCircle(Offset(center.dx, rect.top + 35), 4, badgePaint);
  }
  
  void _drawCar(Canvas canvas, Rect rect, Paint paint) {
    // Car sprite
    canvas.drawRect(rect, paint);
    // Windows
    final windowPaint = Paint()..color = Colors.black;
    canvas.drawRect(
      Rect.fromLTWH(rect.left + 10, rect.top + 5, 25, 15),
      windowPaint,
    );
    canvas.drawRect(
      Rect.fromLTWH(rect.left + 40, rect.top + 5, 25, 15),
      windowPaint,
    );
    // Wheels
    canvas.drawCircle(Offset(rect.left + 15, rect.bottom), 8, windowPaint);
    canvas.drawCircle(Offset(rect.right - 15, rect.bottom), 8, windowPaint);
  }
  
  void _drawTrashBag(Canvas canvas, Rect rect, Paint paint) {
    // Trash bag sprite
    canvas.drawOval(rect, paint);
    // Tie detail
    final tiePaint = Paint()
      ..color = Colors.black
      ..strokeWidth = 2;
    canvas.drawLine(
      Offset(rect.center.dx, rect.top),
      Offset(rect.center.dx, rect.top - 5),
      tiePaint,
    );
  }
  
  void _drawBarrel(Canvas canvas, Rect rect, Paint paint) {
    // Barrel sprite
    canvas.drawRect(rect, paint);
    // Bands
    final bandPaint = Paint()
      ..color = Colors.black
      ..strokeWidth = 3;
    canvas.drawLine(
      Offset(rect.left, rect.top + 10),
      Offset(rect.right, rect.top + 10),
      bandPaint,
    );
    canvas.drawLine(
      Offset(rect.left, rect.bottom - 10),
      Offset(rect.right, rect.bottom - 10),
      bandPaint,
    );
  }
  
  void _drawBarrier(Canvas canvas, Rect rect, Paint paint) {
    // Barrier sprite
    canvas.drawRect(rect, paint);
    // Stripes
    final stripePaint = Paint()
      ..color = Colors.black
      ..strokeWidth = 5;
    for (double i = rect.left; i < rect.right; i += 15) {
      canvas.drawLine(
        Offset(i, rect.top),
        Offset(i + 10, rect.bottom),
        stripePaint,
      );
    }
  }
  
  void _drawGoldBar(Canvas canvas, Rect rect, Paint paint) {
    // Gold bar sprite
    canvas.drawRect(rect, paint);
    // Shine
    final shinePaint = Paint()
      ..color = Colors.white.withOpacity(0.5)
      ..strokeWidth = 2;
    canvas.drawLine(
      Offset(rect.left + 5, rect.top + 5),
      Offset(rect.right - 5, rect.top + 5),
      shinePaint,
    );
  }
  
  void _drawDollarBill(Canvas canvas, Rect rect, Paint paint) {
    // Dollar bill sprite
    canvas.drawRect(rect, paint);
    // Dollar sign
    final textPainter = TextPainter(
      text: const TextSpan(
        text: '\$',
        style: TextStyle(color: Colors.black, fontSize: 14, fontWeight: FontWeight.bold),
      ),
      textDirection: TextDirection.ltr,
    );
    textPainter.layout();
    textPainter.paint(canvas, Offset(rect.center.dx - 5, rect.center.dy - 7));
  }
  
  void _drawNewsBanners(Canvas canvas, Size size) {
    final bannerPaint = Paint()..color = Colors.white.withOpacity(0.1);
    final textPaint = Paint()..color = Colors.white.withOpacity(0.6);
    
    // Draw building silhouettes with news banners
    double buildingX = 0;
    final random = math.Random(42); // Fixed seed for consistency
    
    while (buildingX < size.width) {
      final buildingWidth = 60 + random.nextDouble() * 80;
      final buildingHeight = 100 + random.nextDouble() * 150;
      
      // Building
      canvas.drawRect(
        Rect.fromLTWH(buildingX, size.height - 80 - buildingHeight, buildingWidth, buildingHeight),
        bannerPaint,
      );
      
      // News banner on building
      if (headlines.isNotEmpty && buildingX % 200 < 100) {
        final bannerText = headlines[buildingX ~/ 200 % headlines.length].text;
        final textSpan = TextSpan(
          text: bannerText,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 10,
            fontWeight: FontWeight.bold,
          ),
        );
        final textPainter = TextPainter(
          text: textSpan,
          textDirection: TextDirection.ltr,
          maxLines: 2,
        );
        textPainter.layout(maxWidth: buildingWidth - 10);
        textPainter.paint(
          canvas,
          Offset(buildingX + 5, size.height - 80 - buildingHeight + 20),
        );
      }
      
      buildingX += buildingWidth + 5;
    }
  }
  
  @override
  bool shouldRepaint(covariant GamePainter oldDelegate) => true;
}
