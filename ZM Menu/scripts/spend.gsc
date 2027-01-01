// ---------------------------------------------------------------
// Auto spend: buys things for you as soon as you can afford them.
// Order: ammo, perks, Pack-a-Punch, doors. It saves up for the next
// thing in that order, and only ever takes points from this match.
// ---------------------------------------------------------------
toggle_spend(target, kind)
{
    switch(kind)
    {
        case "all":
            on = !spends_on_all(target);
            target.zm_spend_ammo = on;
            target.zm_spend_perks = on;
            target.zm_spend_pack = on;
            target.zm_spend_doors = on;
            break;
        case "ammo":
            target.zm_spend_ammo = !is_on(target.zm_spend_ammo);
            break;
        case "perks":
            target.zm_spend_perks = !is_on(target.zm_spend_perks);
            break;
        case "pack":
            target.zm_spend_pack = !is_on(target.zm_spend_pack);
            break;
        case "doors":
            target.zm_spend_doors = !is_on(target.zm_spend_doors);
            break;
    }
    target.zm_spend_skip = empty_array();
    target thread spend_loop();
}

spends_on_all(target)
{
    return is_on(target.zm_spend_ammo) && is_on(target.zm_spend_perks) && is_on(target.zm_spend_pack) && is_on(target.zm_spend_doors);
}

spends_on_any(target)
{
    return is_on(target.zm_spend_ammo) || is_on(target.zm_spend_perks) || is_on(target.zm_spend_pack) || is_on(target.zm_spend_doors);
}

spend_keep(target)
{
    if(!isdefined(target.zm_spend_keep))
        return 0;
    return target.zm_spend_keep;
}

cycle_spend_keep(target, arg)
{
    switch(spend_keep(target))
    {
        case 0:
            target.zm_spend_keep = 1000;
            break;
        case 1000:
            target.zm_spend_keep = 5000;
            break;
        case 5000:
            target.zm_spend_keep = 10000;
            break;
        default:
            target.zm_spend_keep = 0;
            break;
    }
}

spend_loop()
{
    self notify("zmenu_spend");
    self endon("zmenu_spend");
    self endon("disconnect");

    while(spends_on_any(self))
    {
        wait 1;
        if(!zm_utility::is_player_valid(self) || (isdefined(self.zmenu) && is_on(self.zmenu.open)))
            continue;
        if(isdefined(self.is_drinking) && self.is_drinking > 0)
            continue;
        self spend_once();
    }
}

// One purchase at a time. Each step returns true when it bought
// something or is saving up for it.
spend_once()
{
    if(is_on(self.zm_spend_ammo) && self spend_ammo())
        return;
    if(is_on(self.zm_spend_perks) && self spend_perk())
        return;
    if(is_on(self.zm_spend_pack) && self spend_pack())
        return;
    if(is_on(self.zm_spend_doors))
        self spend_door();
}

can_spend(cost)
{
    return self.score - spend_keep(self) >= cost;
}

spend_points(cost, label)
{
    self do_points(self, 0 - cost);
    self iprintln("Auto spend: ^5" + label + " ^3-" + cost);
}

// ---------------------------------------------------------------
// The things it buys
// ---------------------------------------------------------------
spend_ammo()
{
    gun = self getcurrentweapon();
    if(!self has_primary(gun) || !isdefined(gun.clipsize) || gun.clipsize <= 0)
        return false;
    before = self getweaponammostock(gun);
    if(before >= gun.clipsize || is_on(self.zm_spend_skip[gun.name]))
        return false;

    cost = 4500;
    if(!zm_weapons::is_weapon_upgraded(gun))
    {
        if(!isdefined(level.zombie_weapons[gun.rootweapon]) || !isdefined(level.zombie_weapons[gun.rootweapon].ammo_cost))
            return false;
        cost = level.zombie_weapons[gun.rootweapon].ammo_cost;
    }
    if(is_on(level.zmenu_shop))
        cost = 0;
    if(!self can_spend(cost))
        return true;

    self givemaxammo(gun);
    wait 0.05;
    if(self getweaponammostock(gun) > before)
        self spend_points(cost, "Ammo");
    else
        self.zm_spend_skip[gun.name] = true;
    return true;
}

spend_perk()
{
    if(isdefined(self.num_perks) && self.num_perks >= self zm_utility::get_player_perk_purchase_limit())
        return false;
    perk = self next_perk();
    if(!isdefined(perk))
        return false;

    cost = perk_price(perk);
    if(!self can_spend(cost))
        return true;

    self zm_perks::give_perk(perk, 0);
    wait 0.1;
    if(self hasperk(perk))
        self spend_points(cost, perk_label(perk));
    else
        self.zm_spend_skip[perk] = true;
    return true;
}

// The most useful ones first, then whatever else the map has.
next_perk()
{
    first = array("specialty_armorvest", "specialty_quickrevive", "specialty_doubletap2", "specialty_fastreload", "specialty_staminup");
    for(i = 0; i < first.size; i++)
    {
        if(isdefined(level._custom_perks[first[i]]) && self wants_perk(first[i]))
            return first[i];
    }
    keys = getarraykeys(level._custom_perks);
    for(i = 0; i < keys.size; i++)
    {
        if(self wants_perk(keys[i]))
            return keys[i];
    }
    return undefined;
}

wants_perk(perk)
{
    return !self hasperk(perk) && !self zm_perks::has_perk_paused(perk) && !is_on(self.zm_spend_skip[perk]);
}

perk_price(perk)
{
    if(is_on(level.zmenu_shop))
        return 0;
    price = level._custom_perks[perk].cost;
    if(!isdefined(price))
        return level.zombie_vars["zombie_perk_cost"];
    if(isint(price))
        return price;
    return [[ price ]]();
}

spend_pack()
{
    gun = self getcurrentweapon();
    if(!self has_primary(gun) || zm_weapons::is_weapon_upgraded(gun))
        return false;
    if(!isdefined(level.zombie_weapons[gun.rootweapon]) || !isdefined(level.zombie_weapons[gun.rootweapon].upgrade))
        return false;
    // Not worth 5,000 points on the pistol you start with.
    if(isdefined(level.start_weapon) && gun.rootweapon == level.start_weapon)
        return false;

    cost = 5000;
    if(is_on(level.zmenu_shop))
        cost = 0;
    if(!self can_spend(cost))
        return true;

    self spend_points(cost, "Pack-a-Punch");
    self do_pack(self);
    return true;
}

spend_door()
{
    door = cheapest_door();
    if(!isdefined(door) || !self can_spend(door.zombie_cost))
        return;
    // Its own thread, so turning Auto spend off can't stop it half way.
    self thread buy_door(door);
}

cheapest_door()
{
    best = undefined;
    types = array("zombie_door", "zombie_airlock_buy", "zombie_debris");
    for(t = 0; t < types.size; t++)
    {
        doors = getentarray(types[t], "targetname");
        for(i = 0; i < doors.size; i++)
        {
            door = doors[i];
            if(!isdefined(door) || !door_for_sale(door))
                continue;
            if(!isdefined(best) || door.zombie_cost < best.zombie_cost)
                best = door;
        }
    }
    return best;
}

door_for_sale(door)
{
    if(!isdefined(door.zombie_cost) || is_on(door._door_open) || is_on(door.has_been_opened) || is_on(door.door_is_moving))
        return false;
    if(isdefined(door.zm_spend_wait) && door.zm_spend_wait > gettime())
        return false;
    if(!isdefined(door.script_noteworthy))
        return true;
    switch(door.script_noteworthy)
    {
        // These open with the power, not with points.
        case "electric_door":
        case "local_electric_door":
            return false;
        case "electric_buyable_door":
            return is_on(door.power_on);
    }
    return true;
}

buy_door(door)
{
    cost = door.zombie_cost;
    debris = isdefined(door.targetname) && door.targetname == "zombie_debris";

    // Every trigger on the same door, so it is never paid for twice.
    door.zm_spend_wait = gettime() + 15000;
    if(isdefined(door.target))
    {
        same = getentarray(door.target, "target");
        for(i = 0; i < same.size; i++)
            same[i].zm_spend_wait = gettime() + 15000;
    }

    // With this set, the game's own door code skips the cost.
    setdvar("zombie_unlock_all", 1);
    door notify("trigger", self, 1);
    wait 0.1;
    setdvar("zombie_unlock_all", 0);

    opened = debris || !isdefined(door) || is_on(door._door_open) || is_on(door.has_been_opened);
    if(!opened || !isdefined(self))
        return;
    if(debris && isdefined(door))
        door.has_been_opened = true;
    if(debris)
        self spend_points(cost, "Cleared a path");
    else
        self spend_points(cost, "Door");
}

reset_spend(player)
{
    player notify("zmenu_spend");
    player.zm_spend_ammo = false;
    player.zm_spend_perks = false;
    player.zm_spend_pack = false;
    player.zm_spend_doors = false;
    player.zm_spend_keep = 0;
}
