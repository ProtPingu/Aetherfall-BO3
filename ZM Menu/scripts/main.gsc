// ---------------------------------------------------------------
// Setup. Only the host gets the menu.
// ---------------------------------------------------------------
on_player_spawned()
{
    if(!self ishost() || isdefined(self.zmenu))
        return;

    self.zmenu = spawnstruct();
    self.zmenu.open = false;
    self.zmenu.low = false;
    self.zmenu.gun_until = 0;
    self.zmenu.stack = empty_array();
    self.zmenu.options = empty_array();
    self.zmenu.hud = empty_array();

    self thread menu_input();
    self thread menu_end_game();
    level thread load_camos();
    hook_kills();

    wait 3;
    if(menu_allowed())
        self thread hud_splash();
}

// Locked in public matches as soon as another real player is present.
// Solo, private, custom and LAN games are fine.
menu_allowed()
{
    if(!gamemodeismode(0))
        return true;

    humans = 0;
    player_list = getplayers();
    for(i = 0; i < player_list.size; i++)
    {
        if(!player_list[i] istestclient())
            humans++;
    }
    return humans <= 1;
}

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

// ---------------------------------------------------------------
// Input
// ---------------------------------------------------------------
menu_input()
{
    self endon("disconnect");
    level endon("end_game");

    held = 0;
    idle = 0;
    while(true)
    {
        wait 0.05;

        if(!menu_allowed())
        {
            if(!is_on(level.zmenu_locked))
            {
                level.zmenu_locked = true;
                self menu_close();
                reset_everything();
                self iprintln("^1Menu locked: other players are in this public match");
            }
            continue;
        }
        level.zmenu_locked = false;

        if(!self.zmenu.open)
        {
            if(self adsbuttonpressed() && self meleebuttonpressed())
            {
                self menu_open();
                while(self adsbuttonpressed() || self meleebuttonpressed())
                    wait 0.05;
            }
            continue;
        }

        self menu_hold_fire(gettime() > self.zmenu.gun_until);

        if(self meleebuttonpressed())
        {
            self menu_back();
            self wait_for_release();
            held = 0;
            idle = 0;
        }
        else if(self usebuttonpressed())
        {
            self menu_select();
            self wait_for_release();
            held = 0;
            idle = 0;
        }
        else if(self attackbuttonpressed() || self adsbuttonpressed())
        {
            step = 1;
            if(!self attackbuttonpressed())
                step = -1;
            self menu_scroll(step);

            // One step per tap. Holding speeds up after the third.
            held++;
            idle = 0;
            if(held == 1)
                self wait_while_scrolling(5);
            else if(held < 4)
                wait 0.1;
            else
                wait 0.05;
        }
        else
        {
            held = 0;
            idle++;
            // Keep live numbers (round, zombies left) current.
            if(idle >= 20)
            {
                idle = 0;
                if(is_on(self.zmenu.live))
                    self menu_refresh();
            }
        }
    }
}

wait_for_release()
{
    while(self meleebuttonpressed() || self usebuttonpressed())
        wait 0.05;
}

wait_while_scrolling(ticks)
{
    for(i = 0; i < ticks; i++)
    {
        if(!self attackbuttonpressed() && !self adsbuttonpressed())
            return;
        wait 0.05;
    }
}

// Puts the gun away while the menu is open, so scrolling doesn't shoot.
menu_hold_fire(hold)
{
    if(self laststand::player_is_in_laststand())
        hold = false;
    if(hold == self.zmenu.low)
        return;
    self.zmenu.low = hold;
    if(hold)
        self disableweapons();
    else
        self enableweapons();
}

// Weapon options call this first: they need the gun in the player's
// hands. It stays up for a moment afterwards so the change can be seen.
gun_up(target)
{
    if(!isdefined(target.zmenu) || !target.zmenu.open)
        return;
    target.zmenu.gun_until = gettime() + 4000;
    target menu_hold_fire(false);
    for(i = 0; i < 30; i++)
    {
        if(target getcurrentweapon() != level.weaponnone)
            break;
        wait 0.05;
    }
    target.zmenu.gun_until = gettime() + 1500;
}

menu_end_game()
{
    self endon("disconnect");
    level waittill("end_game");
    self menu_close();
}

// ---------------------------------------------------------------
// Navigation. Each stack entry is a page with its own cursor.
// ---------------------------------------------------------------
menu_open()
{
    self.zmenu.open = true;
    self.zmenu.stack = empty_array();
    self notify("zmenu_counters");
    self counters_remove();
    self progress_remove();
    self hud_create();
    self menu_sound("uin_pip_open");
    self menu_protect(true);
    self menu_push("main", self);
    self thread theme_cycle();
}

menu_close()
{
    was_open = self.zmenu.open;
    self.zmenu.open = false;
    self notify("zmenu_closed");
    self hud_close();
    self menu_hold_fire(false);
    if(!was_open)
        return;
    self menu_protect(false);
    self menu_sound("uin_pip_close");
    self thread counter_loop();
}

// Optional: no damage while the menu is open. Off when the setting says so.
menu_protect(on)
{
    if(on && getdvarint("zmenu_unsafe") == 0)
    {
        self.zmenu.safe = true;
        self enableinvulnerability();
    }
    else if(is_on(self.zmenu.safe))
    {
        self.zmenu.safe = false;
        if(!is_on(self.zm_god))
            self disableinvulnerability();
    }
}

menu_sound(alias)
{
    if(getdvarint("zmenu_quiet") == 0)
        self playsoundtoplayer(alias, self);
}

menu_push(name, target)
{
    page = spawnstruct();
    page.name = name;
    page.target = target;
    page.cursor = 0;
    page.first = 0;
    self.zmenu.stack[self.zmenu.stack.size] = page;
    self menu_refresh();
}

menu_back()
{
    last = self.zmenu.stack.size - 1;
    if(last <= 0)
    {
        self menu_close();
        return;
    }
    self.zmenu.stack[last] = undefined;
    self menu_refresh();
}

menu_page()
{
    return self.zmenu.stack[self.zmenu.stack.size - 1];
}

menu_scroll(step)
{
    count = self.zmenu.options.size;
    if(count == 0)
        return;

    page = self menu_page();
    page.cursor += step;
    if(page.cursor >= count)
        page.cursor = 0;
    if(page.cursor < 0)
        page.cursor = count - 1;
    self hud_update();
}

menu_select()
{
    page = self menu_page();
    option = self.zmenu.options[page.cursor];
    if(!isdefined(option))
        return;

    self hud_flash();
    if(isdefined(option.page))
    {
        self menu_push(option.page, option.target);
        return;
    }

    // The player this page was about has left.
    if(!isdefined(page.target))
    {
        self menu_back();
        return;
    }

    self thread [[option.func]](page.target, option.arg);
    wait 0.1;
    if(self.zmenu.open)
        self menu_refresh();
}

menu_refresh()
{
    page = self menu_page();
    self.zmenu.options = empty_array();
    self.zmenu.live = false;

    if(isdefined(page.target))
        self build_page(page.name, page.target);
    else
        self.zmenu.title = "Player left";

    if(page.cursor >= self.zmenu.options.size)
        page.cursor = 0;
    self hud_update();
}

// ---------------------------------------------------------------
// Option types. desc is the help line shown at the bottom.
// ---------------------------------------------------------------
add_option(label, func, arg, desc)
{
    option = spawnstruct();
    option.label = label;
    option.func = func;
    option.arg = arg;
    option.desc = desc;
    self.zmenu.options[self.zmenu.options.size] = option;
    return option;
}

// Another name for add_option: self addOpt("Label", &my_function);
addOpt(label, func, arg, desc)
{
    return self add_option(label, func, arg, desc);
}

// Shows ON or OFF on the right.
add_toggle(label, state, func, arg, desc)
{
    option = self add_option(label, func, arg, desc);
    option.toggle = true;
    option.state = is_on(state);
}

// Shows a word on the right.
add_choice(label, value, func, arg, desc)
{
    option = self add_option(label, func, arg, desc);
    option.value = value;
}

// Shows a number on the right.
add_number(label, number, func, arg, desc)
{
    option = self add_option(label, func, arg, desc);
    option.number = number;
}

add_page(label, page, target, desc)
{
    option = self add_option(label, undefined, undefined, desc);
    option.page = page;
    option.target = target;
}

do_nothing(target, arg)
{
}
