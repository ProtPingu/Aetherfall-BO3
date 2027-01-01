// ---------------------------------------------------------------
// Zombies and rounds
// ---------------------------------------------------------------
zombies_left()
{
    left = zombie_utility::get_round_enemy_array().size;
    if(isdefined(level.zombie_total))
        left += level.zombie_total;
    return left;
}

do_kill_zombies(target, arg)
{
    zombies = zombie_utility::get_round_enemy_array();
    for(i = 0; i < zombies.size; i++)
    {
        zombie = zombies[i];
        if(isdefined(zombie) && isalive(zombie))
        {
            zombie setentitypaused(0);
            zombie dodamage(zombie.health + 666, zombie.origin);
        }
    }
}

do_launch_zombies(target, arg)
{
    self throw_zombies(self.origin, 20000);
}

do_behead(target, arg)
{
    zombies = zombie_utility::get_round_enemy_array();
    for(i = 0; i < zombies.size; i++)
    {
        if(isdefined(zombies[i]) && isalive(zombies[i]) && is_normal_zombie(zombies[i]))
            zombies[i] zombie_utility::zombie_head_gib();
    }
}

do_zombies_to_crosshair(target, arg)
{
    move_zombies(self crosshair_position());
}

move_zombies(position)
{
    zombies = zombie_utility::get_round_enemy_array();
    for(i = 0; i < zombies.size; i++)
    {
        zombie = zombies[i];
        if(isdefined(zombie) && isalive(zombie))
            zombie forceteleport(position);
    }
}

is_normal_zombie(zombie)
{
    return isdefined(zombie.archetype) && zombie.archetype == "zombie";
}

toggle_freeze(target, arg)
{
    level.zmenu_freeze = !is_on(level.zmenu_freeze);
    if(!level.zmenu_freeze)
        unfreeze_zombies();
    self thread world_upkeep();
}

unfreeze_zombies()
{
    zombies = zombie_utility::get_round_enemy_array();
    for(i = 0; i < zombies.size; i++)
    {
        if(isdefined(zombies[i]))
            zombies[i] setentitypaused(0);
    }
}

zombie_speed(index)
{
    switch(index)
    {
        case 1: return "walk";
        case 2: return "run";
        case 3: return "sprint";
    }
    return "super_sprint";
}

zombie_speed_name()
{
    if(!isdefined(level.zmenu_zombie_speed))
        return "Normal";
    switch(level.zmenu_zombie_speed)
    {
        case 1: return "Walk";
        case 2: return "Run";
        case 3: return "Sprint";
    }
    return "Super sprint";
}

cycle_zombie_speed(target, arg)
{
    index = 1;
    if(isdefined(level.zmenu_zombie_speed))
        index = level.zmenu_zombie_speed + 1;
    if(index > 4)
        restore_zombie_speed();
    else
        level.zmenu_zombie_speed = index;
    self thread world_upkeep();
}

restore_zombie_speed()
{
    level.zmenu_zombie_speed = undefined;
    zombies = zombie_utility::get_round_enemy_array();
    for(i = 0; i < zombies.size; i++)
    {
        if(isdefined(zombies[i]) && isalive(zombies[i]) && isdefined(zombies[i].zm_speed_set))
        {
            zombies[i].zm_speed_set = undefined;
            zombies[i] zombie_utility::set_zombie_run_cycle_restore_from_override();
        }
    }
}

set_zombie_speed(zombie)
{
    if(!is_normal_zombie(zombie) || is_on(zombie.missinglegs) || !isdefined(zombie.zombie_move_speed))
        return;
    if(isdefined(zombie.zm_speed_set) && zombie.zm_speed_set == level.zmenu_zombie_speed)
        return;
    if(!isdefined(zombie.zm_speed_set))
        normal = zombie.zombie_move_speed;
    else
        normal = zombie.zombie_move_speed_restore;
    zombie.zm_speed_set = level.zmenu_zombie_speed;
    zombie.zombie_move_speed_override = undefined;
    zombie zombie_utility::set_zombie_run_cycle_override_value(zombie_speed(level.zmenu_zombie_speed));
    zombie.zombie_move_speed_restore = normal;
}

toggle_spawning(target, arg)
{
    if(level flag::get("spawn_zombies"))
    {
        level.zmenu_paused = true;
        level flag::clear("spawn_zombies");
    }
    else
    {
        level.zmenu_paused = false;
        level flag::set("spawn_zombies");
    }
}

toggle_fast_spawns(target, arg)
{
    set_fast_spawns(!is_on(level.zmenu_fast));
    self thread world_upkeep();
}

set_fast_spawns(on)
{
    if(on == is_on(level.zmenu_fast))
        return;
    level.zmenu_fast = on;
    if(on)
        level.zmenu_old_delay = level.zombie_vars["zombie_spawn_delay"];
    else
        level.zombie_vars["zombie_spawn_delay"] = level.zmenu_old_delay;
}

do_set_round(target, round)
{
    self do_round(target, round - level.round_number);
}

do_round(target, amount)
{
    if(is_on(level.zmenu_changing_round))
    {
        self iprintln("Round is already changing");
        return;
    }
    round = level.round_number + amount;
    if(round < 1)
        round = 1;
    if(round > 255)
        round = 255;

    // Zombies can't die while frozen, and the round needs them to.
    level.zmenu_changing_round = true;
    unfreeze_zombies();
    self iprintln("Going to round " + round);
    zm_utility::zombie_goto_round(round);
    level.zmenu_changing_round = false;
}
