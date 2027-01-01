// ---------------------------------------------------------------
// Aimbot: hold aim or fire and it flicks to the nearest zombie, all the
// way round you. Ones you can hit come first, then any behind walls.
// ---------------------------------------------------------------
toggle_aimbot(target, arg)
{
    self.zm_aimbot = !is_on(self.zm_aimbot);
    if(is_on(self.zm_aimbot))
    {
        self.zm_aim = false;
        self notify("zmenu_aim");
    }
    self thread aimbot_loop();
}

aimbot_loop()
{
    self notify("zmenu_aimbot");
    self endon("zmenu_aimbot");
    self endon("disconnect");

    zombie = undefined;
    picked = 0;
    while(is_on(self.zm_aimbot))
    {
        wait 0.05;
        if(self.zmenu.open || !isalive(self) || self laststand::player_is_in_laststand() || !(self adsbuttonpressed() || self attackbuttonpressed()))
        {
            zombie = undefined;
            continue;
        }
        if(!isdefined(zombie) || !isalive(zombie) || gettime() - picked > 250)
        {
            zombie = self aimbot_target();
            picked = gettime();
        }
        if(isdefined(zombie))
            self setplayerangles(vectortoangles(aim_point(zombie) - self geteye()));
    }
}

aim_point(zombie)
{
    head = zombie gettagorigin("j_head");
    if(isdefined(head))
        return head;
    return zombie.origin + vec(0, 0, 35);
}

aimbot_target()
{
    eye = self geteye();
    found = undefined;
    best = 0;
    zombies = getaiteamarray(level.zombie_team);
    for(i = 0; i < zombies.size; i++)
    {
        zombie = zombies[i];
        if(!isdefined(zombie) || !isalive(zombie))
            continue;
        point = aim_point(zombie);
        away = distance(point, eye);
        if(!bullettracepassed(eye, point, false, zombie))
            away += 100000;
        if(!isdefined(found) || away < best)
        {
            found = zombie;
            best = away;
        }
    }
    return found;
}

// ---------------------------------------------------------------
// No recoil. The game has no switch for it, so there are two ways:
// 1 holds your aim while you shoot, 2 attaches you to an invisible
// mover while you shoot, which takes you out of the normal gun code.
// ---------------------------------------------------------------
recoil_name(target)
{
    if(!isdefined(target.zm_recoil) || target.zm_recoil == 0)
        return "OFF";
    if(target.zm_recoil == 1)
        return "Hold aim";
    return "Locked";
}

cycle_recoil(target, arg)
{
    if(!isdefined(target.zm_recoil))
        target.zm_recoil = 0;
    set_recoil(target, (target.zm_recoil + 1) % 3);
}

set_recoil(player, mode)
{
    player notify("zmenu_recoil");
    recoil_unlink(player);
    player.zm_recoil = mode;
    if(mode == 1)
        player thread recoil_hold_loop();
    if(mode == 2)
        player thread recoil_lock_loop();
}

can_steady(player)
{
    return isalive(player) && !(isdefined(player.zmenu) && is_on(player.zmenu.open)) && !is_on(player.zm_aim) && !is_on(player.zm_aimbot) && !player laststand::player_is_in_laststand();
}

recoil_hold_loop()
{
    self endon("zmenu_recoil");
    self endon("disconnect");

    aim = self getplayerangles();
    last_shot = 0;
    while(true)
    {
        angles = self getplayerangles();
        if(self isfiring())
            last_shot = gettime();
        stick = self getnormalizedcameramovement();
        moving = abs(stick[0]) > 0.05 || abs(stick[1]) > 0.05;
        if(!can_steady(self) || moving || gettime() - last_shot > 250)
            aim = angles;
        else
        {
            // Looking up is negative. Bigger moves than a kick count as you aiming.
            up = angleclamp180(angles[0] - aim[0]);
            side = angleclamp180(angles[1] - aim[1]);
            if(up < -10 || up > 2.5 || abs(side) > 1.5)
                aim = angles;
            else if(up != 0 || side != 0)
                self setplayerangles(aim);
        }
        wait 0.05;
    }
}

recoil_lock_loop()
{
    self endon("zmenu_recoil");
    self endon("disconnect");

    last_held = 0;
    while(true)
    {
        if(self attackbuttonpressed())
            last_held = gettime();
        shooting = can_steady(self) && gettime() - last_held < 150 && last_held > 0;
        if(!shooting || is_on(self.zm_noclip) || isdefined(self.zm_seat))
            recoil_unlink(self);
        else if(!isdefined(self.zm_recoil_mover))
        {
            if(self isonground())
            {
                self.zm_recoil_mover = spawn("script_origin", self.origin);
                self.zm_recoil_mover.angles = self.angles;
                self playerlinkto(self.zm_recoil_mover);
            }
        }
        else
            self recoil_walk(self.zm_recoil_mover);
        wait 0.05;
    }
}

// Keeps your movement keys working while you are attached.
recoil_walk(mover)
{
    keys = self getnormalizedmovement();
    if(abs(keys[0]) < 0.1 && abs(keys[1]) < 0.1)
        return;
    angles = self getplayerangles();
    flat = (0, angles[1], 0);
    step = vectorscale(anglestoforward(flat), keys[0] * 8) + vectorscale(anglestoright(flat), keys[1] * 8);
    lift = vec(0, 0, 18);
    ahead = playerphysicstrace(mover.origin + lift, mover.origin + step + lift);
    ground = playerphysicstrace(ahead, ahead - vec(0, 0, 40));
    mover moveto(ground, 0.05);
}

recoil_unlink(player)
{
    if(!isdefined(player.zm_recoil_mover))
        return;
    mover = player.zm_recoil_mover;
    player.zm_recoil_mover = undefined;
    if(!isdefined(player.zm_seat) && !is_on(player.zm_noclip))
        player unlink();
    mover delete();
}

reset_aim(player)
{
    set_recoil(player, 0);
    player notify("zmenu_aimbot");
    player.zm_aimbot = false;
}
