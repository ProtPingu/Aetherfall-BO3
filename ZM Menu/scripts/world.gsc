// ---------------------------------------------------------------
// One loop keeps every map-wide toggle applied to new zombies.
// ---------------------------------------------------------------
toggle_world(target, kind)
{
    switch(kind)
    {
        case "magnet":
            level.zmenu_magnet = !is_on(level.zmenu_magnet);
            break;
        case "onehit":
            level.zmenu_onehit = !is_on(level.zmenu_onehit);
            break;
        case "insta":
            level.zmenu_insta = !is_on(level.zmenu_insta);
            if(!level.zmenu_insta)
                level.zombie_vars[self.team]["zombie_insta_kill"] = 0;
            break;
        case "double":
            level.zmenu_double = !is_on(level.zmenu_double);
            if(!level.zmenu_double)
                level.zombie_vars[self.team]["zombie_point_scalar"] = 1;
            break;
    }
    self thread world_upkeep();
}

world_busy()
{
    return is_on(level.zmenu_magnet) || is_on(level.zmenu_onehit) || is_on(level.zmenu_insta) || is_on(level.zmenu_double) || is_on(level.zmenu_freeze) || is_on(level.zmenu_fast) || isdefined(level.zmenu_zombie_speed);
}

world_upkeep()
{
    level notify("zmenu_world");
    level endon("zmenu_world");
    level endon("end_game");
    self endon("disconnect");

    while(world_busy())
    {
        if(is_on(level.zmenu_insta))
            level.zombie_vars[self.team]["zombie_insta_kill"] = 1;
        if(is_on(level.zmenu_double))
            level.zombie_vars[self.team]["zombie_point_scalar"] = 2;
        if(is_on(level.zmenu_fast))
            level.zombie_vars["zombie_spawn_delay"] = 0.1;
        if(is_on(level.zmenu_magnet) && !self.zmenu.open)
            move_zombies(self crosshair_position());

        zombies = zombie_utility::get_round_enemy_array();
        for(i = 0; i < zombies.size; i++)
        {
            zombie = zombies[i];
            if(!isdefined(zombie) || !isalive(zombie))
                continue;
            if(is_on(level.zmenu_freeze) && !is_on(level.zmenu_changing_round))
                zombie setentitypaused(1);
            if(is_on(level.zmenu_onehit) && is_normal_zombie(zombie) && zombie.health > 1)
                zombie.health = 1;
            if(isdefined(level.zmenu_zombie_speed))
                set_zombie_speed(zombie);
        }
        wait 0.2;
    }
}

reset_world()
{
    level notify("zmenu_world");
    level notify("zmenu_rain");

    player_list = getplayers();
    if(player_list.size > 0)
    {
        team = player_list[0].team;
        if(is_on(level.zmenu_insta))
            level.zombie_vars[team]["zombie_insta_kill"] = 0;
        if(is_on(level.zmenu_double))
            level.zombie_vars[team]["zombie_point_scalar"] = 1;
    }
    if(is_on(level.zmenu_freeze))
        unfreeze_zombies();
    if(isdefined(level.zmenu_zombie_speed))
        restore_zombie_speed();
    if(is_on(level.zmenu_paused))
        level flag::set("spawn_zombies");

    level.zmenu_magnet = false;
    level.zmenu_onehit = false;
    level.zmenu_insta = false;
    level.zmenu_double = false;
    level.zmenu_freeze = false;
    level.zmenu_paused = false;
    level.zmenu_rain = false;
    level.zmenu_forever = false;

    set_fast_spawns(false);
    set_gun_limit(undefined);
    set_free_box(false);
    set_still_box(false);
    set_cheap_gum(false);
    set_gravity(0);
    set_time(0);
}

// ---------------------------------------------------------------
// Power-ups
// ---------------------------------------------------------------
do_powerup(target, powerup)
{
    forward = anglestoforward((0, self.angles[1], 0));
    drop_powerup(powerup, self.origin + vectorscale(forward, 100));
}

drop_powerup(powerup, position)
{
    stay = is_on(level.zmenu_forever);
    level thread zm_powerups::specific_powerup_drop(powerup, position, undefined, undefined, undefined, undefined, stay);
}

toggle_forever(target, arg)
{
    level.zmenu_forever = !is_on(level.zmenu_forever);
}

toggle_rain(target, arg)
{
    level.zmenu_rain = !is_on(level.zmenu_rain);
    if(level.zmenu_rain)
        self thread rain_loop();
    else
        level notify("zmenu_rain");
}

rain_loop()
{
    level notify("zmenu_rain");
    level endon("zmenu_rain");
    level endon("end_game");
    self endon("disconnect");

    kinds = array("nuke", "insta_kill", "full_ammo", "double_points", "carpenter", "fire_sale");
    while(true)
    {
        kind = kinds[randomint(kinds.size)];
        if(isalive(self) && isdefined(level.zombie_powerups[kind]))
        {
            direction = anglestoforward((0, randomint(360), 0));
            drop_powerup(kind, self.origin + vectorscale(direction, 120));
        }
        wait 4;
    }
}

// ---------------------------------------------------------------
// Map
// ---------------------------------------------------------------
do_power(target, arg)
{
    if(level flag::get("power_on"))
    {
        self iprintln("Power is already on");
        return;
    }
    level zm_power::turn_power_on_and_open_doors();
}

do_doors(target, arg)
{
    if(!self can_use(self))
        return;

    // With this set, the game's own door code skips the cost.
    setdvar("zombie_unlock_all", 1);
    types = array("zombie_door", "zombie_airlock_buy", "zombie_debris");
    for(t = 0; t < types.size; t++)
    {
        doors = getentarray(types[t], "targetname");
        for(i = 0; i < doors.size; i++)
        {
            if(isdefined(doors[i]) && !is_on(doors[i]._door_open))
                doors[i] notify("trigger", self, 1);
            wait 0.05;
        }
    }
    wait 1;
    setdvar("zombie_unlock_all", 0);
}

do_barriers(target, arg)
{
    zm_blockers::open_all_zbarriers();
}

toggle_free_box(target, arg)
{
    set_free_box(!is_on(level.zmenu_free_box));
}

set_free_box(on)
{
    if(on == is_on(level.zmenu_free_box) || !isdefined(level.chests))
        return;
    level.zmenu_free_box = on;
    for(i = 0; i < level.chests.size; i++)
    {
        chest = level.chests[i];
        if(on)
        {
            // The game puts old_cost back when a Fire Sale ends.
            chest.zm_old_cost = chest.old_cost;
            if(!isdefined(chest.zm_old_cost))
                chest.zm_old_cost = 950;
            chest.old_cost = 0;
            chest.zombie_cost = 0;
        }
        else if(isdefined(chest.zm_old_cost))
        {
            chest.old_cost = chest.zm_old_cost;
            chest.zombie_cost = chest.zm_old_cost;
        }
    }
}

toggle_still_box(target, arg)
{
    set_still_box(!is_on(level.zmenu_still_box));
}

set_still_box(on)
{
    if(on == is_on(level.zmenu_still_box))
        return;
    level.zmenu_still_box = on;
    if(on)
    {
        level.zmenu_old_usage = level.chest_min_move_usage;
        level.chest_min_move_usage = 99999;
    }
    else
        level.chest_min_move_usage = level.zmenu_old_usage;
}

toggle_cheap_gum(target, arg)
{
    if(!isdefined(level.bgb_machines))
        self iprintln("This map has no gum machines");
    set_cheap_gum(!is_on(level.zmenu_cheap_gum));
}

set_cheap_gum(on)
{
    if(on == is_on(level.zmenu_cheap_gum) || !isdefined(level.bgb_machines))
        return;
    level.zmenu_cheap_gum = on;
    for(i = 0; i < level.bgb_machines.size; i++)
    {
        machine = level.bgb_machines[i];
        if(on)
        {
            machine.zm_old_cost = machine.old_cost;
            if(!isdefined(machine.zm_old_cost))
                machine.zm_old_cost = 500;
            machine.old_cost = 10;
            machine.base_cost = 10;
        }
        else if(isdefined(machine.zm_old_cost))
        {
            machine.old_cost = machine.zm_old_cost;
            machine.base_cost = machine.zm_old_cost;
        }
    }
}

gravity_name()
{
    if(!isdefined(level.zmenu_gravity) || level.zmenu_gravity == 0)
        return "Normal";
    if(level.zmenu_gravity == 1)
        return "Low";
    return "Moon";
}

cycle_gravity(target, arg)
{
    index = 1;
    if(isdefined(level.zmenu_gravity))
        index = level.zmenu_gravity + 1;
    if(index > 2)
        index = 0;
    set_gravity(index);
}

set_gravity(index)
{
    if(!isdefined(level.zmenu_gravity))
    {
        if(index == 0)
            return;
        level.zmenu_old_gravity = getdvarint("bg_gravity");
    }
    level.zmenu_gravity = index;
    if(index == 0)
        setdvar("bg_gravity", level.zmenu_old_gravity);
    else if(index == 1)
        setdvar("bg_gravity", 400);
    else
        setdvar("bg_gravity", 150);
}

time_scale(index)
{
    switch(index)
    {
        case 1: return 0.5;
        case 2: return 0.25;
        case 3: return 1.5;
        case 4: return 2;
    }
    return 1;
}

time_name()
{
    if(!isdefined(level.zmenu_time))
        return "Normal";
    switch(level.zmenu_time)
    {
        case 1: return "Slow";
        case 2: return "Very slow";
        case 3: return "Fast";
        case 4: return "Very fast";
    }
    return "Normal";
}

cycle_time(target, arg)
{
    index = 1;
    if(isdefined(level.zmenu_time))
        index = level.zmenu_time + 1;
    if(index > 4)
        index = 0;
    set_time(index);
}

set_time(index)
{
    old = 0;
    if(isdefined(level.zmenu_time))
        old = level.zmenu_time;
    if(old == index)
        return;
    level.zmenu_time = index;
    setslowmotion(time_scale(old), time_scale(index), 0.1);
}

do_respawn(target, arg)
{
    player_list = getplayers();
    for(i = 0; i < player_list.size; i++)
    {
        if(player_list[i].sessionstate == "spectator")
            player_list[i] zm::spectator_respawn_player();
    }
}

do_end_game(target, arg)
{
    level notify("end_game");
}
