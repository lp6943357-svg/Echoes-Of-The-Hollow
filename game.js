(() => {
  const WIDTH = 960;
  const HEIGHT = 540;
  const WORLD_WIDTH = 2200;
  const held = { left: false, right: false, attack: false, jump: false };
  let sceneRef = null;

  class ForestScene extends Phaser.Scene {
    constructor() {
      super("forest");
      this.hp = 3;
      this.memories = 0;
      this.guardianDefeated = false;
      this.invulnerable = 0;
      this.dodgeTimer = 0;
      this.dodgeCooldown = 0;
      this.dodgeDirection = 1;
      this.jumpBuffer = 0;
      this.coyoteTimer = 0;
      this.lastGrounded = false;
      this.areaIndex = 0;
      this.lastAttack = -1000;
      this.comboStep = 0;
      this.comboExpires = 0;
      this.gameState = "ready";
    }

    create() {
      this.hp = 3;
      this.memories = 0;
      this.guardianDefeated = false;
      this.invulnerable = 0;
      this.dodgeTimer = 0;
      this.dodgeCooldown = 0;
      this.dodgeDirection = 1;
      this.jumpBuffer = 0;
      this.coyoteTimer = 0;
      this.areaIndex = 0;
      this.jumpQueued = false;
      this.dodgeQueued = false;
      this.lastAttack = -1000;
      this.comboStep = 0;
      this.comboExpires = 0;
      this.gameState = "ready";
      this.reducedMotion = window.matchMedia?.("(prefers-reduced-motion: reduce)").matches ?? false;
      held.left = held.right = held.attack = held.jump = false;
      sceneRef = this;
      this.physics.world.setBounds(0, 0, WORLD_WIDTH, HEIGHT);
      this.cameras.main.setBounds(0, 0, WORLD_WIDTH, HEIGHT);
      this.createForest();
      this.createRoomPassages();
      this.createConnectedRooms();

      this.ground = this.add.rectangle(WORLD_WIDTH / 2, 520, WORLD_WIDTH, 70, 0x172321);
      this.physics.add.existing(this.ground, true);
      this.player = this.createHero(145, 420);
      this.physics.add.collider(this.player, this.ground);
      this.roomPlatforms.forEach(platform => this.physics.add.collider(this.player, platform));

      this.enemy = this.createEnemy(720, 430);
      this.physics.add.collider(this.enemy, this.ground);
      this.physics.add.overlap(this.player, this.enemy, this.onEnemyContact, null, this);

      this.createMemory(1510, 420);
      this.memory.body.enable = false;
      this.createExit(2070, 430);

      this.cursors = this.input.keyboard.createCursorKeys();
      this.keys = this.input.keyboard.addKeys("A,D,W,J,SHIFT,SPACE,R");
      this.input.keyboard.removeAllListeners("keydown-R");
      this.input.keyboard.on("keydown-R", () => this.restartRun());

      this.cameras.main.startFollow(this.player, true, this.reducedMotion ? 1 : 0.08, this.reducedMotion ? 1 : 0.08);
      this.cameras.main.setDeadzone(220, 90);
      this.createMotes();
      this.updateHud();
      this.showObjective("DERROTE A CRIATURA PARA LIBERAR O FRAGMENTO");
      this.physics.pause();
      if (this.autoStart) {
        this.autoStart = false;
        this.startGame();
      }
    }

    createForest() {
      const bg = this.add.graphics();
      bg.fillGradientStyle(0x1b3029, 0x172722, 0x0a1214, 0x080e11, 1);
      bg.fillRect(0, 0, WORLD_WIDTH, HEIGHT);

      // Silhuetas em camadas criam profundidade sem depender de imagens externas.
      for (let i = 0; i < 46; i++) {
        const x = i * 51 + Phaser.Math.Between(-18, 18);
        const h = Phaser.Math.Between(150, 390);
        const w = Phaser.Math.Between(22, 58);
        bg.fillStyle(i % 3 === 0 ? 0x294237 : 0x14251f, 0.8);
        bg.fillEllipse(x, 470 - h / 2, w, h);
        bg.fillStyle(0x526b50, 0.13);
        bg.fillEllipse(x - 9, 470 - h / 2, w * 0.28, h * 0.72);
      }
      for (let i = 0; i < 18; i++) {
        const x = i * 130 + 30;
        bg.lineStyle(4, 0x091310, 0.8);
        bg.beginPath();
        bg.moveTo(x, 0);
        bg.lineTo(x + Phaser.Math.Between(-28, 28), 500);
        bg.strokePath();
      }
      this.add.rectangle(WORLD_WIDTH / 2, 500, WORLD_WIDTH, 80, 0x0b1513).setDepth(1);
      this.add.rectangle(WORLD_WIDTH / 2, 481, WORLD_WIDTH, 3, 0x71816b, 0.38).setDepth(2);
    }

    createHero(x, y) {
      const hero = this.add.container(x, y);
      const shadow = this.add.ellipse(0, 29, 43, 10, 0x020706, 0.58);
      const cloak = this.add.triangle(0, 5, -22, -20, 22, -20, 0, 36, 0x273b36)
        .setStrokeStyle(2, 0x718b78);
      const body = this.add.ellipse(0, -7, 30, 38, 0x53695d).setStrokeStyle(2, 0xa4b69a);
      const hood = this.add.circle(0, -25, 18, 0x172421).setStrokeStyle(2, 0x91a78f);
      const face = this.add.ellipse(0, -23, 19, 15, 0x080f10);
      const eyeL = this.add.ellipse(-5, -24, 4, 7, 0xa5efd0);
      const eyeR = this.add.ellipse(5, -24, 4, 7, 0xa5efd0);
      const legL = this.add.rectangle(-7, 15, 8, 18, 0x263832).setStrokeStyle(1, 0x718b78);
      const legR = this.add.rectangle(7, 15, 8, 18, 0x263832).setStrokeStyle(1, 0x718b78);
      const arm = this.add.rectangle(15, -4, 8, 19, 0x40564b).setAngle(-22);
      const blade = this.add.rectangle(22, 0, 28, 4, 0xc4d4c5).setAngle(-25).setOrigin(0, 0.5);
      hero.add([shadow, cloak, legL, legR, body, hood, face, eyeL, eyeR, arm, blade]);
      hero.parts = { shadow, cloak, legL, legR, body, hood, eyeL, eyeR, arm, blade };
      this.physics.add.existing(hero);
      hero.body.setSize(25, 50).setOffset(-12, -25).setCollideWorldBounds(true);
      return hero;
    }

    createEnemy(x, y, kind = "stalker") {
      const guardian = kind === "guardian";
      const enemy = this.add.container(x, y);
      const hide = this.add.ellipse(0, 0, guardian ? 54 : 42, guardian ? 40 : 30, guardian ? 0x594b35 : 0x5a3436)
        .setStrokeStyle(guardian ? 3 : 2, guardian ? 0xd0b77e : 0xa87868);
      enemy.add([
        this.add.ellipse(0, 18, guardian ? 52 : 42, 12, 0x020606, 0.6),
        hide,
        this.add.circle(guardian ? -13 : -10, -5, guardian ? 5 : 4, guardian ? 0xe8d49a : 0xf0b58c),
        this.add.circle(guardian ? 13 : 10, -5, guardian ? 5 : 4, guardian ? 0xe8d49a : 0xf0b58c),
        this.add.triangle(0, guardian ? -23 : -17, -12, -8, 12, -8, 0, 10, guardian ? 0x29251b : 0x2a191b)
      ]);
      if (guardian) {
        enemy.add(this.add.arc(0, -4, 35, 205, 335, false, 0xc9a86d).setStrokeStyle(3, 0xc9a86d));
        enemy.setScale(1.12);
      }
      this.physics.add.existing(enemy);
      enemy.body.setSize(guardian ? 48 : 38, guardian ? 36 : 28).setOffset(guardian ? -24 : -19, guardian ? -9 : -5).setCollideWorldBounds(true);
      enemy.kind = kind;
      enemy.hp = guardian ? 5 : 3;
      enemy.nextContact = 0;
      enemy.aiState = "stalk";
      enemy.aiTimer = 0;
      enemy.attackDirection = -1;
      enemy.warning = this.add.ellipse(x, y + 5, 76, 38, 0xd58b72, 0.08)
        .setStrokeStyle(2, 0xe7a17d, 0.72).setDepth(5).setAlpha(0);
      enemy.healthPips = (guardian ? [-16, -8, 0, 8, 16] : [-10, 0, 10]).map(offset => {
        const pip = this.add.circle(offset, -29, 3, 0xd9c7a5).setStrokeStyle(1, 0x241d1b);
        enemy.add(pip);
        return pip;
      });
      return enemy;
    }

    createMemory(x, y) {
      this.memory = this.add.container(x, y);
      this.memory.add([
        this.add.circle(0, 0, 28, 0x9de4cf, 0.12),
        this.add.circle(0, 0, 18, 0x9de4cf, 0.08),
        this.add.polygon(0, 0, [0, -18, 10, -3, 0, 18, -10, -3], 0xb5e9d5)
          .setStrokeStyle(2, 0xe0fff0)
      ]);
      if (!this.reducedMotion) this.tweens.add({ targets: this.memory, y: y - 9, duration: 1500, yoyo: true, repeat: -1, ease: "Sine.easeInOut" });
      this.physics.add.existing(this.memory);
      this.memory.body.setAllowGravity(false).setCircle(20);
      this.physics.add.overlap(this.player, this.memory, this.collectMemory, null, this);
    }

    createExit(x, y) {
      this.exit = this.add.container(x, y);
      this.exit.add([
        this.add.ellipse(0, 0, 70, 92, 0x8ed6b8, 0.07),
        this.add.ellipse(0, 0, 43, 72, 0x8ed6b8, 0.1).setStrokeStyle(2, 0x8ed6b8, 0.55),
        this.add.ellipse(0, 0, 25, 55, 0x9be8ca, 0.14)
      ]);
      this.exit.setAlpha(0.35);
      this.physics.add.existing(this.exit);
      this.exit.body.setAllowGravity(false).setSize(42, 72);
      this.physics.add.overlap(this.player, this.exit, this.enterExit, null, this);
    }

    createMotes() {
      this.motes = [];
      const moteCount = this.reducedMotion ? 0 : 42;
      for (let i = 0; i < moteCount; i++) {
        const mote = this.add.circle(
          Phaser.Math.Between(0, WORLD_WIDTH),
          Phaser.Math.Between(25, 470),
          Phaser.Math.Between(1, 2),
          0xb9d8c3,
          Phaser.Math.FloatBetween(0.18, 0.48)
        ).setDepth(4);
        this.motes.push(mote);
      }
    }

    update(time, delta) {
      if (!this.player || this.gameState !== "playing") return;
      const body = this.player.body;
      const left = this.cursors.left.isDown || this.keys.A.isDown || held.left;
      const right = this.cursors.right.isDown || this.keys.D.isDown || held.right;
      const grounded = body.blocked.down || body.touching.down;
      const axis = (right ? 1 : 0) - (left ? 1 : 0);
      const maxSpeed = 205;
      const targetSpeed = axis * maxSpeed;
      const acceleration = grounded ? 1750 : 980;
      const deceleration = grounded ? 2150 : 620;

      if (grounded) this.coyoteTimer = 115;
      else this.coyoteTimer = Math.max(0, this.coyoteTimer - delta);
      this.dodgeCooldown = Math.max(0, this.dodgeCooldown - delta);

      if (this.dodgeTimer > 0) {
        body.setVelocityX(this.dodgeDirection * 485);
      } else if (axis !== 0) {
        body.setVelocityX(Phaser.Math.MoveTowards(body.velocity.x, targetSpeed, acceleration * delta / 1000));
        this.player.setScale(axis < 0 ? -1 : 1, 1);
      } else {
        body.setVelocityX(Phaser.Math.MoveTowards(body.velocity.x, 0, deceleration * delta / 1000));
      }

      const jumpPressed = Phaser.Input.Keyboard.JustDown(this.cursors.up) ||
        Phaser.Input.Keyboard.JustDown(this.keys.W) ||
        Phaser.Input.Keyboard.JustDown(this.keys.SPACE) || this.jumpQueued;
      if (jumpPressed) this.jumpBuffer = 130;
      else this.jumpBuffer = Math.max(0, this.jumpBuffer - delta);
      if (this.jumpBuffer > 0 && this.coyoteTimer > 0) {
        body.setVelocityY(-455);
        this.jumpBuffer = 0;
        this.coyoteTimer = 0;
      }
      const jumpHeld = this.cursors.up.isDown || this.keys.W.isDown || this.keys.SPACE.isDown || held.jump;
      if (!jumpHeld && body.velocity.y < -185) body.setVelocityY(-185);
      this.jumpQueued = false;

      if ((Phaser.Input.Keyboard.JustDown(this.keys.SHIFT) || this.dodgeQueued) && this.dodgeCooldown <= 0) {
        this.dodgeDirection = axis !== 0 ? axis : (this.player.scaleX < 0 ? -1 : 1);
        this.dodgeTimer = 165;
        this.dodgeCooldown = 520;
        this.invulnerable = Math.max(this.invulnerable, 270);
        body.setVelocityY(Math.min(body.velocity.y, 0));
        this.dodgeQueued = false;
        this.spawnDodgeTrail();
      }
      this.dodgeTimer = Math.max(0, this.dodgeTimer - delta);
      this.invulnerable = Math.max(0, this.invulnerable - delta);
      this.updateRoomPassage();
      this.player.setAlpha(this.invulnerable > 0 && Math.floor(time / 70) % 2 ? 0.42 : 1);
      this.animateHero(time, Math.abs(body.velocity.x) > 24, body.velocity.y);

      if ((Phaser.Input.Keyboard.JustDown(this.keys.J) || held.attack) && time - this.lastAttack > 390) {
        this.lastAttack = time;
        this.attack();
      }

      if (this.enemy?.active) {
        const enemy = this.enemy;
        const dx = this.player.x - enemy.x;
        const distance = Math.abs(dx);
        const direction = Math.sign(dx) || enemy.attackDirection;
        enemy.attackDirection = direction;
        enemy.warning.setPosition(enemy.x, enemy.y + 5);
        enemy.setScale(direction < 0 ? -1 : 1, 1);

        if (enemy.aiState === "stalk") {
          if (distance < 330) {
            enemy.body.setVelocityX(direction * (distance > (enemy.kind === "guardian" ? 155 : 125) ? (enemy.kind === "guardian" ? 76 : 62) : 0));
            if (distance <= (enemy.kind === "guardian" ? 174 : 142)) {
              enemy.aiState = "telegraph";
              enemy.aiTimer = enemy.kind === "guardian" ? 690 : 520;
              enemy.body.setVelocityX(0);
              enemy.warning.setAlpha(0.9);
              if (!this.reducedMotion) {
                this.tweens.add({ targets: enemy.warning, scaleX: 1.22, scaleY: 0.78, alpha: 0.42, duration: 250, yoyo: true, repeat: 1 });
              }
            }
          } else {
            enemy.body.setVelocityX(0);
          }
        } else if (enemy.aiState === "telegraph") {
          enemy.aiTimer -= delta;
          enemy.body.setVelocityX(0);
          if (enemy.aiTimer <= 0) {
            enemy.aiState = "lunge";
            enemy.aiTimer = enemy.kind === "guardian" ? 285 : 230;
            enemy.warning.setAlpha(0);
            enemy.body.setVelocityX(enemy.attackDirection * (enemy.kind === "guardian" ? 405 : 345));
            enemy.body.setVelocityY(-35);
          }
        } else if (enemy.aiState === "lunge") {
          enemy.aiTimer -= delta;
          enemy.body.setVelocityX(enemy.attackDirection * (enemy.kind === "guardian" ? 405 : 345));
          if (enemy.aiTimer <= 0) {
            enemy.aiState = "recover";
            enemy.aiTimer = 720;
            enemy.body.setVelocityX(0);
          }
        } else if (enemy.aiState === "recover") {
          enemy.aiTimer -= delta;
          enemy.body.setVelocityX(Phaser.Math.MoveTowards(enemy.body.velocity.x, 0, 900 * delta / 1000));
          if (enemy.aiTimer <= 0) enemy.aiState = "stalk";
        }
      }

      this.motes.forEach((mote, i) => {
        mote.x += Math.sin(time / 900 + i) * 0.18;
        mote.y -= 0.12;
        if (mote.y < 12) mote.y = 510;
      });
    }

    animateHero(time, moving, verticalVelocity) {
      if (this.reducedMotion) return;
      const p = this.player.parts;
      const phase = time / (moving ? 62 : 520);
      const stride = moving ? Math.sin(phase) : 0;
      const airborne = Math.abs(verticalVelocity) > 35;
      const dodging = this.dodgeTimer > 0;
      p.legL.rotation = dodging ? -0.72 : airborne ? -0.35 : stride * 0.58;
      p.legR.rotation = dodging ? 0.62 : airborne ? 0.35 : -stride * 0.58;
      p.arm.rotation = dodging ? -0.62 : moving ? -0.22 + stride * 0.15 : -0.12;
      p.cloak.rotation = dodging ? -0.18 : moving ? Math.sin(phase) * 0.065 : Math.sin(time / 650) * 0.025;
      p.body.rotation = dodging ? -0.12 : Phaser.Math.Clamp(this.player.body.velocity.x / 1100, -0.12, 0.12);
      p.body.scaleY = airborne ? 0.96 : 1 + Math.sin(time / (moving ? 190 : 430)) * 0.025;
      p.body.scaleX = dodging ? 1.12 : 1;
      p.hood.y = -25 + Math.sin(time / 430) * 1.1;
      p.eyeL.alpha = 0.82 + Math.sin(time / 380) * 0.18;
      p.eyeR.alpha = p.eyeL.alpha;
      p.shadow.scaleX = airborne ? 0.78 : 1;
      p.shadow.alpha = airborne ? 0.32 : 0.58;
      if (this.enemy?.active) {
        const breath = 1 + Math.sin(time / 290) * 0.025;
        this.enemy.setScale(this.enemy.scaleX < 0 ? -breath : breath, breath);
      }
    }

    createRoomPassages() {
      this.roomPassages = [
        { x: 900, name: "CLAREIRA DAS RAÍZES", subtitle: "A floresta se abre", entered: false },
        { x: 1660, name: "ALTAR ESQUECIDO", subtitle: "Ecos antigos despertam", entered: false }
      ];
      this.roomPassages.forEach((passage, index) => {
        const arch = this.add.graphics().setDepth(2);
        arch.lineStyle(9, index === 0 ? 0x536e5b : 0x7c7258, 0.72);
        arch.beginPath();
        arch.arc(passage.x, 484, 48, Math.PI, Math.PI * 2, false);
        arch.strokePath();
        arch.lineStyle(2, 0xb5c6a0, 0.3);
        arch.beginPath();
        arch.arc(passage.x, 484, 37, Math.PI, Math.PI * 2, false);
        arch.strokePath();
        arch.fillStyle(0x9fd9bb, 0.08);
        arch.fillEllipse(passage.x, 445, 56, 72);
        for (let n = 0; n < 3; n++) {
          arch.fillStyle(index === 0 ? 0x9fc99e : 0xc7b27f, 0.45 - n * 0.1);
          arch.fillCircle(passage.x + (n - 1) * 16, 480 - n * 7, 2 + n);
        }
      });
      this.areaToast = this.add.container(WIDTH / 2, 92).setScrollFactor(0).setDepth(20).setAlpha(0);
      const plate = this.add.rectangle(0, 0, 310, 54, 0x07100e, 0.86).setStrokeStyle(1, 0x9db89f, 0.5);
      this.areaTitle = this.add.text(0, -7, "", { fontFamily: "Cinzel, serif", fontSize: "15px", color: "#dce9d9", letterSpacing: 2 }).setOrigin(0.5);
      this.areaSubtitle = this.add.text(0, 14, "", { fontFamily: "Manrope, sans-serif", fontSize: "9px", color: "#aab9a9", letterSpacing: 1 }).setOrigin(0.5);
      this.areaToast.add([plate, this.areaTitle, this.areaSubtitle]);
    }

    createConnectedRooms() {
      // Três câmaras contínuas: cada passagem leva a um espaço com leitura visual e altura próprias.
      const g = this.add.graphics().setDepth(0);
      g.fillStyle(0x263d32, 0.18);
      g.fillRect(760, 0, 710, 500);
      g.fillStyle(0x514a36, 0.17);
      g.fillRect(1470, 0, 730, 500);

      // Clareira: raízes arqueadas e vegetação baixa.
      for (let i = 0; i < 7; i++) {
        const x = 820 + i * 92;
        g.lineStyle(8, 0x405b43, 0.42);
        g.beginPath();
        g.arc(x, 470, 38 + (i % 3) * 9, Math.PI * 1.08, Math.PI * 1.92, false);
        g.strokePath();
        g.fillStyle(0x91b47d, 0.16);
        g.fillEllipse(x + 22, 454, 24, 8);
      }

      // Altar: pilares quebrados e cristais que iluminam o caminho.
      for (let i = 0; i < 5; i++) {
        const x = 1530 + i * 145;
        const height = 95 + (i % 3) * 27;
        g.fillStyle(0x393b32, 0.82);
        g.fillRoundedRect(x, 500 - height, 24, height, 5);
        g.fillStyle(0x8f9b75, 0.32);
        g.fillRect(x + 5, 500 - height + 12, 3, height - 20);
        g.fillStyle(0xb5d8bd, 0.22);
        g.fillTriangle(x + 12, 500 - height - 24, x + 2, 500 - height + 2, x + 22, 500 - height + 2);
      }

      this.roomPlatforms = [];
      const platformSpecs = [
        { x: 1110, y: 405, width: 150, color: 0x34483b },
        { x: 1285, y: 345, width: 118, color: 0x3b4b3d },
        { x: 1785, y: 410, width: 142, color: 0x494536 }
      ];
      platformSpecs.forEach(spec => {
        const platform = this.add.rectangle(spec.x, spec.y, spec.width, 18, spec.color)
          .setStrokeStyle(2, 0x87947b, 0.58).setDepth(3);
        this.physics.add.existing(platform, true);
        this.roomPlatforms.push(platform);
        const moss = this.add.rectangle(spec.x, spec.y - 10, spec.width - 12, 3, 0x9bb58a, 0.5).setDepth(3);
        this.tweens.add({ targets: moss, alpha: 0.22, duration: 1700 + (spec.x % 4) * 120, yoyo: true, repeat: -1 });
      });

      // Pequenos marcos de navegação deixam clara a continuidade entre as salas.
      [760, 1470].forEach((x, i) => {
        const marker = this.add.graphics().setDepth(2);
        marker.lineStyle(2, i === 0 ? 0x9fc69d : 0xc4b184, 0.32);
        marker.beginPath();
        marker.moveTo(x, 70);
        marker.lineTo(x, 485);
        marker.strokePath();
        marker.fillStyle(i === 0 ? 0x9fc69d : 0xc4b184, 0.12);
        marker.fillCircle(x, 88, 18);
      });
    }

    updateRoomPassage() {
      const next = this.roomPassages.find(p => !p.entered && this.player.x >= p.x);
      if (!next) return;
      next.entered = true;
      this.areaIndex += 1;
      this.areaTitle.setText(next.name);
      this.areaSubtitle.setText(next.subtitle);
      this.areaToast.setAlpha(0);
      this.tweens.killTweensOf(this.areaToast);
      this.tweens.add({ targets: this.areaToast, alpha: 1, duration: 380, yoyo: true, hold: 1450, ease: "Sine.easeInOut" });
      if (!this.reducedMotion) {
        this.cameras.main.flash(240, this.areaIndex === 1 ? 132 : 170, this.areaIndex === 1 ? 174 : 157, this.areaIndex === 1 ? 135 : 112, false);
        this.cameras.main.shake(110, 0.0012);
      }
      this.showObjective(this.areaIndex === 1 ? "CLAREIRA DAS RAÍZES — EXPLORE AS ALTURAS" : "ALTAR ESQUECIDO — SIGA OS ECOS");
    }

    spawnDodgeTrail() {
      if (this.reducedMotion) return;
      const trail = this.add.ellipse(this.player.x - this.dodgeDirection * 13, this.player.y - 7, 34, 34, 0xa9e7c7, 0.28).setDepth(7);
      this.tweens.add({ targets: trail, alpha: 0, scaleX: 1.8, scaleY: 0.7, duration: 190, onComplete: () => trail.destroy() });
      for (let i = 0; i < 3; i++) {
        const spark = this.add.circle(this.player.x - this.dodgeDirection * (18 + i * 9), this.player.y - 10 + Phaser.Math.Between(-10, 10), 2, 0xc8f5d9, 0.8).setDepth(7);
        this.tweens.add({ targets: spark, alpha: 0, x: spark.x - this.dodgeDirection * 24, duration: 210, onComplete: () => spark.destroy() });
      }
    }

    attack() {
      const enemy = this.enemy;
      if (!enemy?.active) return;
      const direction = this.player.scaleX;
      const dx = enemy.x - this.player.x;
      const dy = Math.abs(enemy.y - this.player.y);
      if (Math.abs(dx) > 92 || dy > 66 || Math.sign(dx) !== direction) return;

      this.comboStep = this.time.now <= this.comboExpires ? (this.comboStep % 3) + 1 : 1;
      this.comboExpires = this.time.now + 780;
      const comboDamage = this.comboStep === 3 ? 2 : 1;
      enemy.hp = Math.max(0, enemy.hp - comboDamage);
      enemy.aiState = "recover";
      enemy.aiTimer = this.comboStep === 3 ? 880 : 620;
      enemy.warning.setAlpha(0);
      enemy.healthPips.forEach((pip, index) => {
        pip.setFillStyle(index < enemy.hp ? 0xd9c7a5 : 0x382c2a).setAlpha(index < enemy.hp ? 1 : 0.35);
      });
      enemy.setAlpha(0.34);
      this.time.delayedCall(115, () => { if (enemy.active) enemy.setAlpha(1); });
      const impactPower = this.comboStep === 3 ? 330 : 205;
      enemy.body.setVelocity(direction * impactPower, this.comboStep === 3 ? -155 : -95);
      if (!this.reducedMotion) this.cameras.main.shake(this.comboStep === 3 ? 125 : 75, this.comboStep === 3 ? 0.005 : 0.0025);

      // Golpes encadeados mudam o arco e o peso do impacto.
      const slash = this.add.graphics().setDepth(8);
      const slashColor = this.comboStep === 3 ? 0xf1d7a0 : 0xd8f5df;
      slash.lineStyle(this.comboStep === 3 ? 8 : 5, slashColor, 0.9);
      slash.beginPath();
      if (this.comboStep === 1) {
        slash.arc(this.player.x + direction * 17, this.player.y - 17, 48, direction > 0 ? -1.15 : Math.PI + 0.1, direction > 0 ? 0.55 : Math.PI + 1.8, false);
      } else if (this.comboStep === 2) {
        slash.arc(this.player.x + direction * 12, this.player.y - 8, 54, direction > 0 ? -0.7 : Math.PI - 0.2, direction > 0 ? 1.1 : Math.PI + 0.9, false);
      } else {
        slash.moveTo(this.player.x - direction * 8, this.player.y - 48);
        slash.lineTo(this.player.x + direction * 52, this.player.y - 12);
        slash.lineTo(this.player.x + direction * 92, this.player.y + 18);
      }
      slash.strokePath();
      this.tweens.add({ targets: slash, alpha: 0, scaleX: 1.22, scaleY: 1.22, duration: this.reducedMotion ? 1 : 190, onComplete: () => slash.destroy() });

      const bladeAngle = this.comboStep === 1 ? 35 : this.comboStep === 2 ? -55 : 72;
      this.player.parts.blade.setAngle(direction > 0 ? bladeAngle : 180 - bladeAngle);
      this.player.parts.arm.rotation = direction > 0 ? -0.9 : 0.9;
      this.time.delayedCall(155, () => {
        if (this.player?.active) {
          this.player.parts.blade.setAngle(direction > 0 ? -25 : 205);
          this.player.parts.arm.rotation = -0.22;
        }
      });

      // Faíscas de impacto e pausa visual curta no golpe final.
      const burstCount = this.comboStep === 3 ? 9 : 5;
      for (let i = 0; i < burstCount; i++) {
        const spark = this.add.circle(enemy.x, enemy.y - 8, this.comboStep === 3 ? 3 : 2, slashColor, 0.9).setDepth(9);
        const angle = (Math.PI * 2 * i) / burstCount;
        this.tweens.add({
          targets: spark,
          x: spark.x + Math.cos(angle) * (this.comboStep === 3 ? 38 : 24),
          y: spark.y + Math.sin(angle) * (this.comboStep === 3 ? 32 : 20),
          alpha: 0, scale: 0.2, duration: 230,
          onComplete: () => spark.destroy()
        });
      }

      if (enemy.hp <= 0) {
        enemy.warning.destroy();
        enemy.destroy();
        this.enemy = null;
        if (enemy.kind === "guardian") {
          this.guardianDefeated = true;
          this.exit.setAlpha(1);
          if (!this.reducedMotion) this.tweens.add({ targets: this.exit, alpha: 0.58, duration: 650, yoyo: true, repeat: 2 });
          this.showObjective("GUARDIÃO SILENCIADO — O PORTAL ESTÁ LIVRE");
        } else {
          if (this.memory?.body) this.memory.body.enable = true;
          this.showObjective("A CRIATURA CAIU — RECUPERE O FRAGMENTO");
        }
      }
    }

    onEnemyContact() {
      if (!this.enemy?.active || this.invulnerable > 0 || this.gameState !== "playing") return;
      const now = this.time.now;
      if (this.enemy.aiState !== "lunge" || now < this.enemy.nextContact) return;
      this.enemy.nextContact = now + 850;
      this.enemy.aiState = "recover";
      this.enemy.aiTimer = 720;
      this.enemy.warning.setAlpha(0);
      this.hp = Math.max(0, this.hp - 1);
      if (!this.reducedMotion) this.cameras.main.shake(130, 0.004);
      this.invulnerable = 950;
      this.player.body.setVelocityY(-220);
      this.player.body.setVelocityX(this.player.x < this.enemy.x ? -230 : 230);
      this.updateHud();
      if (this.hp <= 0) this.finishRun(false);
    }

    startGame() {
      if (this.gameState !== "ready") return;
      this.gameState = "playing";
      this.physics.resume();
    }

    collectMemory() {
      if (!this.memory?.active || this.gameState !== "playing") return;
      this.memory.destroy();
      this.memory = null;
      this.memories = 1;
      this.exit.setAlpha(0.35);
      this.enemy = this.createEnemy(1850, 430, "guardian");
      this.physics.add.collider(this.enemy, this.ground);
      this.physics.add.overlap(this.player, this.enemy, this.onEnemyContact, null, this);
      this.updateHud();
      this.showObjective("UM GUARDIÃO DESPERTOU — PREPARE-SE");
    }

    enterExit() {
      if (this.memories < 1 || !this.guardianDefeated || this.gameState !== "playing") return;
      this.finishRun(true);
    }

    finishRun(won) {
      this.gameState = won ? "won" : "lost";
      this.physics.pause();
      this.player.parts.body.setFillStyle(won ? 0x8bbda0 : 0x75494a);
      const title = won ? "ECO RECUPERADO" : "A FLORESTA TE RECLAMOU";
      const subtitle = won
        ? "O primeiro fragmento voltou a despertar.\nSua jornada está apenas começando."
        : "Sua luz se apagou entre as raízes.\nPressione R para tentar novamente.";
      document.getElementById("objective").textContent = won ? "CAPÍTULO CONCLUÍDO" : "FIM DE JOGO";
      const panel = document.getElementById("result");
      if (panel) {
        panel.querySelector("h2").textContent = title;
        panel.querySelector(".result-message").textContent = subtitle;
        panel.classList.add("visible");
      }
    }

    showObjective(message) {
      const objective = document.getElementById("objective");
      if (objective) objective.textContent = message;
    }

    updateHud() {
      const health = document.getElementById("health");
      const count = document.getElementById("memory-count");
      if (health) health.innerHTML = [0, 1, 2]
        .map(i => '<span class="' + (i >= this.hp ? "empty" : "") + '"></span>').join("");
      if (count) count.textContent = String(this.memories);
    }

    restartRun() {
      if (this.gameState === "playing" && this.hp > 0) return;
      document.getElementById("result")?.classList.remove("visible");
      this.autoStart = true;
      this.scene.restart();
    }
  }

  const game = new Phaser.Game({
    type: Phaser.AUTO,
    parent: "game",
    width: WIDTH,
    height: HEIGHT,
    backgroundColor: "#101c1c",
    physics: { default: "arcade", arcade: { gravity: { y: 950 }, debug: false } },
    scale: { mode: Phaser.Scale.FIT, autoCenter: Phaser.Scale.CENTER_BOTH },
    scene: [ForestScene]
  });

  document.getElementById("result-restart").addEventListener("click", () => {
    sceneRef?.restartRun();
  });

  document.getElementById("start-button").addEventListener("click", () => {
    document.getElementById("intro").classList.add("hidden");
    document.getElementById("hud").classList.add("visible");
    sceneRef?.startGame();
  });

  window.addEventListener("blur", () => {
    held.left = held.right = held.attack = held.jump = false;
    if (sceneRef) { sceneRef.jumpQueued = false; sceneRef.dodgeQueued = false; }
  });

  document.querySelectorAll(".mobile-controls button").forEach(button => {
    const key = button.dataset.key;
    const down = event => {
      event.preventDefault();
      if (key === "left" || key === "right") held[key] = true;
      if (key === "attack") held.attack = true;
      if (key === "jump" && sceneRef) { sceneRef.jumpQueued = true; held.jump = true; }
      if (key === "dodge" && sceneRef) sceneRef.dodgeQueued = true;
    };
    const up = event => {
      event.preventDefault();
      if (key === "left" || key === "right" || key === "attack") held[key] = false;
      if (key === "jump") held.jump = false;
    };
    button.addEventListener("pointerdown", down);
    button.addEventListener("pointerup", up);
    button.addEventListener("pointerleave", up);
    button.addEventListener("pointercancel", up);
  });
})();