// ---------------------------------------------------------------
// More toggles. Each one runs a loop that ends when it is turned off.
// ---------------------------------------------------------------
toggle_more(target, kind)
{
    switch(kind)
    {
        case "regen":
            target.zm_regen = !is_on(target.zm_regen);
            target thread regen_loop();
            break;
        case "airjump":
            target.zm_airjump = !is_on(target.zm_airjump);
            target thread airjump_loop();
            break;
        case "nohud":
            target.zm_nohud = !is_on(target.zm_nohud);
            target thread nohud_loop();
            break;
        case "disco":
            target.zm_disco = !is_on(target.zm_disco);
            target thread disco_loop();
            break;
        case "gums":
            target.zm_gums = !is_on(target.zm_gums);
            self thread gum_loop(target);
            break;
        case "grapple":
            target.zm_grapple = !is_on(target.zm_grapple);
            target thread grapple_loop();
            break;
        case "stare":
            target.zm_stare = !is_on(target.zm_stare);
            target thread stare_loop();
            break;
    }
}

regen_loop()
{
    self notify("zmenu_regen");
    self endon("zmenu_regen");
    self endon("disconnect");

    while(is_on(self.zm_regen))
    {
        if(isalive(self) && !self laststand::player_is_in_laststand() && self.health < self.maxhealth)
            self.health = int(min(self.maxhealth, self.health + 15));
        wait 0.1;
    }
}

// One extra jump before touching the ground again.
airjump_loop()
{
    self notify("zmenu_airjump");
    self endon("zmenu_airjump");
    self endon("disconnect");

    released = false;
    used = false;
    while(is_on(self.zm_airjump))
    {
        if(self isonground())
        {
            released = false;
            used = false;
        }
        else if(!self jumpbuttonpressed())
            released = true;
        else if(released && !used)
        {
            used = true;
            speed = self getvelocity();
            self setvelocity((speed[0], speed[1], 420));
        }
        wait 0.05;
    }
}

// Hides the game's own display, but brings it back with the menu.
nohud_loop()
{
    self notify("zmenu_nohud");
    self endon("zmenu_nohud");
    self endon("disconnect");

    while(is_on(self.zm_nohud))
    {
        if(isdefined(self.zmenu) && self.zmenu.open)
            self setclientuivisibilityflag("hud_visible", 1);
        else
            self setclientuivisibilityflag("hud_visible", 0);
        wait 0.2;
    }
    self setclientuivisibilityflag("hud_visible", 1);
}

disco_loop()
{
    self notify("zmenu_disco");
    self endon("zmenu_disco");
    self endon("disconnect");

    while(is_on(self.zm_disco))
    {
        gun = self getcurrentweapon();
        if(is_on(level.zmenu_camos_ready) && level.zmenu_camos.size > 0 && self has_primary(gun))
            self updateweaponoptions(gun, self calcweaponoptions(randomint(level.zmenu_camos.size) + 1, 0, 0));
        wait 0.6;
    }
}

has_primary(gun)
{
    guns = self getweaponslistprimaries();
    for(i = 0; i < guns.size; i++)
    {
        if(guns[i] == gun)
            return true;
    }
    return false;
}

gum_loop(target)
{
    target notify("zmenu_gums");
    target endon("zmenu_gums");
    target endon("disconnect");

    while(is_on(target.zm_gums))
    {
        if(zm_utility::is_player_valid(target))
            self do_random_gum(target);
        wait 60;
    }
}

grapple_loop()
{
    self notify("zmenu_grapple");
    self endon("zmenu_grapple");
    self endon("disconnect");

    while(is_on(self.zm_grapple))
    {
        self waittill("weapon_fired");
        direction = vectornormalize(self crosshair_position() - self geteye());
        self setvelocity(vectorscale(direction, 800) + vec(0, 0, 220));
        wait 0.05;
    }
}

stare_loop()
{
    self notify("zmenu_stare");
    self endon("zmenu_stare");
    self endon("disconnect");

    while(is_on(self.zm_stare))
    {
        if(isalive(self) && !self.zmenu.open)
        {
            zombie = self looked_at_zombie();
            if(isdefined(zombie))
                self throw_zombie(zombie, self.origin);
        }
        wait 0.15;
    }
}

looked_at_zombie()
{
    eye = self geteye();
    forward = anglestoforward(self getplayerangles());
    zombies = zombie_utility::get_round_enemy_array();
    for(i = 0; i < zombies.size; i++)
    {
        zombie = zombies[i];
        if(!isdefined(zombie) || !isalive(zombie))
            continue;
        head = zombie gettagorigin("j_head");
        if(isdefined(head) && vectordot(forward, vectornormalize(head - eye)) > 0.99 && bullettracepassed(eye, head, false, zombie))
            return zombie;
    }
    return undefined;
}

// ---------------------------------------------------------------
// Player actions
// ---------------------------------------------------------------
do_launch_player(target, arg)
{
    if(self can_use(target))
        target setvelocity(vec(0, 0, 950));
}

do_swap(target, arg)
{
    mine = self.origin;
    self setorigin(target.origin);
    target setorigin(mine);
}

do_random_perk(target, arg)
{
    if(!self can_use(target))
        return;
    perks = all_perks();
    missing = empty_array();
    for(i = 0; i < perks.size; i++)
    {
        if(!target hasperk(perks[i]))
            missing[missing.size] = perks[i];
    }
    if(missing.size == 0)
    {
        self iprintln(target.name + " has every perk");
        return;
    }
    perk = missing[randomint(missing.size)];
    give_any_perk(target, perk);
    self iprintln(target.name + " got ^5" + perk_label(perk));
}

do_random_ammo_type(target, arg)
{
    kinds = getarraykeys(level.aat);
    list = empty_array();
    for(i = 0; i < kinds.size; i++)
    {
        if(kinds[i] != "none")
            list[list.size] = kinds[i];
    }
    if(list.size > 0)
        self do_ammo_type(target, list[randomint(list.size)]);
}

do_everyone_more(target, kind)
{
    player_list = getplayers();
    for(i = 0; i < player_list.size; i++)
    {
        player = player_list[i];
        if(!zm_utility::is_player_valid(player))
            continue;
        switch(kind)
        {
            case "health":
                player.health = player.maxhealth;
                break;
            case "gun":
                self thread do_random_gun(player);
                break;
            case "launch":
                self do_launch_player(player);
                break;
        }
    }
}

// ---------------------------------------------------------------
// Zombies, rounds and power-ups
// ---------------------------------------------------------------
do_line_up(target, arg)
{
    forward = anglestoforward((0, self.angles[1], 0));
    zombies = zombie_utility::get_round_enemy_array();
    for(i = 0; i < zombies.size; i++)
        place_zombie(zombies[i], self.origin + vectorscale(forward, 150 + (i * 45)));
}

do_ring(target, arg)
{
    zombies = zombie_utility::get_round_enemy_array();
    for(i = 0; i < zombies.size; i++)
    {
        direction = anglestoforward((0, i * 360 / zombies.size, 0));
        place_zombie(zombies[i], self.origin + vectorscale(direction, 220));
    }
}

// Only moves a zombie to a spot it can walk on.
place_zombie(zombie, position)
{
    if(!isdefined(zombie) || !isalive(zombie))
        return;
    spot = getclosestpointonnavmesh(position, 100, 20);
    if(isdefined(spot))
        zombie forceteleport(spot);
}

// One after another, straight up.
do_popcorn(target, arg)
{
    self endon("disconnect");
    zombies = zombie_utility::get_round_enemy_array();
    for(i = 0; i < zombies.size; i++)
    {
        if(isdefined(zombies[i]) && isalive(zombies[i]))
            self throw_zombie(zombies[i], zombies[i].origin);
        wait 0.12;
    }
}

do_shockwave(target, arg)
{
    self endon("disconnect");
    centre = self.origin;
    for(radius = 150; radius <= 1200; radius += 150)
    {
        earthquake(0.35, 0.4, centre, 1500);
        self throw_zombies(centre, radius);
        wait 0.15;
    }
}

do_finish_round(target, arg)
{
    level.zombie_total = 0;
    self do_kill_zombies(target);
}

toggle_no_break(target, arg)
{
    set_no_break(!is_on(level.zmenu_no_break));
}

set_no_break(on)
{
    if(on == is_on(level.zmenu_no_break))
        return;
    level.zmenu_no_break = on;
    if(on)
    {
        level.zmenu_old_break = level.zombie_vars["zombie_between_round_time"];
        level.zombie_vars["zombie_between_round_time"] = 0.5;
    }
    else
        level.zombie_vars["zombie_between_round_time"] = level.zmenu_old_break;
}

do_every_powerup(target, arg)
{
    self endon("disconnect");
    keys = getarraykeys(level.zombie_powerups);
    centre = self.origin;
    for(i = 0; i < keys.size; i++)
    {
        direction = anglestoforward((0, i * 360 / keys.size, 0));
        drop_powerup(keys[i], centre + vectorscale(direction, 160));
        wait 0.1;
    }
}

// ---------------------------------------------------------------
// More quick starts
// ---------------------------------------------------------------
do_quick_more(target, kind)
{
    switch(kind)
    {
        case "hero":
            set_health(self, 1000);
            self.zm_speed = 2;
            self thread player_upkeep();
            if(!is_on(self.zm_punch))
                self toggle_extra(self, "punch");
            if(!is_on(self.zm_slam))
                self toggle_extra(self, "slam");
            if(!is_on(self.zm_airjump))
                self toggle_more(self, "airjump");
            break;
        case "photo":
            if(!is_on(self.zm_nohud))
                self toggle_more(self, "nohud");
            if(!is_on(self.zm_ignore))
                self toggle_ignore(self);
            if(!is_on(level.zmenu_freeze))
                self toggle_freeze(self);
            if(!is_on(self.zm_noclip))
                self toggle_noclip(self);
            break;
    }
    self iprintln("^5Done. ^7Settings > Turn everything off puts it back");
}

// ---------------------------------------------------------------
// Called by reset_extras
// ---------------------------------------------------------------
reset_more()
{
    set_no_break(false);
    reset_rides();
    reset_bonus();
    player_list = getplayers();
    for(i = 0; i < player_list.size; i++)
    {
        player = player_list[i];
        player notify("zmenu_regen");
        player notify("zmenu_airjump");
        player notify("zmenu_nohud");
        player notify("zmenu_disco");
        player notify("zmenu_gums");
        player notify("zmenu_grapple");
        player notify("zmenu_stare");
        if(is_on(player.zm_nohud))
            player setclientuivisibilityflag("hud_visible", 1);

        player.zm_regen = false;
        player.zm_airjump = false;
        player.zm_nohud = false;
        player.zm_disco = false;
        player.zm_gums = false;
        player.zm_grapple = false;
        player.zm_stare = false;
        reset_aim(player);
        reset_spend(player);
    }
}
