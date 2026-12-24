(() => {
  const W = 960, H = 540;
  let sceneRef;
  const held = {left:false,right:false,attack:false};
  let started = false;

  class ForestScene extends Phaser.Scene {
    constructor(){ super('forest'); this.hp=3; this.memories=0; this.invulnerable=0; this.attackCooldown=0; this.dodgeTimer=0; }
    create(){
      sceneRef=this;
      this.physics.world.setBounds(0,0,2200,540);
      this.cameras.main.setBounds(0,0,2200,540);
      this.makeWorld();
      this.platforms=this.physics.add.staticGroup();
      const ground=this.add.rectangle(1100,520,2200,70,0x172321).setOrigin(.5);
      this.physics.add.existing(ground,true); this.platforms.add(ground);
      this.add.rectangle(1100,484,2200,3,0x667466,.55);
      this.player=this.makeHero(145,430);
      this.physics.add.collider(this.player,this.platforms);
      this.enemy=this.makeEnemy(720,438);
      this.physics.add.collider(this.enemy,this.platforms);
      this.physics.add.overlap(this.player,this.enemy,()=>this.enemyContact());
      this.memory=this.add.container(1550,420);
      const glow=this.add.circle(0,0,22,0x9de4cf,.13);
      const shard=this.add.polygon(0,0,[0,-17,9,-3,0,18,-9,-3],0xb5e9d5).setStrokeStyle(2,0xe0fff0);
      this.memory.add([glow,shard]);
      this.physics.add.existing(this.memory);
      this.memory.body.setCircle(20);
      this.physics.add.overlap(this.player,this.memory,()=>this.collectMemory(),null,this);
      this.cursors=this.input.keyboard.createCursorKeys();
      this.keys=this.input.keyboard.addKeys('A,D,W,J,SHIFT,SPACE');
      this.cameras.main.startFollow(this.player,true,.08,.08);
      this.cameras.main.setZoom(1);
      this.addParticles();
      this.updateHud();
      this.input.keyboard.on('keydown-R',()=>this.resetGame());
    }
    makeWorld(){
      const bg=this.add.graphics();
      bg.fillGradientStyle(0x142522,0x142522,0x0a1114,0x0a1114,1); bg.fillRect(0,0,2200,540);
      for(let i=0;i<40;i++){
        const x=i*62+Phaser.Math.Between(-25,25),h=Phaser.Math.Between(130,340),w=Phaser.Math.Between(20,55);
        bg.fillStyle(i%3===0?0x20352e:0x14231f,.8); bg.fillEllipse(x,450-h/2,w,h);
        bg.fillStyle(0x31483a,.32); bg.fillEllipse(x-8,450-h/2,w*.35,h*.8);
      }
      for(let i=0;i<16;i++){
        const x=i*145+40;
        bg.lineStyle(3,0x0a1513,.9); bg.beginPath(); bg.moveTo(x,0); bg.lineTo(x+Phaser.Math.Between(-30,30),500); bg.strokePath();
      }
      for(let i=0;i<30;i++) this.add.circle(Phaser.Math.Between(0,2200),Phaser.Math.Between(80,420),Phaser.Math.Between(1,3),0xa8cdb4,.18);
      this.add.rectangle(1100,500,2200,80,0x0a1212).setDepth(1);
    }
    makeHero(x,y){
      const c=this.add.container(x,y);
      const shadow=this.add.ellipse(0,28,43,10,0x020706,.6);
      const cloak=this.add.triangle(0,4,-21,-20,21,-20,0,34,0x273b36).setStrokeStyle(2,0x60786a);
      const body=this.add.ellipse(0,-7,30,38,0x53695d).setStrokeStyle(2,0x9bad91);
      const hood=this.add.circle(0,-24,18,0x172421).setStrokeStyle(2,0x839b88);
      const face=this.add.ellipse(0,-22,19,15,0x080f10);
      const eye1=this.add.ellipse(-5,-23,4,7,0xa5efd0),eye2=this.add.ellipse(5,-23,4,7,0xa5efd0);
      const blade=this.add.rectangle(22,0,27,4,0xb9c7b8).setAngle(-25).setOrigin(0,0.5);
      c.add([shadow,cloak,body,hood,face,eye1,eye2,blade]); c.setSize(32,58);
      this.physics.add.existing(c);
      c.body.setSize(25,50).setOffset(-12,-25).setCollideWorldBounds(true);
      c.parts={cloak,body,hood,eye1,eye2,blade,shadow};
      return c;
    }
    makeEnemy(x,y){
      const c=this.add.container(x,y);
      c.add([this.add.ellipse(0,18,42,12,0x020606,.6),this.add.ellipse(0,0,42,30,0x5a3436).setStrokeStyle(2,0x9c6860),this.add.circle(-10,-5,4,0xf0b58c),this.add.circle(10,-5,4,0xf0b58c),this.add.triangle(0,-17,-12,-8,12,-8,0,10,0x2a191b)]);
      this.physics.add.existing(c); c.body.setSize(38,28).setOffset(-19,-5).setCollideWorldBounds(true); c.hp=3; c.direction=-1; return c;
    }
    addParticles(){
      this.motes=[];
      for(let i=0;i<35;i++){const p=this.add.circle(Phaser.Math.Between(0,2200),Phaser.Math.Between(30,500),Phaser.Math.Between(1,2),0xb9d8c3,.45).setDepth(3);this.motes.push(p);}
    }
    update(t,dt){
      if(!this.player?.active)return;
      const b=this.player.body, left=this.cursors.left.isDown||this.keys.A.isDown||held.left, right=this.cursors.right.isDown||this.keys.D.isDown||held.right;
      const speed=this.dodgeTimer>0?430:190;
      if(left){b.setVelocityX(-speed);this.player.setScale(-1,1);} else if(right){b.setVelocityX(speed);this.player.setScale(1,1);} else b.setVelocityX(Phaser.Math.Linear(b.velocity.x,0,.22));
      const jump=Phaser.Input.Keyboard.JustDown(this.cursors.up)||Phaser.Input.Keyboard.JustDown(this.keys.W)||Phaser.Input.Keyboard.JustDown(this.keys.SPACE);
      if(jump&&b.blocked.down)b.setVelocityY(-430);
      if((Phaser.Input.Keyboard.JustDown(this.keys.SHIFT)||this.dodgePressed)&&this.dodgeTimer<=0){this.dodgeTimer=230;this.invulnerable=420;this.dodgePressed=false;}
      if(this.dodgeTimer>0)this.dodgeTimer-=dt;
      if(this.invulnerable>0){this.invulnerable-=dt;this.player.setAlpha(Math.floor(t/70)%2?.45:1);}else this.player.setAlpha(1);
      if((Phaser.Input.Keyboard.JustDown(this.keys.J)||held.attack)&&t-this.attackCooldown>420){this.attackCooldown=t;this.attack();}
      if(this.enemy?.active){const dx=this.player.x-this.enemy.x;if(Math.abs(dx)<250){this.enemy.body.setVelocityX(Math.sign(dx)*55);this.enemy.setScale(dx<0?-1:1,1);}else this.enemy.body.setVelocityX(0);}
      this.motes.forEach((p,i)=>{p.x+=Math.sin(t/900+i)*.18;p.y-=.12;if(p.y<15)p.y=520;});
      if(this.enemy?.active)this.enemy.rotation=Math.sin(t/220)*.025;
    }
    attack(){
      const e=this.enemy;if(!e?.active)return;
      const dir=this.player.scaleX;
      if(Math.abs(e.x-this.player.x)<78&&Math.abs(e.y-this.player.y)<60&&Math.sign(e.x-this.player.x)===dir){
        e.hp--;e.setTint(0xffffff);this.time.delayedCall(100,()=>e?.active&&e.clearTint());
        e.body.setVelocityX(dir*230);e.body.setVelocityY(-90);
        if(e.hp<=0){e.destroy();this.enemy=null;this.add.text(720,385,'ECO SILENCIADO',{fontFamily:'Cinzel',fontSize:'13px',color:'#d5c4a0'}).setDepth(5);}
      }
    }
    enemyContact(){
      if(this.invulnerable>0||!this.enemy?.active||this.player.y+12<this.enemy.y-18)return;
      this.hp--;this.invulnerable=950;this.player.body.setVelocityY(-210);this.player.body.setVelocityX(this.player.x<this.enemy.x?-220:220);this.updateHud();
      if(this.hp<=0){this.add.text(this.player.x,this.player.y-80,'A FLORESTA TE RECLAMA\nPressione R para recomeçar',{fontFamily:'Cinzel',fontSize:'18px',color:'#e4c7a3',align:'center'}).setOrigin(.5).setScrollFactor(0).setDepth(10);this.physics.pause();}
    }
    collectMemory(){if(!this.memory?.active)return;this.memory.destroy();this.memories++;document.getElementById('objective').textContent='FRAGMENTO RECUPERADO — SIGA EM FRENTE';this.updateHud();}
    updateHud(){document.getElementById('health').innerHTML=[0,1,2].map(i=>'<span class="'+(i>=this.hp?'empty':'')+'"></span>').join('');document.getElementById('memory-count').textContent=this.memories;}
    resetGame(){this.scene.restart();this.physics.resume();}
  }
  const game=new Phaser.Game({type:Phaser.AUTO,parent:'game',width:W,height:H,backgroundColor:'#101c1c',physics:{default:'arcade',arcade:{gravity:{y:950},debug:false}},scale:{mode:Phaser.Scale.FIT,autoCenter:Phaser.Scale.CENTER_BOTH},scene:[ForestScene]});
  document.getElementById('start-button').addEventListener('click',()=>{started=true;document.getElementById('intro').classList.add('hidden');document.getElementById('hud').classList.add('visible');});
  document.querySelectorAll('.mobile-controls button').forEach(btn=>{
    const key=btn.dataset.key;
    const down=e=>{e.preventDefault();if(key==='left'||key==='right')held[key]=true;else if(key==='attack')held.attack=true;else if(key==='jump'&&sceneRef?.player?.body?.blocked.down)sceneRef.player.body.setVelocityY(-430);else if(key==='dodge'&&sceneRef)sceneRef.dodgePressed=true;};
    const up=e=>{e.preventDefault();if(key==='left'||key==='right')held[key]=false;if(key==='attack')held.attack=false;};
    btn.addEventListener('pointerdown',down);btn.addEventListener('pointerup',up);btn.addEventListener('pointerleave',up);btn.addEventListener('pointercancel',up);
  });
})();