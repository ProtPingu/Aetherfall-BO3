// ---------------------------------------------------------------
// Player toggles. player_upkeep re-applies them, because the game
// resets some of them on revive, respawn and weapon change.
// ---------------------------------------------------------------
player_upkeep()
{
    self notify("zmenu_upkeep");
    self endon("zmenu_upkeep");
    self endon("disconnect");

    while(is_on(self.zm_god) || is_on(self.zm_ammo) || is_on(self.zm_ignore) || is_on(self.zm_hero) || is_on(self.zm_revive) || isdefined(self.zm_speed))
    {
        if(is_on(self.zm_god))
            self enableinvulnerability();
        if(is_on(self.zm_ignore))
            self.ignoreme = true;
        if(isdefined(self.zm_speed))
            self setmovespeedscale(speed_scale(self.zm_speed));
        if(is_on(self.zm_ammo))
            self refill_ammo();
        if(is_on(self.zm_hero))
            self refill_hero();
        if(is_on(self.zm_revive) && self laststand::player_is_in_laststand())
        {
            self zm_laststand::auto_revive(self, 0);
            wait 1;
        }
        wait 0.1;
    }
}

refill_ammo()
{
    weapon = self getcurrentweapon();
    if(!isdefined(weapon) || weapon == level.weaponnone || !isdefined(weapon.clipsize) || weapon.clipsize < 1)
        return;
    self setweaponammoclip(weapon, weapon.clipsize);
    self givemaxammo(weapon);
}

refill_hero()
{
    weapon = self zm_utility::get_player_hero_weapon();
    if(isdefined(weapon) && weapon != level.weaponnone)
        self gadgetpowerset(0, 100);
}

set_god(target, on)
{
    target.zm_god = on;
    if(on)
    {
        hook_player_damage();
        target thread god_rescue_loop();
    }
    else
        god_ended(target);
    target thread player_upkeep();
}

set_ammo(target, on)
{
    target.zm_ammo = on;
    target thread player_upkeep();
}

toggle_god(target, arg)
{
    set_god(target, !is_on(target.zm_god));
    if(target == self)
        self menu_protect(true);
}

toggle_ammo(target, arg)
{
    set_ammo(target, !is_on(target.zm_ammo));
}

toggle_hero(target, arg)
{
    target.zm_hero = !is_on(target.zm_hero);
    target thread player_upkeep();
}

toggle_revive(target, arg)
{
    target.zm_revive = !is_on(target.zm_revive);
    target thread player_upkeep();
}

toggle_ignore(target, arg)
{
    target.zm_ignore = !is_on(target.zm_ignore);
    if(!target.zm_ignore)
        target.ignoreme = false;
    target thread player_upkeep();
}

// ---------------------------------------------------------------
// Movement
// ---------------------------------------------------------------
speed_scale(index)
{
    switch(index)
    {
        case 1: return 1.25;
        case 2: return 1.6;
        case 3: return 2;
    }
    return 1;
}

speed_name(index)
{
    if(!isdefined(index))
        return "Normal";
    switch(index)
    {
        case 1: return "Fast";
        case 2: return "Faster";
    }
    return "Crazy";
}

cycle_speed(target, arg)
{
    index = 1;
    if(isdefined(target.zm_speed))
        index = target.zm_speed + 1;
    if(index > 3)
    {
        target.zm_speed = undefined;
        target setmovespeedscale(1);
    }
    else
        target.zm_speed = index;
    target thread player_upkeep();
}

toggle_sprint(target, arg)
{
    target.zm_sprint = !is_on(target.zm_sprint);
    if(target.zm_sprint)
        target setperk("specialty_unlimitedsprint");
    else
        target unsetperk("specialty_unlimitedsprint");
}

toggle_jump(target, arg)
{
    target.zm_jump = !is_on(target.zm_jump);
    if(target.zm_jump)
        target thread jump_loop();
    else
        target notify("zmenu_jump");
}

// By the time a script sees the jump button you have already left the ground,
// so this watches for the jump itself and boosts it.
jump_loop()
{
    self notify("zmenu_jump");
    self endon("zmenu_jump");
    self endon("disconnect");

    hook_player_damage();
    was_grounded = false;
    while(true)
    {
        grounded = self isonground();
        speed = self getvelocity();
        if(was_grounded && !grounded && speed[2] > 80 && !is_on(self.zm_noclip) && !self laststand::player_is_in_laststand())
        {
            // About eight times a normal jump, whatever the gravity is set to.
            boost = sqrt(600 * max(getdvarint("bg_gravity"), 50));
            if(speed[2] < boost)
            {
                hold_barrier(self);
                self setvelocity((speed[0], speed[1], boost));
                self thread land_then_release();
            }
        }
        was_grounded = grounded;
        wait 0.05;
    }
}

toggle_jet(target, arg)
{
    target.zm_jet = !is_on(target.zm_jet);
    if(target.zm_jet)
        target thread jet_loop();
    else
        target notify("zmenu_jet");
}

jet_loop()
{
    self notify("zmenu_jet");
    self endon("zmenu_jet");
    self endon("disconnect");

    while(true)
    {
        if(self jumpbuttonpressed() && !self isonground() && !self laststand::player_is_in_laststand())
        {
            speed = self getvelocity();
            up = speed[2] + 90;
            if(up > 320)
                up = 320;
            self setvelocity((speed[0], speed[1], up));
        }
        wait 0.05;
    }
}

toggle_noclip(target, arg)
{
    if(is_on(target.zm_noclip))
    {
        target.zm_noclip = false;
        return;
    }
    target.zm_noclip = true;
    target thread noclip_loop();
}

noclip_loop()
{
    self endon("disconnect");

    // Stops the game killing the player for leaving the map.
    self notify("stop_player_out_of_playable_area_monitor");
    self iprintln("Hold [{+breath_sprint}] to fly where you look");

    mover = spawn("script_origin", self.origin);
    mover.angles = self.angles;
    self playerlinkto(mover);

    while(is_on(self.zm_noclip) && isalive(self) && !self laststand::player_is_in_laststand())
    {
        if(self sprintbuttonpressed())
            mover.origin = mover.origin + vectorscale(anglestoforward(self getplayerangles()), 40);
        wait 0.05;
    }

    self.zm_noclip = false;
    self unlink();
    mover delete();
}

toggle_third(target, arg)
{
    target.zm_third = !is_on(target.zm_third);
    target setclientthirdperson(target.zm_third);
}

toggle_frozen(target, arg)
{
    target.zm_frozen = !is_on(target.zm_frozen);
    target freezecontrols(target.zm_frozen);
}

// ---------------------------------------------------------------
// Player actions
// ---------------------------------------------------------------
can_use(target)
{
    if(zm_utility::is_player_valid(target))
        return true;
    self iprintln(target.name + " is down or dead");
    return false;
}

do_heal(target, arg)
{
    if(!self can_use(target))
        return;
    target.health = target.maxhealth;
}

do_revive(target, arg)
{
    if(target laststand::player_is_in_laststand())
        target zm_laststand::auto_revive(self, 0);
    else
        self iprintln(target.name + " is not down");
}

do_knock_down(target, arg)
{
    if(!self can_use(target))
        return;
    set_god(target, false);
    target.zm_revive = false;
    target dodamage(target.health + 666, target.origin);
}

do_points(target, amount)
{
    score = target.score + amount;
    if(score < 0)
        score = 0;
    if(score > 1000000)
        score = 1000000;
    target.score = score;
    target.pers["score"] = score;
}

toggle_perk(target, perk)
{
    if(!self can_use(target))
        return;
    if(target hasperk(perk))
        target notify(perk + "_stop");
    else
        give_any_perk(target, perk);
}

do_all_perks(target, arg)
{
    if(!self can_use(target))
        return;
    target endon("disconnect");
    perks = all_perks();
    for(i = 0; i < perks.size; i++)
    {
        if(!target hasperk(perks[i]))
            give_any_perk(target, perks[i]);
        wait 0.05;
    }
}

do_no_perks(target, arg)
{
    if(!self can_use(target))
        return;
    target endon("disconnect");
    perks = all_perks();
    for(i = 0; i < perks.size; i++)
    {
        if(target hasperk(perks[i]))
            target notify(perks[i] + "_stop");
        wait 0.05;
    }
}

toggle_perk_limit(target, arg)
{
    set_perk_limit(!is_on(level.zmenu_perk_limit));
}

set_perk_limit(off)
{
    if(off == is_on(level.zmenu_perk_limit))
        return;
    level.zmenu_perk_limit = off;
    if(off)
    {
        level.zmenu_old_perk_limit = level.perk_purchase_limit;
        level.perk_purchase_limit = 99;
    }
    else
        level.perk_purchase_limit = level.zmenu_old_perk_limit;
}

do_gum(target, gum)
{
    if(!self can_use(target) || !isdefined(target.bgb))
        return;
    target thread bgb::give(gum);
    if(gum != "none")
        self iprintln(target.name + " got ^5" + gum_label(gum));
}

do_random_gum(target, arg)
{
    gums = getarraykeys(level.bgb);
    self do_gum(target, gums[randomint(gums.size)]);
}

do_save_position(target, arg)
{
    target.zm_saved_origin = target.origin;
    target.zm_saved_angles = target getplayerangles();
    self iprintln("Position saved");
}

do_load_position(target, arg)
{
    if(!isdefined(target.zm_saved_origin))
    {
        self iprintln("No saved position");
        return;
    }
    target setorigin(target.zm_saved_origin);
    target setplayerangles(target.zm_saved_angles);
}

do_to_crosshair(target, arg)
{
    target setorigin(self crosshair_position());
}

do_bring(target, arg)
{
    target setorigin(self.origin + vectorscale(anglestoforward((0, self.angles[1], 0)), 50));
}

do_go_to(target, arg)
{
    self setorigin(target.origin + vectorscale(anglestoforward((0, target.angles[1], 0)), -50));
}

crosshair_position()
{
    eye = self geteye();
    end = eye + vectorscale(anglestoforward(self getplayerangles()), 10000);
    trace = bullettrace(eye, end, false, self);
    return trace["position"];
}

// ---------------------------------------------------------------
// The whole team at once
// ---------------------------------------------------------------
do_everyone(target, action)
{
    player_list = getplayers();
    for(i = 0; i < player_list.size; i++)
    {
        player = player_list[i];
        switch(action)
        {
            case "god_on":
                set_god(player, true);
                break;
            case "god_off":
                set_god(player, false);
                break;
            case "ammo_on":
                set_ammo(player, true);
                break;
            case "ammo_off":
                set_ammo(player, false);
                break;
            case "points":
                self do_points(player, 10000);
                break;
            case "perks":
                self thread do_all_perks(player);
                break;
            case "pack":
                self thread do_pack(player);
                break;
            case "fill":
                self do_fill_ammo(player);
                break;
            case "revive":
                if(player laststand::player_is_in_laststand())
                    self thread do_revive(player);
                break;
            case "bring":
                if(player != self)
                    self do_bring(player);
                break;
        }
    }
    self menu_protect(true);
}

// ---------------------------------------------------------------
// Used by "Turn everything off" and when the menu locks itself.
// ---------------------------------------------------------------
reset_everything()
{
    player_list = getplayers();
    for(i = 0; i < player_list.size; i++)
    {
        player = player_list[i];
        player notify("zmenu_upkeep");
        player notify("zmenu_jump");
        player notify("zmenu_jet");
        player notify("zmenu_shots");
        player notify("zmenu_field");
        player notify("zmenu_aim");

        if(is_on(player.zm_god))
            god_ended(player);
        if(is_on(player.zm_ignore))
            player.ignoreme = false;
        if(isdefined(player.zm_speed))
            player setmovespeedscale(1);
        if(is_on(player.zm_sprint))
            player unsetperk("specialty_unlimitedsprint");
        if(is_on(player.zm_third))
            player setclientthirdperson(false);
        if(is_on(player.zm_frozen))
            player freezecontrols(false);

        player.zm_god = false;
        player.zm_ammo = false;
        player.zm_hero = false;
        player.zm_ignore = false;
        player.zm_revive = false;
        player.zm_speed = undefined;
        player.zm_sprint = false;
        player.zm_jump = false;
        player.zm_jet = false;
        player.zm_noclip = false;
        player.zm_third = false;
        player.zm_frozen = false;
        player.zm_boom = false;
        player.zm_ray = false;
        player.zm_warp = false;
        player.zm_field = false;
        player.zm_aim = false;
        player.zm_divinium = false;
    }
    set_perk_limit(false);
    reset_world();
    reset_extras();
}

// Gives Liquid Divinium every second until turned off.
LiquidDivinium(target, arg)
{
    target endon("disconnect");
    target notify("zmenu_divinium");
    target endon("zmenu_divinium");

    target.zm_divinium = !is_on(target.zm_divinium);

    while(target.zm_divinium)
    {
        target ReportLootReward("3", 200);
        wait 1;
    }
}
