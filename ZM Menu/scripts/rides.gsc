// ---------------------------------------------------------------
// Crate park: rides built from Max Ammo crates, which every map has.
// One ride at a time, to keep well inside the game's object limit.
// ---------------------------------------------------------------
crate_model()
{
    if(isdefined(level.zombie_powerups["full_ammo"]) && isdefined(level.zombie_powerups["full_ammo"].model_name))
        return level.zombie_powerups["full_ammo"].model_name;
    return "p7_zm_power_up_max_ammo";
}

// A point relative to the ride: forward, right and up from "origin".
spot(origin, yaw, ahead, side, up)
{
    angles = (0, yaw, 0);
    return origin + vectorscale(anglestoforward(angles), ahead) + vectorscale(anglestoright(angles), side) + (0, 0, up);
}

add_part(ride, model, position, yaw, parent)
{
    part = spawn("script_model", position);
    part.angles = (0, yaw, 0);
    part setmodel(model);
    if(isdefined(parent))
        part linkto(parent);
    ride.parts[ride.parts.size] = part;
    return part;
}

add_crate(ride, position, yaw, parent)
{
    crate = add_part(ride, crate_model(), position, yaw, parent);
    crate setscale(2);
    return crate;
}

// An invisible seat with a crate under it.
add_seat(ride, position, yaw, parent)
{
    seat = add_part(ride, "tag_origin", position, yaw, parent);
    ride.seats[ride.seats.size] = seat;
    return seat;
}

room_to_build(count)
{
    things = getentarray();
    if(things.size + count < 900)
        return true;
    self iprintln("Too much on the map right now. Remove something first");
    return false;
}

do_ride(target, kind)
{
    if(!self can_use(self) || !self room_to_build(60))
        return;
    if(isdefined(self.zm_seat))
        leave_ride(self);
    remove_ride();

    angles = self getplayerangles();
    ride = spawnstruct();
    ride.parts = empty_array();
    ride.seats = empty_array();
    ride.kind = kind;
    ride.yaw = angles[1];
    ride.id = gettime();
    ride.owner = self;
    ride.turns_view = true;
    ride.reach = 280;
    if(kind == "coaster")
        ride.reach = 420;
    if(kind == "tower" || kind == "ufo")
        ride.reach = 130;
    ride.origin = spot(self.origin, ride.yaw, ride.reach + 60, 0, 0);
    level.zmenu_ride = ride;

    switch(kind)
    {
        case "swings":
            build_swings(ride);
            break;
        case "giant":
            build_giant(ride);
            break;
        case "merry":
            build_merry(ride);
            break;
        case "ferris":
            build_ferris(ride);
            break;
        case "tower":
            build_tower(ride);
            break;
        case "coaster":
            build_coaster(ride);
            break;
        case "ufo":
            build_ufo(ride);
            break;
    }
    level thread ride_riders(ride);
    self iprintln("Close the menu, then hold [{+activate}] to get on or off");
}

do_remove_ride(target, arg)
{
    remove_ride();
}

remove_ride()
{
    ride = level.zmenu_ride;
    if(!isdefined(ride))
        return;
    level.zmenu_ride = undefined;
    ride notify("ride_gone");
    for(i = 0; i < ride.seats.size; i++)
    {
        if(isdefined(ride.seats[i]) && isdefined(ride.seats[i].rider))
            leave_ride(ride.seats[i].rider);
    }
    for(i = 0; i < ride.parts.size; i++)
    {
        if(isdefined(ride.parts[i]))
            ride.parts[i] delete();
    }
}

// ---------------------------------------------------------------
// Getting on and off
// ---------------------------------------------------------------
do_board(target, arg)
{
    if(isdefined(self.zm_seat))
        leave_ride(self);
    else if(isdefined(level.zmenu_ride))
        board_ride(self, level.zmenu_ride);
    else
        self iprintln("Build a ride first");
}

board_ride(player, ride)
{
    if(!zm_utility::is_player_valid(player))
        return;
    if(is_on(player.zm_noclip))
    {
        player iprintln("Turn No clip off first");
        return;
    }
    for(i = 0; i < ride.seats.size; i++)
    {
        seat = ride.seats[i];
        if(isdefined(seat.rider))
            continue;
        seat.rider = player;
        player.zm_seat = seat;
        player.zm_ride_back = player.origin;
        hold_barrier(player);
        player setorigin(seat.origin);
        if(ride.turns_view)
            player playerlinktodelta(seat, "tag_origin", 1, 180, 180, 75, 75);
        else
            player playerlinkto(seat);
        return;
    }
    player iprintln("Every seat is taken");
}

leave_ride(player)
{
    seat = player.zm_seat;
    player.zm_seat = undefined;
    if(isdefined(seat))
        seat.rider = undefined;
    player unlink();
    player setvelocity(vec(0, 0, 0));
    if(isdefined(player.zm_ride_back))
        player setorigin(player.zm_ride_back);
    release_barrier(player);
}

ride_riders(ride)
{
    ride endon("ride_gone");
    while(true)
    {
        player_list = getplayers();
        for(i = 0; i < player_list.size; i++)
            ride_check_player(ride, player_list[i]);
        wait 0.1;
    }
}

ride_check_player(ride, player)
{
    if(isdefined(player.zm_seat))
    {
        hold_barrier(player);
        if(!zm_utility::is_player_valid(player))
        {
            leave_ride(player);
            return;
        }
    }
    else if(!zm_utility::is_player_valid(player) || distance2d(player.origin, ride.origin) > ride.reach + 120)
        return;
    else if(!isdefined(player.zm_ride_told) || player.zm_ride_told != ride.id)
    {
        player.zm_ride_told = ride.id;
        if(player != ride.owner)
            player iprintln("Hold [{+activate}] to get on or off the ride");
    }

    if(!player usebuttonpressed() || (isdefined(player.zmenu) && is_on(player.zmenu.open)))
    {
        player.zm_use_held = 0;
        return;
    }
    if(!isdefined(player.zm_use_held))
        player.zm_use_held = 0;
    player.zm_use_held++;
    // Only on the fifth check, so one long press counts once.
    if(player.zm_use_held != 5)
        return;
    if(isdefined(player.zm_seat))
        leave_ride(player);
    else
        board_ride(player, ride);
}

// ---------------------------------------------------------------
// The game kills players who leave the map. These pause that check
// while the menu is the one lifting them out, then hand it back.
// ---------------------------------------------------------------
hold_barrier(player)
{
    player.zm_barrier_held = true;
    player notify("stop_player_out_of_playable_area_monitor");
}

release_barrier(player)
{
    if(!is_on(player.zm_barrier_held) || is_on(player.zm_god) || is_on(player.zm_noclip) || is_on(player.zm_sky) || isdefined(player.zm_seat))
        return;
    player.zm_barrier_held = false;
    if(is_on(level.player_out_of_playable_area_monitor))
        player thread zm::player_out_of_playable_area_monitor();
}

// ---------------------------------------------------------------
// The rides
// ---------------------------------------------------------------
// Six swings on chains, flying round a tall pole.
build_swings(ride)
{
    top = 400;
    for(i = 0; i < 5; i++)
        add_crate(ride, spot(ride.origin, 0, 0, 0, 20 + (i * 90)), i * 30);
    hub = add_part(ride, "tag_origin", spot(ride.origin, 0, 0, 0, top), 0);
    for(i = 0; i < 6; i++)
    {
        yaw = i * 60;
        for(c = 1; c <= 3; c++)
            add_crate(ride, spot(ride.origin, yaw, c * 55, 0, top), yaw, hub);
        add_crate(ride, spot(ride.origin, yaw, 190, 0, top - 90), yaw, hub);
        add_crate(ride, spot(ride.origin, yaw, 220, 0, top - 180), yaw, hub);
        add_crate(ride, spot(ride.origin, yaw, 250, 0, top - 275), yaw, hub);
        add_seat(ride, spot(ride.origin, yaw, 250, 0, top - 245), yaw + 90, hub);
    }
    hub rotatevelocity(vec(0, 75, 0), 3600);
}

// One massive swing that goes back and forth.
build_giant(ride)
{
    top = 430;
    for(i = 0; i < 6; i++)
    {
        add_crate(ride, spot(ride.origin, ride.yaw, 0, 130, 20 + (i * 82)), ride.yaw);
        add_crate(ride, spot(ride.origin, ride.yaw, 0, -130, 20 + (i * 82)), ride.yaw);
    }
    for(i = 0; i < 4; i++)
        add_crate(ride, spot(ride.origin, ride.yaw, 0, -78 + (i * 52), top), ride.yaw);

    hub = add_part(ride, "tag_origin", spot(ride.origin, ride.yaw, 0, 0, top), ride.yaw);
    for(i = 1; i <= 4; i++)
    {
        add_crate(ride, spot(ride.origin, ride.yaw, 0, 60, top - (i * 75)), ride.yaw, hub);
        add_crate(ride, spot(ride.origin, ride.yaw, 0, -60, top - (i * 75)), ride.yaw, hub);
    }
    for(i = -1; i <= 1; i++)
    {
        add_crate(ride, spot(ride.origin, ride.yaw, 0, i * 40, top - 350), ride.yaw, hub);
        add_seat(ride, spot(ride.origin, ride.yaw, 0, i * 40, top - 318), ride.yaw, hub);
    }
    level thread giant_loop(ride, hub);
}

giant_loop(ride, hub)
{
    ride endon("ride_gone");
    reach = 20;
    side = 1;
    while(true)
    {
        // Each swing goes a little higher, like being pushed.
        hub rotateto((reach * side, ride.yaw, 0), 2, 1, 1);
        wait 2;
        side = 0 - side;
        reach = min(reach + 10, 75);
    }
}

build_merry(ride)
{
    for(i = 0; i < 3; i++)
        add_crate(ride, spot(ride.origin, 0, 0, 0, 20 + (i * 60)), i * 30);
    hub = add_part(ride, "tag_origin", ride.origin, 0);
    for(i = 0; i < 6; i++)
    {
        yaw = i * 60;
        add_crate(ride, spot(ride.origin, yaw, 70, 0, 20), yaw, hub);
        add_crate(ride, spot(ride.origin, yaw, 130, 0, 30), yaw, hub);
        add_crate(ride, spot(ride.origin, yaw, 80, 0, 160), yaw, hub);
        add_seat(ride, spot(ride.origin, yaw, 130, 0, 60), yaw + 90, hub);
    }
    hub rotatevelocity(vec(0, 45, 0), 3600);
}

build_ferris(ride)
{
    middle = spot(ride.origin, 0, 0, 0, 290);
    for(i = 0; i < 4; i++)
    {
        add_crate(ride, spot(ride.origin, ride.yaw, 0, 60, 20 + (i * 85)), ride.yaw);
        add_crate(ride, spot(ride.origin, ride.yaw, 0, -60, 20 + (i * 85)), ride.yaw);
    }
    hub = add_part(ride, "tag_origin", middle, ride.yaw);
    for(i = 0; i < 12; i++)
        add_crate(ride, ferris_spot(ride, middle, i * 30, 220), ride.yaw, hub);
    for(i = 0; i < 6; i++)
        add_crate(ride, ferris_spot(ride, middle, i * 60, 110), ride.yaw, hub);

    for(i = 0; i < 6; i++)
    {
        seat = add_seat(ride, ferris_spot(ride, middle, i * 60, 245), ride.yaw);
        add_crate(ride, seat.origin - vec(0, 0, 30), ride.yaw, seat);
    }
    ride.turns_view = false;
    hub rotatevelocity(vec(30, 0, 0), 3600);
    level thread ferris_loop(ride, middle);
}

ferris_spot(ride, middle, angle, radius)
{
    return spot(middle, ride.yaw, cos(angle) * radius, 0, sin(angle) * radius);
}

// The cabins stay level, so they are moved round instead of turned.
ferris_loop(ride, middle)
{
    ride endon("ride_gone");
    start = gettime();
    while(true)
    {
        turned = (gettime() + 100 - start) * 0.03;
        for(i = 0; i < ride.seats.size; i++)
            ride.seats[i] moveto(ferris_spot(ride, middle, (i * 60) - turned, 245), 0.1);
        wait 0.1;
    }
}

build_tower(ride)
{
    for(i = 0; i < 10; i++)
        add_crate(ride, spot(ride.origin, 0, 0, 0, 20 + (i * 75)), i * 20);
    hub = add_part(ride, "tag_origin", spot(ride.origin, 0, 0, 0, 30), 0);
    for(i = 0; i < 6; i++)
    {
        yaw = i * 60;
        add_crate(ride, spot(ride.origin, yaw, 65, 0, 15), yaw, hub);
        add_seat(ride, spot(ride.origin, yaw, 65, 0, 45), yaw, hub);
    }
    ride.turns_view = false;
    level thread tower_loop(ride, hub);
}

tower_loop(ride, hub)
{
    ride endon("ride_gone");
    low = hub.origin;
    high = low + vec(0, 0, 680);
    while(true)
    {
        wait 4;
        hub moveto(high, 6, 1, 1);
        wait 6 + randomfloat(2.5);
        hub moveto(low + vec(0, 0, 40), 0.9, 0.5, 0.2);
        wait 0.9;
        earthquake(0.5, 0.6, low, 600);
        hub moveto(low + vec(0, 0, 140), 0.6, 0.1, 0.4);
        wait 0.6;
        hub moveto(low, 1.2, 0.4, 0.6);
        wait 1.2;
    }
}

build_coaster(ride)
{
    points = empty_array();
    for(i = 0; i < 32; i++)
    {
        angle = i * 11.25;
        points[i] = spot(ride.origin, ride.yaw, cos(angle) * 400, sin(angle) * 400, 190 + (sin(angle * 3) * 110) + (cos(angle * 2) * 50));
    }
    for(i = 0; i < 32; i++)
        add_crate(ride, points[i] - vec(0, 0, 65), ride.yaw + (i * 11.25));
    for(i = 0; i < 4; i++)
    {
        seat = add_seat(ride, points[i], ride.yaw);
        add_crate(ride, points[i] - vec(0, 0, 30), ride.yaw, seat);
        level thread coaster_loop(ride, seat, points, i);
    }
}

coaster_loop(ride, seat, points, at)
{
    ride endon("ride_gone");
    while(true)
    {
        next = (at + 1) % points.size;
        seat moveto(points[next], 0.15);
        seat rotateto(vectortoangles(points[next] - points[at]), 0.15);
        at = next;
        wait 0.15;
    }
}

// The first seat flies it.
build_ufo(ride)
{
    centre = spot(ride.origin, 0, 0, 0, 90);
    hub = add_part(ride, "tag_origin", centre, 0);
    for(i = 0; i < 10; i++)
        add_crate(ride, spot(centre, i * 36, 95, 0, -35), i * 36, hub);
    for(i = 0; i < 5; i++)
        add_crate(ride, spot(centre, i * 72, 45, 0, -40), i * 72, hub);
    core = add_seat(ride, centre, ride.yaw);
    add_seat(ride, spot(centre, ride.yaw, -50, 0, 0), ride.yaw, core);
    add_seat(ride, spot(centre, ride.yaw, -30, 45, 0), ride.yaw, core);
    add_seat(ride, spot(centre, ride.yaw, -30, -45, 0), ride.yaw, core);
    ride.turns_view = false;
    hub rotatevelocity(vec(0, 200, 0), 3600);
    level thread ufo_loop(ride, hub, core);
}

ufo_loop(ride, hub, core)
{
    ride endon("ride_gone");
    place = core.origin;
    beam = 0;
    while(true)
    {
        pilot = core.rider;
        if(isdefined(pilot))
        {
            if(pilot sprintbuttonpressed())
            {
                place = place + vectorscale(anglestoforward(pilot getplayerangles()), 65);
                core moveto(place, 0.1);
                hub moveto(place, 0.1);
                ride.origin = place;
            }
            beam++;
            if(beam >= 5)
            {
                beam = 0;
                below = bullettrace(place - vec(0, 0, 60), place - vec(0, 0, 1500), false, pilot);
                pilot throw_zombies(below["position"], 140);
            }
        }
        wait 0.1;
    }
}

// ---------------------------------------------------------------
// Sky base: a floor of crates high above you, with the clip the
// game puts round its own machines to stand on.
// ---------------------------------------------------------------
toggle_sky(target, arg)
{
    if(isdefined(level.zmenu_sky))
    {
        remove_sky();
        return;
    }
    if(!self can_use(self) || !self room_to_build(40))
        return;
    if(isdefined(self.zm_seat) || is_on(self.zm_noclip))
    {
        self iprintln("Get off the ride and turn No clip off first");
        return;
    }

    above = bullettrace(self geteye(), self.origin + vec(0, 0, 1600), false, self);
    roof = above["position"];
    up = min(1200, roof[2] - self.origin[2] - 250);
    if(up < 350)
    {
        self iprintln("No room above you. Try it outdoors");
        return;
    }

    sky = spawnstruct();
    sky.parts = empty_array();
    sky.back = self.origin;
    sky.origin = self.origin + (0, 0, up);
    level.zmenu_sky = sky;
    sky_clip(sky, sky.origin);
    wait 0.1;
    if(!isdefined(level.zmenu_sky))
        return;
    floor = playerphysicstrace(sky.origin + vec(0, 0, 220), sky.origin - vec(0, 0, 40));
    sky.top = floor[2];
    if(sky.top < sky.origin[2] - 20 || sky.top > sky.origin[2] + 210)
    {
        self iprintln("Nothing solid to stand on here, so no sky base");
        remove_sky();
        return;
    }

    for(x = 0; x < 4; x++)
    {
        for(y = 0; y < 4; y++)
        {
            place = sky.origin + ((x - 1.5) * 40, (y - 1.5) * 40, 0);
            sky_clip(sky, place);
            add_crate(sky, (place[0], place[1], sky.top - 24), 0);
        }
    }
    wait 0.1;
    if(!isdefined(level.zmenu_sky))
        return;
    self.zm_sky = true;
    hold_barrier(self);
    self setorigin((sky.origin[0], sky.origin[1], sky.top + 4));
    level thread sky_loop(sky);
}

sky_clip(sky, position)
{
    clip = spawn("script_model", position, 1);
    clip setmodel("zm_collision_perks1");
    sky.parts[sky.parts.size] = clip;
}

sky_loop(sky)
{
    sky endon("sky_gone");
    while(true)
    {
        player_list = getplayers();
        for(i = 0; i < player_list.size; i++)
        {
            player = player_list[i];
            if(distance2d(player.origin, sky.origin) < 200 && player.origin[2] > sky.top - 60)
            {
                player.zm_sky = true;
                hold_barrier(player);
            }
            else if(is_on(player.zm_sky) && player isonground())
            {
                // Jumped off and landed.
                if(!player zm::in_enabled_playable_area() && !is_on(player.zm_god))
                    player setorigin(sky.back);
                player.zm_sky = false;
                release_barrier(player);
            }
        }
        wait 0.1;
    }
}

remove_sky()
{
    sky = level.zmenu_sky;
    if(!isdefined(sky))
        return;
    level.zmenu_sky = undefined;
    sky notify("sky_gone");
    player_list = getplayers();
    for(i = 0; i < player_list.size; i++)
    {
        player = player_list[i];
        if(!is_on(player.zm_sky))
            continue;
        player setvelocity(vec(0, 0, 0));
        player setorigin(sky.back);
        player.zm_sky = false;
        release_barrier(player);
    }
    for(i = 0; i < sky.parts.size; i++)
        sky.parts[i] delete();
}

// ---------------------------------------------------------------
// Trampoline, crates that circle you, and a fountain
// ---------------------------------------------------------------
toggle_trampoline(target, arg)
{
    if(isdefined(level.zmenu_tramp))
    {
        remove_trampoline();
        return;
    }
    if(!self can_use(self) || !self room_to_build(20))
        return;
    angles = self getplayerangles();
    tramp = spawnstruct();
    tramp.parts = empty_array();
    tramp.origin = spot(self.origin, angles[1], 160, 0, 0);
    for(x = 0; x < 4; x++)
    {
        for(y = 0; y < 4; y++)
            add_crate(tramp, spot(tramp.origin, angles[1], (x - 1.5) * 36, (y - 1.5) * 36, 4), angles[1]);
    }
    level.zmenu_tramp = tramp;
    hook_player_damage();
    level thread trampoline_loop(tramp);
}

trampoline_loop(tramp)
{
    tramp endon("tramp_gone");
    while(true)
    {
        player_list = getplayers();
        for(i = 0; i < player_list.size; i++)
        {
            player = player_list[i];
            if(!isalive(player) || isdefined(player.zm_seat) || is_on(player.zm_noclip) || distance2d(player.origin, tramp.origin) > 80)
                continue;
            height = player.origin[2] - tramp.origin[2];
            speed = player getvelocity();
            if(height < -20 || height > 40 || speed[2] > 50)
                continue;
            player.zm_bounce_until = gettime() + 8000;
            hold_barrier(player);
            player setorigin(player.origin + vec(0, 0, 2));
            player setvelocity((speed[0], speed[1], sqrt(700 * max(getdvarint("bg_gravity"), 50))));
            player thread land_then_release();
        }
        wait 0.05;
    }
}

// After a bounce or super jump: the game's map check comes back on landing.
land_then_release()
{
    self notify("zmenu_landing");
    self endon("zmenu_landing");
    self endon("disconnect");
    wait 0.3;
    while(!self isonground() && isalive(self))
    {
        self notify("stop_player_out_of_playable_area_monitor");
        wait 0.1;
    }
    release_barrier(self);
}

remove_trampoline()
{
    tramp = level.zmenu_tramp;
    if(!isdefined(tramp))
        return;
    level.zmenu_tramp = undefined;
    tramp notify("tramp_gone");
    for(i = 0; i < tramp.parts.size; i++)
        tramp.parts[i] delete();
}

toggle_orbit(target, arg)
{
    if(isdefined(self.zm_orbit))
    {
        remove_orbit(self);
        return;
    }
    if(!self room_to_build(12))
        return;
    orbit = spawnstruct();
    orbit.parts = empty_array();
    hub = add_part(orbit, "tag_origin", self.origin, 0);
    for(i = 0; i < 8; i++)
        add_crate(orbit, spot(self.origin, i * 45, 95, 0, 35), i * 45, hub);
    hub rotatevelocity(vec(0, 180, 0), 3600);
    self.zm_orbit = orbit;
    self thread orbit_loop(orbit, hub);
}

orbit_loop(orbit, hub)
{
    orbit endon("orbit_gone");
    while(isdefined(self))
    {
        hub moveto(self.origin, 0.1);
        if(isalive(self))
            self throw_zombies(self.origin, 115);
        wait 0.1;
    }
}

remove_orbit(player)
{
    orbit = player.zm_orbit;
    if(!isdefined(orbit))
        return;
    player.zm_orbit = undefined;
    orbit notify("orbit_gone");
    for(i = 0; i < orbit.parts.size; i++)
        orbit.parts[i] delete();
}

// Only for show: these can't be picked up.
do_fountain(target, arg)
{
    self endon("disconnect");
    if(!self room_to_build(30))
        return;
    angles = self getplayerangles();
    base = spot(self.origin, angles[1], 200, 0, 10);
    keys = getarraykeys(level.zombie_powerups);
    for(i = 0; i < 50; i++)
    {
        name = level.zombie_powerups[keys[randomint(keys.size)]].model_name;
        if(isdefined(name))
            level thread fountain_piece(base, name);
        wait 0.1;
    }
}

fountain_piece(base, name)
{
    piece = spawn("script_model", base);
    piece setmodel(name);
    piece movegravity((randomintrange(-140, 140), randomintrange(-140, 140), randomintrange(550, 800)), 2);
    wait 2;
    piece delete();
}

reset_rides()
{
    remove_ride();
    remove_sky();
    remove_trampoline();
    player_list = getplayers();
    for(i = 0; i < player_list.size; i++)
        remove_orbit(player_list[i]);
}
