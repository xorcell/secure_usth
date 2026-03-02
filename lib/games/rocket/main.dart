import 'package:flame/collisions.dart';
import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flame/experimental.dart';
import 'package:flame/game.dart';
import 'package:flame/input.dart';
import 'package:flame/parallax.dart';
import 'package:flutter/material.dart';
import 'package:flame_audio/flame_audio.dart';


class SpaceShooterGame extends FlameGame with PanDetector, HasCollisionDetection {
  late Player player;
  late Shield shield;
  int score = 0;
  int lives = 10;
  int level = 1;
  late TextComponent livesText;
  late TextComponent levelText;
  late TextComponent scoreText;
  late SpawnComponent asteroidSpawner;
  bool isGameOver = false;
  late AudioPool shootPool; // AudioPool for rapid shooting sounds

  @override
  Future<void> onLoad() async {
    await super.onLoad();

    // Create AudioPool for shooting sound (preloads multiple players)
    shootPool = await FlameAudio.createPool(
      'shoot.ogg',
      minPlayers: 4,
      maxPlayers: 8,
    );

    // Preload explosion sound (less frequent, so regular play is fine)
    await FlameAudio.audioCache.load('explosion.ogg');
    await FlameAudio.audioCache.load('shield_break.ogg');

    final parallax = await loadParallaxComponent(
      [
        ParallaxImageData('stars.jpg'),
        ParallaxImageData('stars.jpg'),
        ParallaxImageData('stars.jpg'),
      ],
      baseVelocity: Vector2(0, -5),
      repeat: ImageRepeat.repeat,
      velocityMultiplierDelta: Vector2(0, 5),
    );
    add(parallax);

    shield = Shield();
    add(shield);

    player = Player();
    add(player);

    // Score display
    scoreText = TextComponent(
      text: 'Score: 0',
      position: Vector2(20, 20),
      textRenderer: TextPaint(
        style: const TextStyle(
          color: Colors.white,
          fontSize: 32,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
    add(scoreText);

    //Level display
    levelText =TextComponent(
      text : 'Level: 1',
      position: Vector2(20,90),
      textRenderer: TextPaint(
        style: const TextStyle(
          color: Colors.teal,
          fontSize: 32,
          fontWeight: FontWeight.normal,
        )
      )
    );
    add(levelText);


    // Lives display
    livesText = TextComponent(
      text: 'Lives: 10',
      position: Vector2(20, 55),
      textRenderer: TextPaint(
        style: const TextStyle(
          color: Colors.red,
          fontSize: 32,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
    add(livesText);


    // Spawn asteroids
    asteroidSpawner = SpawnComponent(
      period: 2,
      factory: (index) => Asteroid(),
      area: Rectangle.fromLTWH(0, 0, size.x, -Asteroid.asteroidSize),
    );
    add(asteroidSpawner);
  }

  void addScore(int points) {
    if(isGameOver) return;
    score += points;
    scoreText.text = 'Score: $score';

    int newLevel = (score~/150) + 1;
    if(newLevel > level){
      level = newLevel;
      levelText.text ='Level:$level';
      updateDifficulty();
    }
  }

  void updateDifficulty(){
    asteroidSpawner.period = (3.0/level).clamp(0.1, 2.0);
  }

  void loseLife(){
    if(isGameOver) return ;
    lives--;
    livesText.text ='Lives: $lives';
    if(lives <= 0){
      shield.removeFromParent();
      gameOver();
    }
  }

  void gameOver(){
    isGameOver = true;
    asteroidSpawner.timer.stop();

    add(GameOverOverlay(finalScore: score));
  }

  void restart() {
    // Reset game state
    score = 0;
    lives = 10;
    level = 1;
    isGameOver = false;
    
    scoreText.text = 'Score: 0';
    livesText.text = 'Lives: 10';
    levelText.text = 'Level: 1';
    
    // Remove all asteroids, bullets, and explosions
    children.whereType<Asteroid>().forEach((a) => a.removeFromParent());
    children.whereType<Bullet>().forEach((b) => b.removeFromParent());
    children.whereType<Explosion>().forEach((e) => e.removeFromParent());
    children.whereType<GameOverOverlay>().forEach((g) => g.removeFromParent());
    
    // Reset difficulty
    asteroidSpawner.period = 2.0;
    
    // Reset player position
    player.position = size / 2;
    
    asteroidSpawner.timer.start();
  }

  @override
  void onPanUpdate(DragUpdateInfo info) {
    if(!isGameOver){
    player.move(info.delta.global);
  }
  }

  @override
  void onPanStart(DragStartInfo info) {
    if(!isGameOver){
    player.shooting();
  }
  }
  
  @override
  void onPanEnd(DragEndInfo info) {
    if(!isGameOver){
    player.ceasefire();
  }
  }
}

class Shield extends RectangleComponent with HasGameReference<SpaceShooterGame>,CollisionCallbacks{
  Shield():
    super(size: Vector2(0, 20), anchor: Anchor.bottomCenter, paint: Paint()..color = Colors.cyan);

    @override
    Future<void> onLoad() async{
      await super.onLoad();
      // Set shield width to screen width and position at bottom
      size.x = game.size.x;
      position = Vector2(game.size.x / 2, game.size.y);
      add(RectangleHitbox());
    }

    @override
    void onCollisionStart(Set<Vector2> intersectionPoints, PositionComponent other){
        super.onCollisionStart(intersectionPoints, other);
        if(other is Asteroid){
          game.loseLife();
          FlameAudio.playLongAudio('shield_break.ogg', volume: 1);
          game.add(Explosion(position: other.position));
          other.removeFromParent();
        }
    }
}

class Player extends SpriteComponent with HasGameReference<SpaceShooterGame> {
  late final SpawnComponent _bulletSpawner;

  Player()
      : super(
          size: Vector2(100, 150),
          anchor: Anchor.center,
        );

  @override
  Future<void> onLoad() async {
    await super.onLoad();

    sprite = await game.loadSprite('spaceship.png');
    position = game.size / 2;

    _bulletSpawner = SpawnComponent(
      period: 0.25,
      selfPositioning: true,
      factory: (index) {
        // Play shooting sound using AudioPool (fast, no overlap issues)
        game.shootPool.start(volume: 0.4);

        return Bullet(position: position + Vector2(0, -height / 2));
      },
      autoStart: false,
    );

    game.add(_bulletSpawner);
  }

  void move(Vector2 delta) {
    position.add(delta);
  }

  void shooting() {
    _bulletSpawner.timer.start();
  }

  void ceasefire() {
    _bulletSpawner.timer.stop();
  }
}

class Bullet extends SpriteComponent with HasGameReference<SpaceShooterGame> {
  Bullet({super.position})
      : super(anchor: Anchor.center, size: Vector2(10, 20));

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    sprite = await game.loadSprite('bullet.png');
    add(RectangleHitbox(collisionType: CollisionType.passive));
  }

  @override
  void update(double dt) {
    super.update(dt);
    position.y -= dt * 500;
    if (position.y < -height) {
      removeFromParent();
    }
  }
}

class Asteroid extends SpriteComponent
    with HasGameReference<SpaceShooterGame>, CollisionCallbacks {
  Asteroid({super.position})
      : super(anchor: Anchor.center, size: Vector2.all(asteroidSize));

  static const asteroidSize = 120.0;

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    sprite = await game.loadSprite('asteroid.png');
    add(RectangleHitbox());
  }

  @override
  void update(double dt) {
    super.update(dt);
    position.y += dt * 250;

    if (position.y > game.size.y) {
      removeFromParent();
    }
  }

  @override
  void onCollisionStart(Set<Vector2> intersectionPoints, PositionComponent other) {
    super.onCollisionStart(intersectionPoints, other);
    if (other is Bullet) {
      // Play explosion sound
      FlameAudio.playLongAudio('explosion.ogg', volume: 0.6);

      // Add score and explosion effect
      game.addScore(10);
      game.add(Explosion(position: position));

      // Remove asteroid and bullet
      removeFromParent();
      other.removeFromParent();
    }
  }
}

class Explosion extends SpriteAnimationComponent with HasGameReference<SpaceShooterGame> {
  Explosion({super.position})
      : super(size: Vector2.all(275), anchor: Anchor.center, removeOnFinish: true);

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    animation = await game.loadSpriteAnimation(
      'explosion.png',
      SpriteAnimationData.sequenced(
        amount: 48,
        stepTime: 0.04,
        textureSize: Vector2(256, 256),
        loop: false,
      ),
    );
  }
}

class GameOverOverlay extends PositionComponent with HasGameReference<SpaceShooterGame>, TapCallbacks {
  final int finalScore;

  GameOverOverlay({required this.finalScore});

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    
    position = Vector2.zero();
    size = game.size;

    // Semi-transparent background
    add(RectangleComponent(
      size: game.size,
      paint: Paint()..color = Colors.black,
    ));

    // Game Over text
    add(TextComponent(
      text: 'GAME OVER',
      position: game.size / 2 + Vector2(0, -100),
      anchor: Anchor.center,
      textRenderer: TextPaint(
        style: const TextStyle(
          color: Color.fromARGB(255, 236, 29, 15),
          fontSize: 64,
          fontWeight: FontWeight.bold,
        ),
      ),
    ));

    // Final score text
    add(TextComponent(
      text: 'Final Score: $finalScore',
      position: game.size / 2 + Vector2(0, -20),
      anchor: Anchor.center,
      textRenderer: TextPaint(
        style: const TextStyle(
          color: Colors.white,
          fontSize: 36,
        ),
      ),
    ));

    // Replay button
    final buttonSize = Vector2(200, 60);
    final button = RectangleComponent(
      position: game.size / 2 + Vector2(0, 80),
      size: buttonSize,
      anchor: Anchor.center,
      paint: Paint()..color = Colors.greenAccent,
    );
    
    button.add(TextComponent(
      text: 'REPLAY',
      position: buttonSize / 2,
      anchor: Anchor.center,
      textRenderer: TextPaint(
        style: const TextStyle(
          color: Colors.white,
          fontSize: 32,
          fontWeight: FontWeight.bold,
        ),
      ),
    ));

    add(button);
  }

  @override
  void onTapDown(TapDownEvent event) {
    // Check if tap is on replay button area
    final buttonCenter = game.size / 2 + Vector2(0, 80);
    final buttonSize = Vector2(200, 60);
    
    final tapPos = event.localPosition;
    final dx = (tapPos.x - buttonCenter.x).abs();
    final dy = (tapPos.y - buttonCenter.y).abs();
    
    if (dx < buttonSize.x / 2 && dy < buttonSize.y / 2) {
      game.restart();
    }
  }
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home:Scaffold(
        appBar: AppBar(),
        body: GameWidget(game: SpaceShooterGame()),
      ),
      debugShowCheckedModeBanner: false,
    );
  }
}

void main() {
  //runApp(GameWidget(game: SpaceShooterGame()));
  runApp(MyApp());
  
}