// ---------------------------------------------------------------
// Weapons
// ---------------------------------------------------------------
do_give_weapon(target, weapon)
{
    if(!self can_use(target))
        return;
    gun_up(target);
    target zm_weapons::weapon_give(weapon, 0, 0, 0, 1);
}

do_random_gun(target, arg)
{
    guns = getarraykeys(level.zombie_weapons);
    for(i = 0; i < 40; i++)
    {
        gun = guns[randomint(guns.size)];
        if(weapon_page(gun) != "weap_other")
        {
            self do_give_weapon(target, gun);
            return;
        }
    }
}

do_pack(target, arg)
{
    if(!self can_use(target))
        return;

    gun_up(target);
    weapon = target getcurrentweapon();
    known = isdefined(weapon) && isdefined(level.zombie_weapons[weapon.rootweapon]);
    if(!known || !isdefined(level.zombie_weapons[weapon.rootweapon].upgrade))
    {
        self iprintln("That weapon can't be upgraded");
        return;
    }
    upgraded = zm_weapons::get_upgrade_weapon(weapon, 0);
    target takeweapon(weapon);
    target zm_weapons::weapon_give(upgraded, 1, 0, 0, 1);
}

do_fill_ammo(target, arg)
{
    guns = target getweaponslist();
    for(i = 0; i < guns.size; i++)
    {
        if(isdefined(guns[i].clipsize) && guns[i].clipsize > 0)
            target setweaponammoclip(guns[i], guns[i].clipsize);
        target givemaxammo(guns[i]);
    }
}

// The held gun, or undefined (with a message) if it isn't a normal one.
held_gun(target)
{
    if(!self can_use(target))
        return undefined;
    gun_up(target);
    held = target getcurrentweapon();
    guns = target getweaponslistprimaries();
    for(i = 0; i < guns.size; i++)
    {
        if(guns[i] == held)
            return held;
    }
    self iprintln("Hold a normal gun first");
    return undefined;
}

do_ammo_type(target, kind)
{
    gun = self held_gun(target);
    if(!isdefined(gun))
        return;
    if(kind == "")
        target thread aat::remove(gun);
    else
        target thread aat::acquire(gun, kind);
}

do_camo(target, camo)
{
    gun = self held_gun(target);
    if(!isdefined(gun))
        return;
    target updateweaponoptions(gun, target calcweaponoptions(camo, 0, 0));
}

do_random_camo(target, arg)
{
    if(is_on(level.zmenu_camos_ready) && level.zmenu_camos.size > 0)
        self do_camo(target, randomint(level.zmenu_camos.size) + 1);
}

// Reads the camo names from the game's own table, a few rows at a time.
load_camos()
{
    if(isdefined(level.zmenu_camos))
        return;
    level.zmenu_camos = empty_array();
    for(i = 0; i < 290; i++)
    {
        row = tablelookuprow("gamedata/weapons/common/weaponoptions.csv", i);
        if(isdefined(row) && row.size > 2 && row[1] == "camo")
            level.zmenu_camos[level.zmenu_camos.size] = pretty(row[2]);
        if(i % 10 == 9)
            wait 0.05;
    }
    level.zmenu_camos_ready = true;
}

do_drop_gun(target, arg)
{
    gun = self held_gun(target);
    if(!isdefined(gun))
        return;
    if(target getweaponslistprimaries().size < 2)
    {
        self iprintln("Keep at least one weapon");
        return;
    }
    target dropitem(gun);
    target switch_to_other(gun);
}

do_take_weapon(target, arg)
{
    gun = self held_gun(target);
    if(!isdefined(gun))
        return;
    if(target getweaponslistprimaries().size < 2)
    {
        self iprintln("Keep at least one weapon");
        return;
    }
    target takeweapon(gun);
    target switch_to_other(gun);
}

switch_to_other(held)
{
    guns = self getweaponslistprimaries();
    for(i = 0; i < guns.size; i++)
    {
        if(guns[i] != held)
        {
            self switchtoweapon(guns[i]);
            return;
        }
    }
}

// ---------------------------------------------------------------
// How many guns everyone can carry
// ---------------------------------------------------------------
gun_limit(player)
{
    return level.zmenu_gun_limit;
}

gun_limit_name()
{
    if(!isdefined(level.zmenu_gun_limit))
        return "Normal";
    if(level.zmenu_gun_limit == 4)
        return "Four";
    return "Six";
}

cycle_gun_limit(target, arg)
{
    if(!isdefined(level.zmenu_gun_limit))
        set_gun_limit(4);
    else if(level.zmenu_gun_limit == 4)
        set_gun_limit(6);
    else
        set_gun_limit(undefined);
}

set_gun_limit(limit)
{
    if(!isdefined(level.zmenu_gun_limit) && isdefined(limit))
    {
        level.zmenu_old_limit_func = level.get_player_weapon_limit;
        level.get_player_weapon_limit = &gun_limit;
    }
    if(isdefined(level.zmenu_gun_limit) && !isdefined(limit))
        level.get_player_weapon_limit = level.zmenu_old_limit_func;
    level.zmenu_gun_limit = limit;
}
