// ---------------------------------------------------------------
// True god mode. The game's own out-of-bounds check switches god mode
// off and then kills you, so that check is stopped while god mode is on.
// ---------------------------------------------------------------
hook_player_damage()
{
    if(is_on(level.zmenu_damage_hooked))
        return;
    level.zmenu_damage_hooked = true;
    zm::register_player_damage_callback(&on_player_damage);
}

// 0 means no damage, -1 means leave it to the game.
on_player_damage(inflictor, attacker, damage, flags, means, weapon, point, direction, hit_place, offset_time)
{
    if(is_on(self.zm_god))
        return 0;
    if(isdefined(means) && means == "MOD_FALLING")
    {
        if(is_on(self.zm_jump) || is_on(self.zm_sky) || (isdefined(self.zm_bounce_until) && self.zm_bounce_until > gettime()))
            return 0;
    }
    if(is_on(self.zm_own_widow) && self hasperk("specialty_widowswine") && isdefined(attacker) && is_on(attacker.is_zombie))
        self thread own_widow_burst();
    return -1;
}

// Remembers the last good spot, and puts you back after a long fall out of the map.
god_rescue_loop()
{
    self notify("zmenu_rescue");
    self endon("zmenu_rescue");
    self endon("disconnect");

    falling = 0;
    while(is_on(self.zm_god))
    {
        self notify("stop_player_out_of_playable_area_monitor");
        if(self isonground() || is_on(self.zm_noclip) || isdefined(self.zm_seat) || !isalive(self))
        {
            falling = 0;
            if(isalive(self) && self isonground() && self zm::in_enabled_playable_area())
                self.zm_safe_spot = self.origin;
        }
        else
        {
            speed = self getvelocity();
            if(speed[2] < -400 && isdefined(self.zm_safe_spot) && self.origin[2] < self.zm_safe_spot[2] - 400)
                falling++;
            else
                falling = 0;
            if(falling >= 10)
            {
                falling = 0;
                self back_to_safe_spot();
                self iprintln("You fell out of the map, so you were put back");
            }
        }
        wait 0.2;
    }
}

back_to_safe_spot()
{
    if(!isdefined(self.zm_safe_spot))
        return;
    self setvelocity(vec(0, 0, 0));
    self setorigin(self.zm_safe_spot);
}

// Hands the out-of-bounds check back to the game, from somewhere it won't kill you.
god_ended(player)
{
    player notify("zmenu_rescue");
    player disableinvulnerability();
    // On a ride or the sky base, the check comes back when they get down.
    if(is_on(player.zm_noclip) || !isalive(player) || isdefined(player.zm_seat) || is_on(player.zm_sky))
    {
        player.zm_barrier_held = true;
        return;
    }
    player.zm_barrier_held = false;
    if(!player zm::in_enabled_playable_area())
        player back_to_safe_spot();
    if(is_on(level.player_out_of_playable_area_monitor))
        player thread zm::player_out_of_playable_area_monitor();
}

// ---------------------------------------------------------------
// Every perk on every map. Ones the map doesn't load have no icon,
// and the menu supplies what they do.
// ---------------------------------------------------------------
all_perks()
{
    perks = getarraykeys(level._custom_perks);
    every = array("specialty_armorvest", "specialty_quickrevive", "specialty_fastreload", "specialty_doubletap2", "specialty_staminup", "specialty_additionalprimaryweapon", "specialty_deadshot", "specialty_widowswine", "specialty_electriccherry");
    for(i = 0; i < every.size; i++)
    {
        if(!isdefined(level._custom_perks[every[i]]))
            perks[perks.size] = every[i];
    }
    return perks;
}

give_any_perk(target, perk)
{
    target zm_perks::give_perk(perk, 0);
    if(isdefined(level._custom_perks[perk]))
        return;
    if(perk == "specialty_electriccherry")
        target thread own_cherry_loop();
    if(perk == "specialty_widowswine")
    {
        hook_player_damage();
        target.zm_own_widow = true;
    }
}

// Electric Cherry: reloading shocks zombies around you, more so on an empty clip.
own_cherry_loop()
{
    self notify("zmenu_cherry");
    self endon("zmenu_cherry");
    self endon("disconnect");

    while(self hasperk("specialty_electriccherry"))
    {
        self waittill("reload_start");
        if(!self hasperk("specialty_electriccherry"))
            return;
        gun = self getcurrentweapon();
        empty = 1;
        if(isdefined(gun.clipsize) && gun.clipsize > 0)
            empty = 1 - (self getweaponammoclip(gun) / gun.clipsize);
        reach = 40 + (100 * empty);
        zombies = zombie_utility::get_round_enemy_array();
        for(i = 0; i < zombies.size; i++)
        {
            if(isdefined(zombies[i]) && isalive(zombies[i]) && distance(zombies[i].origin, self.origin) < reach)
                zombies[i] dodamage(int(1045 * empty) + 1, zombies[i].origin, self);
        }
        wait 1;
    }
}

// Widow's Wine: a zombie that hits you gets stuck, with any others close by.
own_widow_burst()
{
    if(isdefined(self.zm_widow_ready) && self.zm_widow_ready > gettime())
        return;
    self.zm_widow_ready = gettime() + 10000;
    zombies = zombie_utility::get_round_enemy_array();
    for(i = 0; i < zombies.size; i++)
    {
        if(isdefined(zombies[i]) && isalive(zombies[i]) && distance(zombies[i].origin, self.origin) < 200)
            zombies[i] thread own_widow_hold();
    }
}

own_widow_hold()
{
    self setentitypaused(1);
    wait 5;
    if(isdefined(self) && isalive(self) && !is_on(level.zmenu_freeze))
        self setentitypaused(0);
}
