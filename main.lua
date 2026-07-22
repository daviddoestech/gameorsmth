-- main.lua
-- Techzaster Arena: Expanded Edition
-- Waves, bosses, quests, achievements, shop, upgrades, weapons, combos, particles.
-- Created by David Does Tech

--------------------------------------------------------------------
-- CONSTANTS / DATA TABLES
--------------------------------------------------------------------

local SAVE_FILE = "save.dat"
local WAVE_DURATION = 20

local ENEMY_TYPES = {
    glitchling = {speed=210, radius=15, hp=20,  armor=0, color={1,0.3,0.3},   behavior="zigzag",   scoreValue=10,  coinValue=2},
    swarmer    = {speed=260, radius=10, hp=8,   armor=0, color={1,0.6,0.1},   behavior="swarm",    scoreValue=5,   coinValue=1},
    phantom    = {speed=140, radius=18, hp=26,  armor=0, color={0.65,0.2,1}, behavior="teleport", scoreValue=15,  coinValue=3},
    tank       = {speed=60,  radius=32, hp=90,  armor=5, color={0.35,0.35,0.45}, behavior="chase",  scoreValue=25,  coinValue=6},
    sniper     = {speed=80,  radius=16, hp=22,  armor=0, color={0,0.8,0.8},  behavior="sniper",   scoreValue=20,  coinValue=5},
    splitter   = {speed=120, radius=22, hp=30,  armor=0, color={0.85,0.85,0}, behavior="splitter", scoreValue=15,  coinValue=4},
    minisplit  = {speed=170, radius=12, hp=10,  armor=0, color={0.85,0.85,0}, behavior="chase",    scoreValue=6,   coinValue=2},
    overlord   = {speed=90,  radius=46, hp=180, armor=2, color={1,0,0.55},   behavior="spiral",   scoreValue=120, coinValue=30, isBoss=true},
    core       = {speed=45,  radius=62, hp=450, armor=4, color={0.95,0.95,1}, behavior="core",     scoreValue=600, coinValue=120, isBoss=true},
}

local SHOP_UPGRADES = {
    {id="damage",   key="damage",   name="Damage +5",        desc="Increase bullet damage",   baseCost=20, costMult=1.4,  maxLevel=10},
    {id="hp",       key="hp",       name="Max HP +20",       desc="Increase maximum health",  baseCost=25, costMult=1.4,  maxLevel=10},
    {id="speed",    key="speed",    name="Speed +15",        desc="Move faster",              baseCost=15, costMult=1.35, maxLevel=8},
    {id="firerate", key="firerate", name="Fire Rate Up",     desc="Shoot faster",              baseCost=30, costMult=1.5,  maxLevel=8},
    {id="dash",     key="dash",     name="Dash Cooldown -",  desc="Dash more often",           baseCost=20, costMult=1.45, maxLevel=6},
}

local SHOP_WEAPONS = {
    {id="spread", name="Spread Shot",     desc="Fire 3 bullets in a spread", cost=120},
    {id="laser",  name="Piercing Laser",  desc="Fast piercing beam shot",    cost=180},
    {id="homing", name="Homing Rounds",   desc="Bullets track your cursor",  cost=160},
}

local QUESTS = {
    {id="q_kills10",    desc="Defeat 10 enemies",           statKey="totalKills",         target=10,  reward=20},
    {id="q_kills50",    desc="Defeat 50 enemies",           statKey="totalKills",         target=50,  reward=60},
    {id="q_kills200",   desc="Defeat 200 enemies",          statKey="totalKills",         target=200, reward=150},
    {id="q_wave5",      desc="Reach Wave 5",                statKey="wavesReached",       target=5,   reward=30},
    {id="q_wave10",     desc="Reach Wave 10",                statKey="wavesReached",       target=10,  reward=75},
    {id="q_wave20",     desc="Reach Wave 20",                statKey="wavesReached",       target=20,  reward=200},
    {id="q_powerups5",  desc="Collect 5 power-ups",         statKey="powerupsCollected",  target=5,   reward=15},
    {id="q_powerups25", desc="Collect 25 power-ups",        statKey="powerupsCollected",  target=25,  reward=50},
    {id="q_boss1",      desc="Defeat a boss",                statKey="bossesKilled",       target=1,   reward=50},
    {id="q_boss5",      desc="Defeat 5 bosses",              statKey="bossesKilled",       target=5,   reward=180},
    {id="q_combo10",    desc="Reach a 10x combo streak",    statKey="maxCombo",           target=10,  reward=25},
    {id="q_combo20",    desc="Reach a 20x combo streak",    statKey="maxCombo",           target=20,  reward=70},
    {id="q_dash20",     desc="Dash 20 times",                statKey="dashCount",          target=20,  reward=15},
    {id="q_dash100",    desc="Dash 100 times",               statKey="dashCount",          target=100, reward=60},
}

local ACHIEVEMENTS = {
    {id="a_first_blood",  desc="Get your first kill",             check=function(s) return s.totalKills>=1 end},
    {id="a_slayer",        desc="Defeat 100 enemies",              check=function(s) return s.totalKills>=100 end},
    {id="a_exterminator",  desc="Defeat 500 enemies",              check=function(s) return s.totalKills>=500 end},
    {id="a_survivor",      desc="Reach Wave 15",                    check=function(s) return s.wavesReached>=15 end},
    {id="a_legend",        desc="Reach Wave 30",                    check=function(s) return s.wavesReached>=30 end},
    {id="a_boss_slayer",   desc="Defeat 3 bosses",                  check=function(s) return s.bossesKilled>=3 end},
    {id="a_combo_king",    desc="Reach a 20x combo",                check=function(s) return s.maxCombo>=20 end},
    {id="a_dash_master",   desc="Dash 100 times",                   check=function(s) return s.dashCount>=100 end},
    {id="a_rich",          desc="Earn 500 total coins",             check=function(s) return s.totalCoinsEarned>=500 end},
    {id="a_untouchable",   desc="Clear a wave without taking damage", check=function(s) return s.noHitWaveCleared end},
}

--------------------------------------------------------------------
-- SAVE / LOAD
--------------------------------------------------------------------

local function defaultUpgrades()
    return {damage=0, hp=0, speed=0, firerate=0, dash=0}
end

local function defaultStats()
    return {
        totalKills=0, powerupsCollected=0, bossesKilled=0, maxCombo=0,
        dashCount=0, wavesReached=1, totalCoinsEarned=0, noHitWaveCleared=false
    }
end

function saveGame()
    local parts = {}
    table.insert(parts, "return {\n")
    table.insert(parts, "highscore="..highscore..",\n")
    table.insert(parts, "coins="..coins..",\n")
    table.insert(parts, string.format(
        "upgrades={damage=%d,hp=%d,speed=%d,firerate=%d,dash=%d},\n",
        upgrades.damage, upgrades.hp, upgrades.speed, upgrades.firerate, upgrades.dash))

    table.insert(parts, "weapons={")
    for k,v in pairs(unlockedWeapons) do
        if v then table.insert(parts, string.format("[%q]=true,", k)) end
    end
    table.insert(parts, "},\n")

    table.insert(parts, "quests={")
    for k,v in pairs(questsCompleted) do
        if v then table.insert(parts, string.format("[%q]=true,", k)) end
    end
    table.insert(parts, "},\n")

    table.insert(parts, "achievements={")
    for k,v in pairs(achievementsUnlocked) do
        if v then table.insert(parts, string.format("[%q]=true,", k)) end
    end
    table.insert(parts, "},\n")

    table.insert(parts, string.format(
        "stats={totalKills=%d,powerupsCollected=%d,bossesKilled=%d,maxCombo=%d,dashCount=%d,wavesReached=%d,totalCoinsEarned=%d,noHitWaveCleared=%s},\n",
        stats.totalKills, stats.powerupsCollected, stats.bossesKilled, stats.maxCombo,
        stats.dashCount, stats.wavesReached, stats.totalCoinsEarned, tostring(stats.noHitWaveCleared)))

    table.insert(parts, "}\n")
    love.filesystem.write(SAVE_FILE, table.concat(parts))
end

function loadGame()
    highscore = 0
    coins = 0
    upgrades = defaultUpgrades()
    unlockedWeapons = {}
    questsCompleted = {}
    achievementsUnlocked = {}
    stats = defaultStats()

    if love.filesystem.getInfo(SAVE_FILE) then
        local chunk = love.filesystem.load(SAVE_FILE)
        if chunk then
            local ok, result = pcall(chunk)
            if ok and type(result)=="table" then
                highscore = result.highscore or 0
                coins = result.coins or 0
                upgrades = result.upgrades or defaultUpgrades()
                unlockedWeapons = result.weapons or {}
                questsCompleted = result.quests or {}
                achievementsUnlocked = result.achievements or {}
                stats = result.stats or defaultStats()
            end
        end
    end
end

--------------------------------------------------------------------
-- NOTIFICATIONS / FX HELPERS
--------------------------------------------------------------------

function notify(text)
    table.insert(notifications, {text=text, timer=3})
end

function spawnParticles(x,y,color,count)
    count = count or 8
    for i=1,count do
        local ang = math.random()*math.pi*2
        local spd = math.random(60,220)
        table.insert(particles, {
            x=x, y=y,
            dx=math.cos(ang)*spd, dy=math.sin(ang)*spd,
            life=math.random(20,40)/60, maxLife=0.5,
            color=color, size=math.random(2,5)
        })
    end
end

function spawnFloatingText(x,y,text,color)
    table.insert(floatingTexts, {x=x, y=y, text=text, life=0.8, color=color})
end

--------------------------------------------------------------------
-- LOAD
--------------------------------------------------------------------

function love.load()
    love.window.setTitle("Techzaster Arena")
    love.window.setMode(1000, 700)

    gameState = "start" -- start / guide / playing / paused / shop / quests / dead
    previousState = "start"

    arena = {x=80, y=50, width=840, height=600}

    player = {
        name = "Techzaster",
        x=500, y=350,
        baseSpeed=260, speed=260,
        hp=100, maxHp=100,
        img=love.graphics.newImage("assets/techzaster.jpg"),
        scale=1.5, radius=20,
        dashTimer=0, dashDuration=0.2, dashCooldown=1, dashCooldownMax=1,
        isDashing=false,
        idleOffset=0, idleDir=1,
        shakeTimer=0,
        shieldHP=0, shieldMax=60,
        weapon="default",
        fireCooldown=0, fireRateBase=0.25,
        damage=10,
        rapidfireTimer=0, magnetTimer=0,
        tookDamageThisWave=false
    }

    bullets = {}
    enemies = {}
    powerups = {}
    particles = {}
    floatingTexts = {}
    notifications = {}

    spawnTimer = 0
    spawnInterval = 1.5
    waveTimer = 0

    comboCount = 0
    comboTimer = 0
    comboMultiplier = 1
    comboWindow = 2.2

    font = love.graphics.newFont(18)
    bigFont = love.graphics.newFont(40)
    smallFont = love.graphics.newFont(14)

    startPulse = 0
    startDir = 1

    loadGame()
    applyUpgrades()

    guideText = [[
HOW TO PLAY:
- Move with WASD
- Aim & shoot with Mouse (hold to fire)
- Dash with SHIFT (short invincible burst)
- Switch weapons with 1 / 2 / 3 / 4
- Press P for the Shop, TAB for Quests
- Press ESC to pause
- Collect power-ups, complete quests, and survive!

ENEMIES:
- Glitchling: fast zig-zag
- Swarmer: weak, attacks in packs
- Phantom: teleports and fires homing shots
- Tank: slow, armored, high HP
- Sniper: fires precise long-range shots
- Splitter: splits into minis on death
- Overlord (boss): spiral bullet storms
- The Core (boss): relentless final threat

POWER-UPS:
- Yellow: bonus score   Blue: speed boost
- Green: heal   Cyan: shield   Gold: coins
- Purple: magnet   Pink: rapid fire

TOOLS USED:
- Love2D (Lua)

CREDITS:
- Created by David Does Tech

Press ENTER to start playing!
]]
end

function applyUpgrades()
    player.maxHp = 100 + upgrades.hp*20
    player.damage = 10 + upgrades.damage*5
    player.baseSpeed = 260 + upgrades.speed*15
    player.fireRateBase = math.max(0.06, 0.25 - upgrades.firerate*0.02)
    player.dashCooldownMax = math.max(0.3, 1 - upgrades.dash*0.1)
    if player.hp and player.hp > player.maxHp then player.hp = player.maxHp end
end

function resetRun()
    player.hp = player.maxHp
    player.x = 500
    player.y = 350
    player.shieldHP = 0
    player.weapon = "default"
    player.fireCooldown = 0
    player.rapidfireTimer = 0
    player.magnetTimer = 0
    player.isDashing = false
    player.dashTimer = 0
    player.dashCooldown = player.dashCooldownMax
    player.tookDamageThisWave = false

    bullets = {}
    enemies = {}
    powerups = {}
    particles = {}
    floatingTexts = {}

    score = 0
    wave = 1
    waveTimer = 0
    spawnTimer = 0
    spawnInterval = 1.5

    comboCount = 0
    comboTimer = 0
    comboMultiplier = 1

    gameState = "playing"
end

--------------------------------------------------------------------
-- QUEST / ACHIEVEMENT CHECKS
--------------------------------------------------------------------

function checkQuests()
    for _,q in ipairs(QUESTS) do
        if not questsCompleted[q.id] then
            local value = stats[q.statKey] or 0
            if value >= q.target then
                questsCompleted[q.id] = true
                addCoins(q.reward)
                notify("Quest complete: "..q.desc.." (+"..q.reward.." coins)")
            end
        end
    end
end

function checkAchievements()
    for _,a in ipairs(ACHIEVEMENTS) do
        if not achievementsUnlocked[a.id] and a.check(stats) then
            achievementsUnlocked[a.id] = true
            addCoins(10)
            notify("Achievement unlocked: "..a.desc)
        end
    end
end

function addCoins(n)
    coins = coins + n
    stats.totalCoinsEarned = stats.totalCoinsEarned + n
end

--------------------------------------------------------------------
-- SPAWNING
--------------------------------------------------------------------

function randomEdgePosition()
    local side = math.random(4)
    local x,y
    if side==1 then x,y = math.random(50,arena.width-50), -50
    elseif side==2 then x,y = math.random(50,arena.width-50), arena.height+50
    elseif side==3 then x,y = -50, math.random(50,arena.height-50)
    else x,y = arena.width+50, math.random(50,arena.height-50) end
    return x,y
end

function makeEnemy(typeName, x, y)
    local def = ENEMY_TYPES[typeName]
    return {
        x=x, y=y, type=typeName,
        speed=def.speed, radius=def.radius, hp=def.hp, maxHp=def.hp, armor=def.armor,
        color=def.color, behavior=def.behavior,
        scoreValue=def.scoreValue, coinValue=def.coinValue, isBoss=def.isBoss,
        teleportTimer=0, shootTimer=math.random()*1, wanderAngle=math.random()*math.pi*2,
        alreadySplit=false
    }
end

function spawnEnemy()
    local pool = {"glitchling","swarmer"}
    local w = math.floor(wave)
    if w>=3 then table.insert(pool,"phantom") end
    if w>=4 then table.insert(pool,"tank") end
    if w>=6 then table.insert(pool,"sniper") end
    if w>=8 then table.insert(pool,"splitter") end

    local typeName = pool[math.random(#pool)]

    if typeName=="swarmer" then
        local x,y = randomEdgePosition()
        for i=1,3 do
            table.insert(enemies, makeEnemy("swarmer", x+math.random(-20,20), y+math.random(-20,20)))
        end
    else
        local x,y = randomEdgePosition()
        table.insert(enemies, makeEnemy(typeName, x, y))
    end
end

function spawnBoss(typeName)
    local x,y = arena.width/2, -80
    local boss = makeEnemy(typeName, x, y)
    table.insert(enemies, boss)
    notify((typeName=="core") and "THE CORE has arrived!" or "Overlord boss incoming!")
end

function spawnPowerup(x,y)
    local types = {"score","speed","health","shield","coin","magnet","rapidfire"}
    table.insert(powerups, {x=x, y=y, type=types[math.random(#types)], timer=0})
end

--------------------------------------------------------------------
-- PLAYER HELPERS
--------------------------------------------------------------------

function constrainPlayer()
    local minX,maxX = player.radius, arena.width - player.radius
    local minY,maxY = player.radius, arena.height - player.radius
    player.x = math.max(minX, math.min(player.x, maxX))
    player.y = math.max(minY, math.min(player.y, maxY))
end

function damagePlayer(amount)
    player.tookDamageThisWave = true
    if player.shieldHP > 0 then
        local absorbed = math.min(player.shieldHP, amount)
        player.shieldHP = player.shieldHP - absorbed
        amount = amount - absorbed
    end
    if amount > 0 then
        player.hp = player.hp - amount
    end
    player.shakeTimer = 0.2
    if player.hp <= 0 then
        player.hp = 0
        gameState = "dead"
        if score > highscore then highscore = score end
        saveGame()
    end
end

function fireWeapon()
    local mx,my = love.mouse.getPosition()
    local targetX = mx - arena.x
    local targetY = my - arena.y
    local dx = targetX - player.x
    local dy = targetY - player.y
    local dist = math.sqrt(dx*dx + dy*dy)
    if dist == 0 then dist = 1 end
    local ndx, ndy = dx/dist, dy/dist

    local cooldown = player.fireRateBase
    if player.rapidfireTimer > 0 then cooldown = cooldown * 0.5 end

    if player.weapon=="default" then
        table.insert(bullets, {x=player.x,y=player.y,dx=ndx*520,dy=ndy*520,owner="player",damage=player.damage})
    elseif player.weapon=="spread" then
        for _,offset in ipairs({-0.26,0,0.26}) do
            local ang = math.atan(ndy,ndx) + offset
            table.insert(bullets, {x=player.x,y=player.y,dx=math.cos(ang)*500,dy=math.sin(ang)*500,owner="player",damage=player.damage*0.7})
        end
    elseif player.weapon=="laser" then
        table.insert(bullets, {x=player.x,y=player.y,dx=ndx*760,dy=ndy*760,owner="player",damage=player.damage*0.6,pierce=true,hitSet={}})
    elseif player.weapon=="homing" then
        table.insert(bullets, {x=player.x,y=player.y,dx=ndx*380,dy=ndy*380,owner="player",damage=player.damage,homing=true})
    end

    player.fireCooldown = cooldown
end

--------------------------------------------------------------------
-- UPDATE
--------------------------------------------------------------------

function love.update(dt)
    -- notifications always tick down
    for i=#notifications,1,-1 do
        notifications[i].timer = notifications[i].timer - dt
        if notifications[i].timer <= 0 then table.remove(notifications,i) end
    end

    if gameState=="start" then
        startPulse = startPulse + startDir*dt
        if startPulse>0.3 or startPulse<-0.3 then startDir=-startDir end
        return
    end

    if gameState=="guide" or gameState=="dead" or gameState=="paused"
       or gameState=="shop" or gameState=="quests" then
        return
    end

    -- gameState == "playing"

    player.idleOffset = player.idleOffset + player.idleDir*20*dt
    if math.abs(player.idleOffset)>5 then player.idleDir=-player.idleDir end

    if player.isDashing then
        player.dashTimer = player.dashTimer - dt
        if player.dashTimer<=0 then player.isDashing=false end
    else
        player.dashCooldown = math.min(player.dashCooldown+dt, player.dashCooldownMax)
    end

    local moveSpeed = player.baseSpeed
    if player.isDashing then moveSpeed = moveSpeed*2.2 end
    if love.keyboard.isDown("w") then player.y = player.y - moveSpeed*dt end
    if love.keyboard.isDown("s") then player.y = player.y + moveSpeed*dt end
    if love.keyboard.isDown("a") then player.x = player.x - moveSpeed*dt end
    if love.keyboard.isDown("d") then player.x = player.x + moveSpeed*dt end
    constrainPlayer()

    if player.fireCooldown > 0 then player.fireCooldown = player.fireCooldown - dt end
    if love.mouse.isDown(1) and player.fireCooldown <= 0 then
        fireWeapon()
    end
    if player.rapidfireTimer > 0 then player.rapidfireTimer = player.rapidfireTimer - dt end
    if player.magnetTimer > 0 then player.magnetTimer = player.magnetTimer - dt end

    -- combo decay
    if comboCount > 0 then
        comboTimer = comboTimer - dt
        if comboTimer <= 0 then
            comboCount = 0
            comboMultiplier = 1
        end
    end

    -- wave progression
    waveTimer = waveTimer + dt
    if waveTimer > WAVE_DURATION then
        waveTimer = 0
        wave = wave + 1
        local w = math.floor(wave)
        stats.wavesReached = math.max(stats.wavesReached, w)
        spawnInterval = math.max(0.35, spawnInterval*0.93)
        if player.tookDamageThisWave == false then
            stats.noHitWaveCleared = true
        end
        player.tookDamageThisWave = false
        notify("Wave "..w.." incoming!")
        if w % 10 == 0 then
            spawnBoss("core")
        elseif w % 5 == 0 then
            spawnBoss("overlord")
        end
        checkQuests()
        checkAchievements()
    end

    spawnTimer = spawnTimer + dt
    if spawnTimer > spawnInterval then
        spawnEnemy()
        spawnTimer = 0
    end

    -- BULLETS
    for i=#bullets,1,-1 do
        local b = bullets[i]
        if b.homing then
            local mx,my = love.mouse.getPosition()
            local tx,ty = mx-arena.x, my-arena.y
            local dx,dy = tx-b.x, ty-b.y
            local dist = math.sqrt(dx*dx+dy*dy)
            if dist>0 then
                b.dx = b.dx + dx/dist*90*dt
                b.dy = b.dy + dy/dist*90*dt
            end
        end
        b.x = b.x + b.dx*dt
        b.y = b.y + b.dy*dt
        if b.x<-20 or b.x>arena.width+20 or b.y<-20 or b.y>arena.height+20 then
            table.remove(bullets,i)
        end
    end

    -- POWERUPS
    for i=#powerups,1,-1 do
        local p = powerups[i]
        p.timer = p.timer + dt
        if p.timer > 15 then
            table.remove(powerups,i)
        else
            if player.magnetTimer > 0 then
                local dx,dy = player.x-p.x, player.y-p.y
                local d = math.sqrt(dx*dx+dy*dy)
                if d>0 and d<260 then
                    p.x = p.x + dx/d*260*dt
                    p.y = p.y + dy/d*260*dt
                end
            end
            local d = math.sqrt((player.x-p.x)^2 + (player.y-p.y)^2)
            if d < player.radius+10 then
                stats.powerupsCollected = stats.powerupsCollected + 1
                if p.type=="score" then
                    score = score + 5
                    spawnFloatingText(p.x,p.y,"+5",{1,1,0})
                elseif p.type=="speed" then
                    player.baseSpeed = player.baseSpeed * 1.15
                    spawnFloatingText(p.x,p.y,"SPEED!",{0,0.6,1})
                elseif p.type=="health" then
                    player.hp = math.min(player.maxHp, player.hp+25)
                    spawnFloatingText(p.x,p.y,"+25 HP",{0,1,0.3})
                elseif p.type=="shield" then
                    player.shieldHP = math.min(player.shieldMax, player.shieldHP+30)
                    spawnFloatingText(p.x,p.y,"SHIELD!",{0,1,1})
                elseif p.type=="coin" then
                    addCoins(10)
                    spawnFloatingText(p.x,p.y,"+10 coins",{1,0.85,0})
                elseif p.type=="magnet" then
                    player.magnetTimer = 8
                    spawnFloatingText(p.x,p.y,"MAGNET!",{0.7,0.3,1})
                elseif p.type=="rapidfire" then
                    player.rapidfireTimer = 8
                    spawnFloatingText(p.x,p.y,"RAPID FIRE!",{1,0.4,0.8})
                end
                checkQuests()
                table.remove(powerups,i)
            end
        end
    end

    -- ENEMIES
    for i=#enemies,1,-1 do
        local e = enemies[i]
        updateEnemyBehavior(e, dt)

        e.x = math.max(e.radius, math.min(e.x, arena.width-e.radius))
        e.y = math.max(e.radius, math.min(e.y, arena.height-e.radius))

        local dx = player.x - e.x
        local dy = player.y - e.y
        local dist = math.sqrt(dx*dx+dy*dy)

        if dist < e.radius + player.radius and not player.isDashing then
            damagePlayer(25*dt)
        end

        local removeEnemy = false
        for j=#bullets,1,-1 do
            local b = bullets[j]
            if b.owner=="player" then
                local canHit = true
                if b.pierce and b.hitSet[e] then canHit = false end
                if canHit then
                    local d = math.sqrt((e.x-b.x)^2 + (e.y-b.y)^2)
                    if d < e.radius then
                        local dmg = math.max(1, b.damage - e.armor)
                        e.hp = e.hp - dmg
                        spawnFloatingText(e.x, e.y-e.radius, tostring(math.floor(dmg)), {1,1,1})
                        if b.pierce then
                            b.hitSet[e] = true
                        else
                            table.remove(bullets,j)
                        end
                        if e.hp <= 0 then
                            removeEnemy = true
                        end
                    end
                end
            end
        end

        if removeEnemy then
            killEnemy(e, i)
        end
    end

    -- PARTICLES
    for i=#particles,1,-1 do
        local pt = particles[i]
        pt.life = pt.life - dt
        if pt.life <= 0 then
            table.remove(particles,i)
        else
            pt.x = pt.x + pt.dx*dt
            pt.y = pt.y + pt.dy*dt
            pt.dx = pt.dx * 0.92
            pt.dy = pt.dy * 0.92
        end
    end

    -- FLOATING TEXT
    for i=#floatingTexts,1,-1 do
        local ft = floatingTexts[i]
        ft.life = ft.life - dt
        ft.y = ft.y - 40*dt
        if ft.life <= 0 then table.remove(floatingTexts,i) end
    end

    if player.shakeTimer > 0 then player.shakeTimer = player.shakeTimer - dt end
end

function killEnemy(e, index)
    spawnParticles(e.x, e.y, e.color, e.isBoss and 30 or 12)

    comboCount = comboCount + 1
    comboTimer = comboWindow
    comboMultiplier = 1 + math.floor(comboCount/5)*0.5
    stats.maxCombo = math.max(stats.maxCombo, comboCount)

    local gained = math.floor(e.scoreValue * comboMultiplier)
    score = score + gained
    spawnFloatingText(e.x, e.y, "+"..gained, {0,1,0.7})

    addCoins(e.coinValue)
    stats.totalKills = stats.totalKills + 1
    if e.isBoss then stats.bossesKilled = stats.bossesKilled + 1 end

    if math.random() < 0.2 then spawnPowerup(e.x, e.y) end

    if e.type=="splitter" and not e.alreadySplit then
        for k=1,2 do
            local mini = makeEnemy("minisplit", e.x+math.random(-15,15), e.y+math.random(-15,15))
            mini.alreadySplit = true
            table.insert(enemies, mini)
        end
    end

    table.remove(enemies, index)
    checkQuests()
    checkAchievements()
end

function updateEnemyBehavior(e, dt)
    local dx = player.x - e.x
    local dy = player.y - e.y
    local dist = math.sqrt(dx*dx+dy*dy)
    if dist == 0 then dist = 1 end
    local ndx, ndy = dx/dist, dy/dist

    if e.behavior == "zigzag" then
        e.x = e.x + math.sin(love.timer.getTime()*5)*30*dt + ndx*e.speed*dt
        e.y = e.y + ndy*e.speed*dt

    elseif e.behavior == "swarm" or e.behavior == "chase" then
        e.x = e.x + ndx*e.speed*dt
        e.y = e.y + ndy*e.speed*dt

    elseif e.behavior == "teleport" then
        e.teleportTimer = e.teleportTimer + dt
        if e.teleportTimer > 2 then
            e.x = math.random(50,arena.width-50)
            e.y = math.random(50,arena.height-50)
            e.teleportTimer = 0
            local tdx,tdy = player.x-e.x, player.y-e.y
            local tdist = math.sqrt(tdx*tdx+tdy*tdy)
            if tdist==0 then tdist=1 end
            table.insert(bullets, {x=e.x,y=e.y,dx=tdx/tdist*250,dy=tdy/tdist*250,owner="enemy",damage=12})
        end

    elseif e.behavior == "sniper" then
        -- keeps mid-range distance and fires aimed shots
        if dist < 220 then
            e.x = e.x - ndx*e.speed*dt
            e.y = e.y - ndy*e.speed*dt
        elseif dist > 320 then
            e.x = e.x + ndx*e.speed*dt
            e.y = e.y + ndy*e.speed*dt
        end
        e.shootTimer = e.shootTimer + dt
        if e.shootTimer > 1.6 then
            e.shootTimer = 0
            table.insert(bullets, {x=e.x,y=e.y,dx=ndx*340,dy=ndy*340,owner="enemy",damage=15})
        end

    elseif e.behavior == "splitter" then
        e.x = e.x + ndx*e.speed*dt
        e.y = e.y + ndy*e.speed*dt

    elseif e.behavior == "spiral" then
        e.x = e.x + ndx*e.speed*dt
        e.y = e.y + ndy*e.speed*dt
        e.shootTimer = e.shootTimer + dt
        if e.shootTimer > 1 then
            e.shootTimer = 0
            for angle=0,7 do
                local rad = angle*math.pi/4 + love.timer.getTime()
                table.insert(bullets, {x=e.x,y=e.y,dx=math.cos(rad)*230,dy=math.sin(rad)*230,owner="enemy",damage=10})
            end
        end

    elseif e.behavior == "core" then
        e.x = e.x + ndx*e.speed*dt
        e.y = e.y + ndy*e.speed*dt
        e.shootTimer = e.shootTimer + dt
        if e.shootTimer > 1.8 then
            e.shootTimer = 0
            for angle=0,11 do
                local rad = angle*math.pi/6
                table.insert(bullets, {x=e.x,y=e.y,dx=math.cos(rad)*200,dy=math.sin(rad)*200,owner="enemy",damage=14})
            end
            if #enemies < 40 then
                table.insert(enemies, makeEnemy("swarmer", e.x+math.random(-30,30), e.y+math.random(-30,30)))
            end
        end
    end

    -- enemy bullets can hit the player
    for j=#bullets,1,-1 do
        local b = bullets[j]
        if b.owner=="enemy" then
            local d = math.sqrt((player.x-b.x)^2 + (player.y-b.y)^2)
            if d < player.radius+5 and not player.isDashing then
                damagePlayer(b.damage)
                table.remove(bullets,j)
            end
        end
    end
end

--------------------------------------------------------------------
-- INPUT
--------------------------------------------------------------------

function love.mousepressed(x,y,button)
    if gameState~="playing" then return end
    if button==1 and player.fireCooldown<=0 then
        fireWeapon()
    end
end

function love.keypressed(key)
    if gameState=="start" then
        if key=="return" then gameState="guide"
        elseif key=="tab" then previousState="start"; gameState="quests" end

    elseif gameState=="guide" then
        if key=="return" then resetRun() end

    elseif gameState=="playing" then
        if key=="lshift" and player.dashCooldown>=player.dashCooldownMax then
            player.isDashing = true
            player.dashTimer = player.dashDuration
            player.dashCooldown = 0
            stats.dashCount = stats.dashCount + 1
            spawnParticles(player.x, player.y, {0,1,0.7}, 10)
            checkQuests()
        elseif key=="1" then player.weapon="default"
        elseif key=="2" and unlockedWeapons["spread"] then player.weapon="spread"
        elseif key=="3" and unlockedWeapons["laser"] then player.weapon="laser"
        elseif key=="4" and unlockedWeapons["homing"] then player.weapon="homing"
        elseif key=="p" then previousState="playing"; gameState="shop"
        elseif key=="tab" then previousState="playing"; gameState="quests"
        elseif key=="escape" then previousState="playing"; gameState="paused"
        end

    elseif gameState=="paused" then
        if key=="escape" or key=="p" then gameState="playing"
        elseif key=="r" then resetRun()
        elseif key=="q" then saveGame(); gameState="start"
        end

    elseif gameState=="shop" then
        if key=="escape" or key=="p" then gameState=previousState
        else
            local idx = tonumber(key)
            if idx and idx>=1 and idx<=#SHOP_UPGRADES then
                buyUpgrade(SHOP_UPGRADES[idx])
            elseif key=="q" and unlockedWeapons["spread"]==nil then
                buyWeapon(SHOP_WEAPONS[1])
            elseif key=="w" and unlockedWeapons["laser"]==nil then
                buyWeapon(SHOP_WEAPONS[2])
            elseif key=="e" and unlockedWeapons["homing"]==nil then
                buyWeapon(SHOP_WEAPONS[3])
            end
        end

    elseif gameState=="quests" then
        if key=="tab" or key=="escape" then gameState=previousState end

    elseif gameState=="dead" then
        if key=="return" then resetRun() end
    end
end

function buyUpgrade(item)
    local level = upgrades[item.key]
    if level >= item.maxLevel then return end
    local cost = math.floor(item.baseCost * item.costMult^level)
    if coins >= cost then
        coins = coins - cost
        upgrades[item.key] = level + 1
        applyUpgrades()
        saveGame()
        notify(item.name.." purchased!")
    end
end

function buyWeapon(item)
    if unlockedWeapons[item.id] then return end
    if coins >= item.cost then
        coins = coins - item.cost
        unlockedWeapons[item.id] = true
        saveGame()
        notify(item.name.." unlocked!")
    end
end

--------------------------------------------------------------------
-- DRAW
--------------------------------------------------------------------

function love.draw()
    love.graphics.clear(0.05,0.05,0.08)

    if gameState=="start" then drawStartScreen(); drawNotifications(); return end
    if gameState=="guide" then drawGuideScreen(); return end
    if gameState=="shop" then drawArenaBackdrop(); drawShopScreen(); drawNotifications(); return end
    if gameState=="quests" then drawArenaBackdrop(); drawQuestsScreen(); drawNotifications(); return end
    if gameState=="paused" then drawArenaBackdrop(); drawPausedScreen(); drawNotifications(); return end
    if gameState=="dead" then drawDeadScreen(); return end

    drawPlaying()
    drawNotifications()
end

function drawStartScreen()
    love.graphics.setFont(bigFont)
    love.graphics.setColor(0,1,0.7)
    love.graphics.printf("Techzaster Arena",0,180,1000,"center")
    love.graphics.setFont(font)
    love.graphics.setColor(1,1,1)
    love.graphics.printf("Press ENTER to view guide  |  Press TAB for Quests & Achievements",0,280,1000,"center")
    love.graphics.setColor(0.7,0.7,0.9)
    love.graphics.printf("Highscore: "..highscore.."   Coins: "..coins,0,320,1000,"center")
    love.graphics.setColor(0,1,0.7)
    local pulse = 1+startPulse
    love.graphics.draw(player.img,500,460,0,player.scale*pulse,player.scale*pulse,
        player.img:getWidth()/2, player.img:getHeight()/2)
end

function drawGuideScreen()
    love.graphics.setFont(bigFont)
    love.graphics.setColor(0,1,0.7)
    love.graphics.printf("Guide & Info",0,60,1000,"center")
    love.graphics.setFont(smallFont)
    love.graphics.setColor(1,1,1)
    love.graphics.printf(guideText,60,140,880,"left")
end

function drawArenaBackdrop()
    love.graphics.setColor(0.15,0.15,0.18)
    love.graphics.rectangle("fill", arena.x, arena.y, arena.width, arena.height)
    love.graphics.setColor(0,1,0.7)
    love.graphics.rectangle("line", arena.x, arena.y, arena.width, arena.height, 5)
end

function drawPausedScreen()
    love.graphics.setFont(bigFont)
    love.graphics.setColor(1,1,1)
    love.graphics.printf("PAUSED",0,220,1000,"center")
    love.graphics.setFont(font)
    love.graphics.printf("ESC / P: Resume     R: Restart Run     Q: Quit to Menu",0,320,1000,"center")
end

function drawDeadScreen()
    love.graphics.setFont(bigFont)
    love.graphics.setColor(1,0,0)
    love.graphics.printf("YOU DIED",0,220,1000,"center")
    love.graphics.setFont(font)
    love.graphics.setColor(1,1,1)
    love.graphics.printf(
        "Score: "..score.."\nHighscore: "..highscore.."\nWave reached: "..math.floor(wave).."\nCoins: "..coins..
        "\n\nPress ENTER to restart",
        0,320,1000,"center")
end

function drawShopScreen()
    love.graphics.setFont(bigFont)
    love.graphics.setColor(1,0.85,0)
    love.graphics.printf("Shop  -  Coins: "..coins,0,70,1000,"center")

    love.graphics.setFont(font)
    local y = 160
    for i,item in ipairs(SHOP_UPGRADES) do
        local level = upgrades[item.key]
        love.graphics.setColor(1,1,1)
        if level >= item.maxLevel then
            love.graphics.print(i..". "..item.name.." -- MAXED ("..level.."/"..item.maxLevel..")", 140, y)
        else
            local cost = math.floor(item.baseCost * item.costMult^level)
            love.graphics.print(i..". "..item.name.." ("..level.."/"..item.maxLevel..")  -  Cost: "..cost.." coins", 140, y)
        end
        y = y + 32
    end

    y = y + 20
    love.graphics.setColor(0,1,0.7)
    love.graphics.print("Weapons:", 140, y)
    y = y + 32
    local keys = {"Q","W","E"}
    for i,item in ipairs(SHOP_WEAPONS) do
        love.graphics.setColor(1,1,1)
        if unlockedWeapons[item.id] then
            love.graphics.print(keys[i]..". "..item.name.." -- OWNED", 140, y)
        else
            love.graphics.print(keys[i]..". "..item.name.."  -  Cost: "..item.cost.." coins", 140, y)
        end
        y = y + 32
    end

    love.graphics.setColor(0.8,0.8,0.8)
    love.graphics.printf("Press number keys to buy upgrades, Q/W/E for weapons. ESC or P to close.",0,630,1000,"center")
end

function drawQuestsScreen()
    love.graphics.setFont(bigFont)
    love.graphics.setColor(0,1,0.7)
    love.graphics.printf("Quests & Achievements",0,45,1000,"center")

    love.graphics.setFont(smallFont)
    love.graphics.setColor(1,1,1)
    love.graphics.print("QUESTS", 100, 110)
    local y = 135
    for _,q in ipairs(QUESTS) do
        local value = math.min(stats[q.statKey] or 0, q.target)
        local status = questsCompleted[q.id] and "DONE" or (value.."/"..q.target)
        love.graphics.setColor(questsCompleted[q.id] and {0,1,0.3} or {1,1,1})
        love.graphics.print(q.desc.."  ["..status.."]  reward: "..q.reward.." coins", 100, y)
        y = y + 22
    end

    love.graphics.setColor(1,1,1)
    love.graphics.print("ACHIEVEMENTS", 560, 110)
    y = 135
    for _,a in ipairs(ACHIEVEMENTS) do
        love.graphics.setColor(achievementsUnlocked[a.id] and {1,0.85,0} or {0.6,0.6,0.6})
        local status = achievementsUnlocked[a.id] and "UNLOCKED" or "LOCKED"
        love.graphics.print(a.desc.."  ["..status.."]", 560, y)
        y = y + 22
    end

    love.graphics.setColor(0.8,0.8,0.8)
    love.graphics.printf("Press TAB or ESC to close.",0,650,1000,"center")
end

function drawPlaying()
    local shakeX,shakeY = 0,0
    if player.shakeTimer > 0 then
        shakeX = math.random(-5,5)
        shakeY = math.random(-5,5)
    end

    drawArenaBackdrop()

    love.graphics.push()
    love.graphics.translate(arena.x+shakeX, arena.y+shakeY)

    -- particles (behind entities)
    for _,pt in ipairs(particles) do
        local a = math.max(0, pt.life/pt.maxLife)
        love.graphics.setColor(pt.color[1],pt.color[2],pt.color[3],a)
        love.graphics.circle("fill", pt.x, pt.y, pt.size)
    end

    -- player shadow
    love.graphics.setColor(0,0,0,0.3)
    love.graphics.ellipse("fill", player.x, player.y+player.radius+5, player.radius*1.2, player.radius*0.6)

    -- shield ring
    if player.shieldHP > 0 then
        love.graphics.setColor(0,1,1,0.5)
        love.graphics.circle("line", player.x, player.y, player.radius+8)
    end
    if player.isDashing then
        love.graphics.setColor(0,1,0.7,0.4)
        love.graphics.circle("line", player.x, player.y, player.radius+14)
    end

    -- player
    love.graphics.setColor(1,1,1)
    love.graphics.draw(player.img, player.x, player.y+player.idleOffset, 0, player.scale, player.scale,
        player.img:getWidth()/2, player.img:getHeight()/2)

    -- bullets
    for _,b in ipairs(bullets) do
        if b.owner=="player" then
            love.graphics.setColor(0,1,0.7)
        else
            love.graphics.setColor(1,0.3,0.3)
        end
        love.graphics.circle("fill", b.x, b.y, b.pierce and 6 or 5)
    end

    -- enemies
    for _,e in ipairs(enemies) do
        love.graphics.setColor(0,0,0,0.3)
        love.graphics.ellipse("fill", e.x, e.y+e.radius+5, e.radius*1.2, e.radius*0.6)
        love.graphics.setColor(e.color[1], e.color[2], e.color[3])
        love.graphics.circle("fill", e.x, e.y, e.radius)
        love.graphics.setColor(1,1,1,0.6)
        love.graphics.circle("line", e.x, e.y, e.radius)

        -- hp bar for tougher enemies
        if e.isBoss or e.maxHp > 30 then
            local barW = e.radius*2
            love.graphics.setColor(0,0,0,0.6)
            love.graphics.rectangle("fill", e.x-barW/2, e.y-e.radius-14, barW, 6)
            love.graphics.setColor(1,0.2,0.2)
            love.graphics.rectangle("fill", e.x-barW/2, e.y-e.radius-14, barW*math.max(0,e.hp/e.maxHp), 6)
        end
    end

    -- powerups
    for _,p in ipairs(powerups) do
        local colors = {
            score={1,1,0}, speed={0,0.6,1}, health={0,1,0.3},
            shield={0,1,1}, coin={1,0.85,0}, magnet={0.7,0.3,1}, rapidfire={1,0.4,0.8}
        }
        local c = colors[p.type] or {1,1,1}
        love.graphics.setColor(c[1],c[2],c[3])
        love.graphics.circle("fill", p.x, p.y, 8)
    end

    -- floating text
    for _,ft in ipairs(floatingTexts) do
        love.graphics.setColor(ft.color[1],ft.color[2],ft.color[3], math.max(0,ft.life/0.8))
        love.graphics.setFont(smallFont)
        love.graphics.printf(ft.text, ft.x-40, ft.y, 80, "center")
    end

    love.graphics.pop()

    -- crosshair
    love.graphics.setColor(1,1,1)
    local mx,my = love.mouse.getPosition()
    love.graphics.circle("line", mx, my, 10)
    love.graphics.line(mx-15,my,mx+15,my)
    love.graphics.line(mx,my-15,mx,my+15)

    drawHUD()
end

function drawHUD()
    love.graphics.setFont(font)
    love.graphics.setColor(0,1,0.7)
    love.graphics.print("HP: "..math.floor(player.hp).."/"..player.maxHp, 20, 20)
    if player.shieldHP > 0 then
        love.graphics.setColor(0,1,1)
        love.graphics.print("Shield: "..math.floor(player.shieldHP), 20, 45)
    end
    love.graphics.setColor(0,1,0.7)
    love.graphics.print("Score: "..score, 20, 70)
    love.graphics.print("Highscore: "..highscore, 20, 95)
    love.graphics.print("Coins: "..coins, 20, 120)
    love.graphics.print("Wave: "..math.floor(wave), 20, 145)
    love.graphics.print("Weapon: "..player.weapon, 20, 170)

    if comboCount > 1 then
        love.graphics.setColor(1,0.8,0)
        love.graphics.print("Combo x"..comboCount.." (x"..string.format("%.1f",comboMultiplier)..")", 20, 195)
    end

    -- dash cooldown bar
    love.graphics.setColor(1,1,1)
    love.graphics.print("Dash:", 780, 20)
    love.graphics.setColor(0.3,0.3,0.3)
    love.graphics.rectangle("fill", 830, 22, 100, 14)
    love.graphics.setColor(0,1,0.7)
    love.graphics.rectangle("fill", 830, 22, 100*(player.dashCooldown/player.dashCooldownMax), 14)

    -- wave progress bar
    love.graphics.setColor(1,1,1)
    love.graphics.print("Next Wave:", 780, 50)
    love.graphics.setColor(0.3,0.3,0.3)
    love.graphics.rectangle("fill", 780, 74, 150, 10)
    love.graphics.setColor(1,0.6,0)
    love.graphics.rectangle("fill", 780, 74, 150*(waveTimer/WAVE_DURATION), 10)

    love.graphics.setColor(0.8,0.8,0.8)
    love.graphics.print("P: Shop   TAB: Quests   ESC: Pause", 20, 660)
end

function drawNotifications()
    love.graphics.setFont(font)
    local y = 20
    for _,n in ipairs(notifications) do
        local a = math.min(1, n.timer)
        love.graphics.setColor(0,0,0,0.5*a)
        love.graphics.rectangle("fill", 300, y, 400, 30)
        love.graphics.setColor(1,1,0.6,a)
        love.graphics.printf(n.text, 300, y+6, 400, "center")
        y = y + 34
    end
end