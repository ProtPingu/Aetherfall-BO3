// ---------------------------------------------------------------
// Kill effects. The game calls on_zombie_death for every zombie.
// ---------------------------------------------------------------
hook_kills()
{
    if(is_on(level.zmenu_hooked))
        return;
    level.zmenu_hooked = true;
    zm_spawner::register_zombie_death_event_callback(&on_zombie_death);
}

on_zombie_death(attacker)
{
    if(isdefined(attacker) && isplayer(attacker))
        attacker thread zombie_killed(self.origin);
}

zombie_killed(position)
{
    self endon("disconnect");

    now = gettime();
    if(!isdefined(self.zm_kills))
        self.zm_kills = 0;
    if(!isdefined(self.zm_last_kill) || now - self.zm_last_kill > 4000)
        self.zm_combo = 0;
    self.zm_last_kill = now;
    self.zm_kills++;
    self.zm_combo++;

    if(is_on(self.zm_vampire) && isalive(self) && !self laststand::player_is_in_laststand())
        self.health = int(min(self.maxhealth, self.health + 25));
    if(is_on(self.zm_bonus))
        self do_points(self, 100);
    if(is_on(level.zmenu_lucky) && randomint(100) < 8)
        drop_powerup(random_powerup(), position);
    if(is_on(level.zmenu_chain))
    {
        wait 0.15;
        self blast(position, 130);
    }
}

random_powerup()
{
    kinds = array("nuke", "insta_kill", "full_ammo", "double_points", "carpenter", "fire_sale");
    for(i = 0; i < 20; i++)
    {
        kind = kinds[randomint(kinds.size)];
        if(isdefined(level.zombie_powerups[kind]))
            return kind;
    }
    return "full_ammo";
}

// ---------------------------------------------------------------
// Player extras
// ---------------------------------------------------------------
toggle_extra(target, kind)
{
    switch(kind)
    {
        case "vampire":
            target.zm_vampire = !is_on(target.zm_vampire);
            break;
        case "bonus":
            target.zm_bonus = !is_on(target.zm_bonus);
            break;
        case "income":
            target.zm_income = !is_on(target.zm_income);
            target thread income_loop();
            break;
        case "hidden":
            target.zm_hidden = !is_on(target.zm_hidden);
            if(target.zm_hidden)
                target hide();
            else
                target show();
            break;
        case "accurate":
            target.zm_accurate = !is_on(target.zm_accurate);
            if(target.zm_accurate)
                target setperk("specialty_bulletaccuracy");
            else
                target unsetperk("specialty_bulletaccuracy");
            break;
        case "roulette":
            target.zm_roulette = !is_on(target.zm_roulette);
            self thread roulette_loop(target);
            break;
        case "punch":
            target.zm_punch = !is_on(target.zm_punch);
            target thread punch_loop();
            break;
        case "slam":
            target.zm_slam = !is_on(target.zm_slam);
            target thread slam_loop();
            break;
        case "counters":
            target.zm_counters = !is_on(target.zm_counters);
            target thread counter_loop();
            break;
    }
}

income_loop()
{
    self notify("zmenu_income");
    self endon("zmenu_income");
    self endon("disconnect");

    while(is_on(self.zm_income))
    {
        self do_points(self, 100);
        wait 1;
    }
}

health_name(target)
{
    if(!isdefined(target.zm_health))
        return "Normal";
    if(target.zm_health == 1000)
        return "1,000";
    return "" + target.zm_health;
}

cycle_health(target, arg)
{
    if(!self can_use(target))
        return;
    if(!isdefined(target.zm_health))
        set_health(target, 300);
    else if(target.zm_health == 300)
        set_health(target, 500);
    else if(target.zm_health == 500)
        set_health(target, 1000);
    else
        set_health(target, undefined);
}

set_health(target, amount)
{
    target notify("zmenu_health");
    had = isdefined(target.zm_health);
    target.zm_health = amount;
    if(isdefined(amount))
        target thread health_loop();
    else if(had)
        target zm_perks::perk_set_max_health_if_jugg("health_reboot", 1, 1);
}

// Perks and revives reset the maximum, so keep putting it back.
health_loop()
{
    self endon("zmenu_health");
    self endon("disconnect");

    while(true)
    {
        if(self.maxhealth != self.zm_health && isalive(self) && !self laststand::player_is_in_laststand())
        {
            self.maxhealth = self.zm_health;
            self setmaxhealth(self.zm_health);
            self.health = self.zm_health;
        }
        wait 0.5;
    }
}

roulette_loop(target)
{
    target notify("zmenu_roulette");
    target endon("zmenu_roulette");
    target endon("disconnect");

    while(is_on(target.zm_roulette))
    {
        if(zm_utility::is_player_valid(target))
            self do_random_gun(target);
        wait 20;
    }
}

do_share_gun(target, arg)
{
    gun = self held_gun(self);
    if(!isdefined(gun))
        return;
    upgraded = zm_weapons::is_weapon_upgraded(gun);
    player_list = getplayers();
    for(i = 0; i < player_list.size; i++)
    {
        if(player_list[i] != self && zm_utility::is_player_valid(player_list[i]))
            player_list[i] thread zm_weapons::weapon_give(gun, upgraded, 0, 0, 1);
    }
}

// ---------------------------------------------------------------
// Moves
// ---------------------------------------------------------------
punch_loop()
{
    self notify("zmenu_punch");
    self endon("zmenu_punch");
    self endon("disconnect");

    while(is_on(self.zm_punch))
    {
        if(self ismeleeing())
        {
            forward = anglestoforward((0, self.angles[1], 0));
            self blast(self.origin + vectorscale(forward, 70), 130);
            while(self ismeleeing())
                wait 0.05;
        }
        wait 0.05;
    }
}

slam_loop()
{
    self notify("zmenu_slam");
    self endon("zmenu_slam");
    self endon("disconnect");

    while(is_on(self.zm_slam))
    {
        if(self stancebuttonpressed() && !self isonground() && !is_on(self.zm_noclip) && !self laststand::player_is_in_laststand())
            self do_slam();
        wait 0.05;
    }
}

do_slam()
{
    // No fall damage from your own slam.
    self enableinvulnerability();
    self setvelocity(vec(0, 0, -900));
    for(i = 0; i < 60; i++)
    {
        if(self isonground())
            break;
        wait 0.05;
    }
    self blast(self.origin, 260);
    wait 0.1;
    if(!is_on(self.zm_god))
        self disableinvulnerability();
    wait 0.4;
}

do_airstrike(target, arg)
{
    self endon("disconnect");
    centre = self crosshair_position();
    for(i = 0; i < 14; i++)
    {
        self blast(centre + (randomintrange(-300, 300), randomintrange(-300, 300), 0), 170);
        wait 0.2;
    }
}

do_black_hole(target, arg)
{
    if(is_on(self.zm_hole))
        return;
    self endon("disconnect");
    self.zm_hole = true;
    centre = self crosshair_position();

    for(t = 0; t < 40; t++)
    {
        zombies = zombie_utility::get_round_enemy_array();
        for(i = 0; i < zombies.size; i++)
        {
            zombie = zombies[i];
            if(!isdefined(zombie) || !isalive(zombie) || !is_normal_zombie(zombie))
                continue;
            away = distance(zombie.origin, centre);
            if(away > 40 && away < 800)
                zombie forceteleport(zombie.origin + vectorscale(vectornormalize(centre - zombie.origin), 30));
        }
        if(t % 10 == 0)
            earthquake(0.25, 1, centre, 800);
        wait 0.1;
    }
    self blast(centre, 300);
    self.zm_hole = false;
}

// A copy of you that takes out the nearest zombie.
do_guard(target, arg)
{
    self endon("disconnect");
    gun_up(self);
    guard = self cloneplayer(99999, self getcurrentweapon(), self);
    stop = gettime() + 30000;
    while(isdefined(guard) && gettime() < stop)
    {
        zombie = closest_zombie(guard.origin, 450);
        if(isdefined(zombie))
            self throw_zombie(zombie, guard.origin);
        wait 0.6;
    }
    if(isdefined(guard))
        guard delete();
}

closest_zombie(position, radius)
{
    best = radius * radius;
    found = undefined;
    zombies = zombie_utility::get_round_enemy_array();
    for(i = 0; i < zombies.size; i++)
    {
        zombie = zombies[i];
        if(!isdefined(zombie) || !isalive(zombie))
            continue;
        away = distancesquared(zombie.origin, position);
        if(away < best)
        {
            best = away;
            found = zombie;
        }
    }
    return found;
}

// ---------------------------------------------------------------
// Places to teleport to
// ---------------------------------------------------------------
add_places()
{
    if(isdefined(level.chests) && isdefined(level.chest_index) && isdefined(level.chests[level.chest_index]))
        self add_option("Mystery box", &do_to_place, level.chests[level.chest_index].origin);

    packs = getentarray("pack_a_punch", "script_noteworthy");
    for(i = 0; i < packs.size; i++)
        self add_option("Pack-a-Punch", &do_to_place, packs[i].origin);

    machines = getentarray("zombie_vending", "targetname");
    for(i = 0; i < machines.size; i++)
    {
        if(isdefined(machines[i].script_noteworthy))
            self add_option(perk_label(machines[i].script_noteworthy), &do_to_place, machines[i].origin);
    }

    if(self.zmenu.options.size == 0)
        self add_option("Nothing found on this map", &do_nothing);
}

do_to_place(target, position)
{
    spot = getclosestpointonnavmesh(position, 200, 20);
    if(!isdefined(spot))
    {
        self iprintln("Can't stand there yet");
        return;
    }
    target setorigin(spot);
}

// ---------------------------------------------------------------
// Map-wide extras
// ---------------------------------------------------------------
toggle_level_extra(target, kind)
{
    switch(kind)
    {
        case "chain":
            level.zmenu_chain = !is_on(level.zmenu_chain);
            break;
        case "lucky":
            level.zmenu_lucky = !is_on(level.zmenu_lucky);
            break;
        case "horde":
            level.zmenu_horde = !is_on(level.zmenu_horde);
            break;
        case "slow":
            level.zmenu_slow = !is_on(level.zmenu_slow);
            if(!level.zmenu_slow)
                normal_zombie_rate();
            break;
        case "shop":
            set_free_shop(!is_on(level.zmenu_shop));
            break;
    }
    level thread extras_upkeep();
}

extras_upkeep()
{
    level notify("zmenu_extras");
    level endon("zmenu_extras");
    level endon("end_game");

    while(is_on(level.zmenu_horde) || is_on(level.zmenu_slow))
    {
        // The round only ends once this reaches zero.
        if(is_on(level.zmenu_horde) && !is_on(level.zmenu_changing_round) && isdefined(level.zombie_total) && level.zombie_total < 30)
            level.zombie_total = 30;
        if(is_on(level.zmenu_slow))
            set_zombie_rate(0.45);
        wait 0.25;
    }
}

set_zombie_rate(rate)
{
    zombies = zombie_utility::get_round_enemy_array();
    for(i = 0; i < zombies.size; i++)
    {
        if(isdefined(zombies[i]) && isalive(zombies[i]) && is_normal_zombie(zombies[i]))
            zombies[i] asmsetanimationrate(rate);
    }
}

normal_zombie_rate()
{
    set_zombie_rate(1);
}

do_crawlers(target, arg)
{
    zombies = zombie_utility::get_round_enemy_array();
    for(i = 0; i < zombies.size; i++)
    {
        zombie = zombies[i];
        if(isdefined(zombie) && isalive(zombie) && is_normal_zombie(zombie) && !is_on(zombie.missinglegs))
            zombie zombie_utility::makezombiecrawler(1);
    }
}

// Wall guns, ammo, perks and Pack-a-Punch cost nothing.
set_free_shop(on)
{
    if(on == is_on(level.zmenu_shop))
        return;
    level.zmenu_shop = on;

    guns = getarraykeys(level.zombie_weapons);
    for(i = 0; i < guns.size; i++)
    {
        gun = level.zombie_weapons[guns[i]];
        if(on)
        {
            gun.zm_cost = gun.cost;
            gun.zm_ammo_cost = gun.ammo_cost;
            gun.cost = 0;
            gun.ammo_cost = 0;
        }
        else
        {
            gun.cost = gun.zm_cost;
            gun.ammo_cost = gun.zm_ammo_cost;
        }
    }
    free_machines(getentarray("zombie_vending", "targetname"), on);
    free_machines(getentarray("pack_a_punch", "script_noteworthy"), on);
}

free_machines(machines, on)
{
    for(i = 0; i < machines.size; i++)
    {
        machine = machines[i];
        if(on && isdefined(machine.cost))
        {
            machine.zm_cost = machine.cost;
            machine.cost = 0;
            if(isdefined(machine.aat_cost))
            {
                machine.zm_aat_cost = machine.aat_cost;
                machine.aat_cost = 0;
            }
        }
        else if(!on && isdefined(machine.zm_cost))
        {
            machine.cost = machine.zm_cost;
            if(isdefined(machine.zm_aat_cost))
                machine.aat_cost = machine.zm_aat_cost;
            machine.zm_cost = undefined;
        }
    }
}

do_restart(target, arg)
{
    self menu_close();
    reset_everything();
    wait 0.3;
    map_restart(1);
}

// ---------------------------------------------------------------
// Quick start: several options in one press
// ---------------------------------------------------------------
do_quick(target, kind)
{
    switch(kind)
    {
        case "easy":
            set_god(self, true);
            set_ammo(self, true);
            self do_points(self, 100000);
            self thread do_all_perks(self);
            self menu_protect(true);
            break;
        case "ready":
            self do_points(self, 50000);
            self thread do_all_perks(self);
            self thread do_pack(self);
            if(level.round_number < 20)
                self thread do_set_round(self, 20);
            break;
        case "chaos":
            level.zmenu_chain = true;
            level.zmenu_zombie_speed = 3;
            set_gravity(1);
            if(!is_on(self.zm_boom))
                self toggle_shot(self, "boom");
            if(!is_on(level.zmenu_rain))
                self toggle_rain(self);
            self thread world_upkeep();
            break;
        case "nightmare":
            level.zmenu_horde = true;
            level.zmenu_zombie_speed = 4;
            set_fast_spawns(true);
            self thread world_upkeep();
            level thread extras_upkeep();
            break;
    }
    self iprintln("^5Done. ^7Settings > Turn everything off puts it back");
}

// ---------------------------------------------------------------
// On-screen counters
// ---------------------------------------------------------------
counter_loop()
{
    self notify("zmenu_counters");
    self endon("zmenu_counters");
    self endon("disconnect");

    self counters_remove();
    // Hidden while the menu is open: the game can only draw so much at once.
    if(!is_on(self.zm_counters) || (isdefined(self.zmenu) && self.zmenu.open))
        return;

    names = array("ZOMBIES LEFT", "KILLS", "COMBO");
    list = empty_array();
    for(i = 0; i < 3; i++)
    {
        label = self hud::createfontstring("default", 1);
        label hud::setpoint("CENTER", "CENTER", -90 + (i * 90), -222);
        label.color = vec(0.7, 0.73, 0.8);
        label.hidewheninmenu = true;
        label.archived = true;
        label settext(names[i]);
        list[list.size] = label;

        number = self hud::createfontstring("default", 1.8);
        number hud::setpoint("CENTER", "CENTER", -90 + (i * 90), -205);
        number.hidewheninmenu = true;
        number.archived = true;
        number setvalue(0);
        list[list.size] = number;
    }
    self.zm_counter_hud = list;

    while(true)
    {
        kills = 0;
        combo = 0;
        if(isdefined(self.zm_kills))
            kills = self.zm_kills;
        if(isdefined(self.zm_last_kill) && gettime() - self.zm_last_kill < 4000)
            combo = self.zm_combo;

        list[1] setvalue(zombies_left());
        list[3] setvalue(kills);
        list[5] setvalue(combo);
        list[5].color = vec(1, 1, 1);
        if(combo >= 10)
            list[5].color = vec(1, 0.3, 0.1);
        else if(combo >= 5)
            list[5].color = vec(1, 0.8, 0.2);
        wait 0.2;
    }
}

counters_remove()
{
    if(!isdefined(self.zm_counter_hud))
        return;
    for(i = 0; i < self.zm_counter_hud.size; i++)
    {
        if(isdefined(self.zm_counter_hud[i]))
            self.zm_counter_hud[i] destroy();
    }
    self.zm_counter_hud = undefined;
}

// ---------------------------------------------------------------
// Called by reset_everything
// ---------------------------------------------------------------
reset_extras()
{
    level notify("zmenu_extras");
    if(is_on(level.zmenu_slow))
        normal_zombie_rate();
    level.zmenu_chain = false;
    level.zmenu_lucky = false;
    level.zmenu_horde = false;
    level.zmenu_slow = false;
    set_free_shop(false);
    reset_more();

    player_list = getplayers();
    for(i = 0; i < player_list.size; i++)
    {
        player = player_list[i];
        player notify("zmenu_income");
        player notify("zmenu_roulette");
        player notify("zmenu_punch");
        player notify("zmenu_slam");
        player notify("zmenu_counters");
        player counters_remove();
        set_health(player, undefined);
        if(is_on(player.zm_hidden))
            player show();
        if(is_on(player.zm_accurate))
            player unsetperk("specialty_bulletaccuracy");

        player.zm_vampire = false;
        player.zm_bonus = false;
        player.zm_income = false;
        player.zm_hidden = false;
        player.zm_accurate = false;
        player.zm_roulette = false;
        player.zm_punch = false;
        player.zm_slam = false;
        player.zm_counters = false;
    }
}
