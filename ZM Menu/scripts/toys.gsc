// ---------------------------------------------------------------
// Toys
// ---------------------------------------------------------------
toggle_shot(target, kind)
{
    switch(kind)
    {
        case "boom":
            self.zm_boom = !is_on(self.zm_boom);
            break;
        case "ray":
            if(!isdefined(level.zombie_weapons[getweapon("ray_gun")]))
            {
                self iprintln("This map has no Ray Gun");
                return;
            }
            self.zm_ray = !is_on(self.zm_ray);
            break;
        case "warp":
            self.zm_warp = !is_on(self.zm_warp);
            break;
    }
    self thread shot_loop();
}

shot_loop()
{
    self notify("zmenu_shots");
    self endon("zmenu_shots");
    self endon("disconnect");

    while(is_on(self.zm_boom) || is_on(self.zm_ray) || is_on(self.zm_warp))
    {
        self waittill("weapon_fired");
        position = self crosshair_position();

        if(is_on(self.zm_ray))
        {
            forward = anglestoforward(self getplayerangles());
            magicbullet(getweapon("ray_gun"), self geteye() + vectorscale(forward, 50), position, self);
        }
        if(is_on(self.zm_boom))
            self blast(position, 170);
        if(is_on(self.zm_warp))
            self setorigin(position);
        wait 0.05;
    }
}

// Clears zombies only, so it can't hurt players.
blast(position, radius)
{
    if(isdefined(level._effect["poltergeist"]))
        playfx(level._effect["poltergeist"], position);
    earthquake(0.3, 0.4, position, 500);
    self throw_zombies(position, radius);
}

throw_zombies(position, radius)
{
    zombies = zombie_utility::get_round_enemy_array();
    for(i = 0; i < zombies.size; i++)
    {
        zombie = zombies[i];
        if(isdefined(zombie) && isalive(zombie) && distancesquared(zombie.origin, position) < radius * radius)
            self throw_zombie(zombie, position);
    }
}

throw_zombie(zombie, position)
{
    zombie setentitypaused(0);
    zombie dodamage(zombie.health + 666, zombie.origin, self);
    if(!isdefined(zombie) || !isdefined(zombie.archetype) || zombie.archetype != "zombie" || zombie.health > 0)
        return;
    away = vectornormalize((zombie.origin - position) + vec(0, 0, 1));
    zombie startragdoll();
    zombie launchragdoll(vectorscale(away, 90) + vec(0, 0, 110));
}

toggle_field(target, arg)
{
    self.zm_field = !is_on(self.zm_field);
    if(self.zm_field)
        self thread field_loop();
    else
        self notify("zmenu_field");
}

field_loop()
{
    self notify("zmenu_field");
    self endon("zmenu_field");
    self endon("disconnect");

    while(true)
    {
        if(isalive(self))
            self throw_zombies(self.origin, 160);
        wait 0.1;
    }
}

toggle_aim(target, arg)
{
    self.zm_aim = !is_on(self.zm_aim);
    self.zm_aimbot = false;
    if(self.zm_aim)
        self thread aim_loop();
    else
        self notify("zmenu_aim");
}

aim_loop()
{
    self notify("zmenu_aim");
    self endon("zmenu_aim");
    self endon("disconnect");

    while(true)
    {
        wait 0.05;
        if(self.zmenu.open || !isalive(self) || !self adsbuttonpressed())
            continue;
        head = self best_head();
        if(isdefined(head))
            self setplayerangles(vectortoangles(head - self geteye()));
    }
}

// The visible head closest to the middle of the screen.
best_head()
{
    eye = self geteye();
    forward = anglestoforward(self getplayerangles());
    best = 0.8;
    found = undefined;
    zombies = zombie_utility::get_round_enemy_array();
    for(i = 0; i < zombies.size; i++)
    {
        zombie = zombies[i];
        if(!isdefined(zombie) || !isalive(zombie))
            continue;
        head = zombie gettagorigin("j_head");
        if(!isdefined(head))
            continue;
        match = vectordot(forward, vectornormalize(head - eye));
        if(match > best && bullettracepassed(eye, head, false, zombie))
        {
            best = match;
            found = head;
        }
    }
    return found;
}

do_clone(target, arg)
{
    gun_up(self);
    copy = self cloneplayer(99999, self getcurrentweapon(), self);
    wait 30;
    if(isdefined(copy))
        copy delete();
}

do_earthquake(target, arg)
{
    earthquake(0.8, 2, self.origin, 2000);
}
