// ---------------------------------------------------------------
// Bonus skills: quiet multiplayer perks the zombies maps never sell
// ---------------------------------------------------------------
skill_list()
{
    return array("fastads", "fastweaponswitch", "sprintfire", "sprintrecovery", "movefaster", "fastmantle", "fallheight", "flakjacket", "bulletflinch", "quieter");
}

skill_label(skill)
{
    switch(skill)
    {
        case "fastads": return "Aim faster";
        case "fastweaponswitch": return "Swap guns faster";
        case "sprintfire": return "Shoot while sprinting";
        case "sprintrecovery": return "Ready after sprinting";
        case "movefaster": return "Move faster";
        case "fastmantle": return "Climb over faster";
        case "fallheight": return "Safer falls";
        case "flakjacket": return "Blast protection";
        case "bulletflinch": return "Less flinching";
        case "quieter": return "Quiet footsteps";
    }
    return skill;
}

has_skill(target, skill)
{
    return isdefined(target.zm_skills) && is_on(target.zm_skills[skill]);
}

set_skill(target, skill, on)
{
    if(!isdefined(target.zm_skills))
        target.zm_skills = empty_array();
    if(is_on(target.zm_skills[skill]) == on)
        return;
    target.zm_skills[skill] = on;
    if(on)
        target setperk("specialty_" + skill);
    else
        target unsetperk("specialty_" + skill);
}

toggle_skill(target, skill)
{
    set_skill(target, skill, !has_skill(target, skill));
}

do_all_skills(target, on)
{
    skills = skill_list();
    for(i = 0; i < skills.size; i++)
        set_skill(target, skills[i], on);
}

// ---------------------------------------------------------------
// How zombies look
// ---------------------------------------------------------------
zombie_size_name()
{
    if(!isdefined(level.zmenu_size) || level.zmenu_size == 0)
        return "Normal";
    if(level.zmenu_size == 1)
        return "Tiny";
    return "Giant";
}

zombie_size()
{
    if(!isdefined(level.zmenu_size) || level.zmenu_size == 0)
        return 1;
    if(level.zmenu_size == 1)
        return 0.5;
    return 1.6;
}

cycle_zombie_size(target, arg)
{
    if(!isdefined(level.zmenu_size))
        level.zmenu_size = 0;
    level.zmenu_size = (level.zmenu_size + 1) % 3;
    level thread zombie_look_loop();
}

toggle_unseen(target, arg)
{
    level.zmenu_unseen = !is_on(level.zmenu_unseen);
    level thread zombie_look_loop();
}

// Runs once more after both are off, to put zombies back to normal.
zombie_look_loop()
{
    level notify("zmenu_looks");
    level endon("zmenu_looks");

    while(true)
    {
        size = zombie_size();
        unseen = is_on(level.zmenu_unseen);
        zombies = getaiteamarray(level.zombie_team);
        for(i = 0; i < zombies.size; i++)
        {
            zombie = zombies[i];
            if(!isdefined(zombie) || !isalive(zombie))
                continue;
            if(isdefined(zombie.zm_size) || size != 1)
            {
                if(!isdefined(zombie.zm_size) || zombie.zm_size != size)
                    zombie setscale(size);
                zombie.zm_size = size;
            }
            if(is_on(zombie.zm_unseen) != unseen)
            {
                zombie.zm_unseen = unseen;
                if(unseen)
                    zombie hide();
                else
                    zombie show();
            }
        }
        if(size == 1 && !unseen)
            return;
        wait 0.3;
    }
}

// ---------------------------------------------------------------
// Portals: a spinning crate marks each end. Walk under one to come
// out at the other.
// ---------------------------------------------------------------
do_portal(target, end)
{
    if(!self can_use(self) || !self room_to_build(4))
        return;
    if(!isdefined(level.zmenu_portals))
        level.zmenu_portals = empty_array();
    close_portal(end);

    gate = spawnstruct();
    gate.parts = empty_array();
    gate.origin = self.origin;
    crate = add_crate(gate, self.origin + vec(0, 0, 105), 0);
    crate notsolid();
    crate rotatevelocity(vec(0, 140, 0), 36000);
    level.zmenu_portals[end] = gate;

    // Don't send the player off the moment they place it.
    self.zm_portal_wait = gettime() + 2500;
    if(isdefined(level.zmenu_portals[0]) && isdefined(level.zmenu_portals[1]))
        self iprintln("Portals open. Walk under a crate");
    else
        self iprintln("Now place the other end");
    level thread portal_loop();
}

portal_loop()
{
    level notify("zmenu_portal_loop");
    level endon("zmenu_portal_loop");

    while(isdefined(level.zmenu_portals[0]) && isdefined(level.zmenu_portals[1]))
    {
        player_list = getplayers();
        for(i = 0; i < player_list.size; i++)
        {
            player = player_list[i];
            if(isdefined(player.zm_portal_wait) && gettime() < player.zm_portal_wait)
                continue;
            if(!zm_utility::is_player_valid(player) || isdefined(player.zm_seat))
                continue;
            for(end = 0; end < 2; end++)
            {
                if(distancesquared(player.origin, level.zmenu_portals[end].origin) > 2025)
                    continue;
                player.zm_portal_wait = gettime() + 2500;
                player setorigin(level.zmenu_portals[1 - end].origin);
                break;
            }
        }
        wait 0.05;
    }
}

close_portal(end)
{
    if(!isdefined(level.zmenu_portals) || !isdefined(level.zmenu_portals[end]))
        return;
    remove_parts(level.zmenu_portals[end]);
    level.zmenu_portals[end] = undefined;
}

remove_parts(thing)
{
    for(i = 0; i < thing.parts.size; i++)
    {
        if(isdefined(thing.parts[i]))
            thing.parts[i] delete();
    }
}

do_close_portals(target, arg)
{
    level notify("zmenu_portal_loop");
    close_portal(0);
    close_portal(1);
}

// ---------------------------------------------------------------
// Pet crate: floats beside the player and takes out zombies near it
// ---------------------------------------------------------------
toggle_pet(target, arg)
{
    if(isdefined(self.zm_pet))
    {
        remove_pet(self);
        return;
    }
    if(!self room_to_build(3))
        return;
    pet = spawnstruct();
    pet.parts = empty_array();
    crate = add_part(pet, crate_model(), self.origin + vec(0, 0, 80), 0);
    crate notsolid();
    self.zm_pet = pet;
    self thread pet_loop(pet, crate);
}

pet_loop(pet, crate)
{
    pet endon("pet_gone");
    ready = 0;
    while(isdefined(self) && isdefined(crate))
    {
        bob = sin(gettime() * 0.2) * 6;
        crate moveto(spot(self.origin, self.angles[1], -20, 42, 74 + bob), 0.15);
        if(gettime() > ready && isalive(self))
        {
            zombie = closest_zombie(crate.origin, 500);
            if(isdefined(zombie))
            {
                ready = gettime() + 700;
                crate rotateyaw(360, 0.4);
                self throw_zombie(zombie, crate.origin);
            }
        }
        wait 0.1;
    }
    remove_parts(pet);
}

remove_pet(player)
{
    if(!isdefined(player.zm_pet))
        return;
    pet = player.zm_pet;
    player.zm_pet = undefined;
    pet notify("pet_gone");
    remove_parts(pet);
}

// ---------------------------------------------------------------
// Challenges
// ---------------------------------------------------------------
toggle_challenge(target, kind)
{
    switch(kind)
    {
        case "gungame":
            self.zm_gungame = !is_on(self.zm_gungame);
            self thread gungame_loop();
            break;
        case "still":
            self.zm_still = !is_on(self.zm_still);
            self thread still_loop();
            break;
        case "surprise":
            self.zm_surprise = !is_on(self.zm_surprise);
            self thread surprise_loop();
            break;
        case "meteor":
            self.zm_meteor = !is_on(self.zm_meteor);
            self thread meteor_loop();
            break;
    }
}

// The held gun is swapped for a random one every five kills.
gungame_loop()
{
    self notify("zmenu_gungame");
    self endon("zmenu_gungame");
    self endon("disconnect");

    next = -1;
    while(is_on(self.zm_gungame))
    {
        kills = 0;
        if(isdefined(self.zm_kills))
            kills = self.zm_kills;
        if(next < 0)
            next = kills + 5;
        if(kills >= next && zm_utility::is_player_valid(self))
        {
            next = kills + 5;
            gun = self getcurrentweapon();
            if(self has_primary(gun))
                self takeweapon(gun);
            self do_random_gun(self);
        }
        wait 0.2;
    }
}

// Standing in one place for two seconds starts to hurt.
still_loop()
{
    self notify("zmenu_still_loop");
    self endon("zmenu_still_loop");
    self endon("disconnect");

    place = self.origin;
    since = gettime();
    while(is_on(self.zm_still))
    {
        busy = isdefined(self.zmenu) && self.zmenu.open;
        if(busy || !zm_utility::is_player_valid(self) || distancesquared(self.origin, place) > 1600)
        {
            place = self.origin;
            since = gettime();
        }
        else if(gettime() - since > 2000)
            self dodamage(20, self.origin);
        wait 0.4;
    }
}

surprise_loop()
{
    self notify("zmenu_surprise");
    self endon("zmenu_surprise");
    self endon("disconnect");

    while(is_on(self.zm_surprise))
    {
        wait 30;
        if(zm_utility::is_player_valid(self))
            self surprise(randomint(8));
    }
}

surprise(kind)
{
    switch(kind)
    {
        case 0:
            self iprintln("^5Surprise: ^7popcorn");
            self thread do_popcorn(self);
            break;
        case 1:
            self iprintln("^5Surprise: ^7they have you surrounded");
            self do_ring(self);
            break;
        case 2:
            self iprintln("^5Surprise: ^7a power-up");
            self do_powerup(self, random_powerup());
            break;
        case 3:
            self iprintln("^5Surprise: ^7a new gun");
            self thread do_random_gun(self);
            break;
        case 4:
            self iprintln("^5Surprise: ^7full ammo");
            self do_fill_ammo(self);
            break;
        case 5:
            self iprintln("^5Surprise: ^7shockwave");
            self thread do_shockwave(self);
            break;
        case 6:
            self iprintln("^5Surprise: ^72,500 points");
            self do_points(self, 2500);
            break;
        case 7:
            self iprintln("^5Surprise: ^7up you go");
            self do_launch_player(self);
            break;
    }
}

// Crates fall out of the sky near the player and explode.
meteor_loop()
{
    self notify("zmenu_meteor");
    self endon("zmenu_meteor");
    self endon("disconnect");

    while(is_on(self.zm_meteor))
    {
        place = getclosestpointonnavmesh(self.origin + (randomintrange(-700, 700), randomintrange(-700, 700), 0), 200, 20);
        if(isdefined(place) && distancesquared(place, self.origin) > 22500 && self room_to_build(2))
            self thread meteor(place, 190);
        wait 0.9;
    }
}

meteor(place, radius)
{
    self endon("disconnect");
    rock = spawnstruct();
    rock.parts = empty_array();
    crate = add_crate(rock, place + vec(0, 0, 1100), randomint(360));
    crate notsolid();
    // Tidies up by itself, even if the player leaves halfway.
    level thread meteor_end(rock);
    crate moveto(place, 0.8);
    wait 0.8;
    if(radius > 0)
        self blast(place, radius);
}

meteor_end(rock)
{
    wait 0.9;
    remove_parts(rock);
}

// ---------------------------------------------------------------
// Pranks for other players
// ---------------------------------------------------------------
do_slap(target, arg)
{
    if(!self can_use(target))
        return;
    side = anglestoright((0, target.angles[1], 0));
    target setvelocity(vectorscale(side, 380) + vec(0, 0, 260));
    target viewkick(60, target.origin);
    earthquake(0.5, 0.5, target.origin, 150);
}

do_spin(target, arg)
{
    if(!self can_use(target))
        return;
    target endon("disconnect");
    for(i = 0; i < 40; i++)
    {
        angles = target getplayerangles();
        target setplayerangles((angles[0], angles[1] + 27, 0));
        wait 0.05;
    }
}

// Looks deadly, does nothing but shake the screen.
do_drop_crate(target, arg)
{
    if(!self can_use(target) || !self room_to_build(2))
        return;
    self thread meteor(target.origin, 0);
    wait 0.8;
    if(isdefined(target))
        earthquake(0.9, 0.8, target.origin, 250);
}

// ---------------------------------------------------------------
// Called by reset_more
// ---------------------------------------------------------------
reset_bonus()
{
    do_close_portals(undefined, undefined);
    if(zombie_size() != 1 || is_on(level.zmenu_unseen))
    {
        level.zmenu_size = 0;
        level.zmenu_unseen = false;
        level thread zombie_look_loop();
    }

    player_list = getplayers();
    for(i = 0; i < player_list.size; i++)
    {
        player = player_list[i];
        player notify("zmenu_gungame");
        player notify("zmenu_still_loop");
        player notify("zmenu_surprise");
        player notify("zmenu_meteor");
        player.zm_gungame = false;
        player.zm_still = false;
        player.zm_surprise = false;
        player.zm_meteor = false;
        do_all_skills(player, false);
        remove_pet(player);
    }
}
