// Copied from the zombies menu, so the progress bar looks the same.

// acts cannot compile [] for Black Ops 3, so make a one-entry array and clear it.
empty_array()
{
    list = array(0);
    list[0] = undefined;
    return list;
}

// Positions and colours go through here: with plain numbers, acts would
// otherwise use an instruction that no known working menu uses.
vec(x, y, z)
{
    return (x, y, z);
}

is_on(value)
{
    return isdefined(value) && value;
}

menu_sound(alias)
{
    if(getdvarint("zmenu_quiet") == 0)
        self playsoundtoplayer(alias, self);
}

theme_color(index)
{
    switch(index)
    {
        case 1: return vec(0.9, 0.03, 0.08);
        case 2: return vec(0.15, 0.78, 0.1);
        case 3: return vec(0.5, 0.15, 1);
        case 4: return vec(0.95, 0.64, 0.05);
        case 5: return vec(1, 0.36, 0.03);
        case 6: return vec(1, 0.18, 0.55);
        case 7: return vec(0.5, 0.56, 0.66);
        case 9: return vec(0.05, 0.8, 0.45);
        case 10: return vec(1, 0.35, 0.15);
        case 11: return vec(0.03, 0.3, 0.9);
        case 12: return vec(1, 0.25, 0.65);
        case 13: return vec(0.3, 0.22, 0.75);
        case 14: return vec(0, 0.5, 1);
    }
    return vec(0.9, 0.02, 0.97);
}

// Each colour's partner. The edge lines drift from one to the other.
theme_second(index)
{
    switch(index)
    {
        case 1: return vec(1, 0.5, 0.1);
        case 2: return vec(0.9, 1, 0.2);
        case 3: return vec(1, 0.3, 0.85);
        case 4: return vec(1, 0.3, 0.12);
        case 5: return vec(1, 0.85, 0.2);
        case 6: return vec(0.55, 0.4, 1);
        case 7: return vec(0.3, 0.95, 1);
        case 9: return vec(0.6, 0.25, 1);
        case 10: return vec(0.75, 0.1, 0.75);
        case 11: return vec(0.1, 0.9, 0.85);
        case 12: return vec(0.3, 0.7, 1);
        case 13: return vec(0.6, 0.65, 1);
        case 14: return vec(0.1, 1, 0.9);
    }
    return vec(0.55, 0.15, 1);
}

// The panel is a very dark version of the colour.
panel_color(color)
{
    if(getdvarint("zmenu_theme") == 0)
        return vec(0.105, 0.004, 0.19);
    return (0.015 + color[0] * 0.09, 0.015 + color[1] * 0.09, 0.02 + color[2] * 0.09);
}

glass_alpha()
{
    glass = getdvarint("zmenu_glass");
    if(glass == 1)
        return 1;
    if(glass == 2)
        return 0.6;
    return 0.88;
}

destroy_list(list)
{
    if(!isdefined(list))
        return;
    keys = getarraykeys(list);
    for(i = 0; i < keys.size; i++)
    {
        elem = list[keys[i]];
        if(isdefined(elem))
            elem destroy();
    }
}
