// ---------------------------------------------------------------
// Look: one tall panel from the top of the screen to the bottom, after the
// Caked Up menu from Black Ops 2: thin bright edges, the title over a line,
// and a bright bar on the selected option.
// Positions are from the middle of the screen (640 x 480).
// The game only draws so many pieces at once, and counts "archived" ones
// separately. In a real match, text past the 22nd piece did not show, so 20
// are normal text, and 9 boxes and 11 pieces of text are archived.
// ---------------------------------------------------------------
// Change the menu's name here. It is shown at the top and when a match starts.
menu_name()
{
    return "A E T H E R F A L L";
}

menu_width()
{
    return 230;
}

menu_rows()
{
    return 13;
}

row_height()
{
    return 20;
}

// Middle of a row.
row_y(row)
{
    return -138 + (row * row_height());
}

menu_left()
{
    side = getdvarint("zmenu_side");
    if(side == 1)
        return 82;
    if(side == 2)
        return -312;
    return -115;
}

side_name()
{
    side = getdvarint("zmenu_side");
    if(side == 1)
        return "Right";
    if(side == 2)
        return "Left";
    return "Centre";
}

theme_count()
{
    return 15;
}

theme_name(index)
{
    switch(index)
    {
        case 1: return "Blood";
        case 2: return "Toxic";
        case 3: return "Element 115";
        case 4: return "Gold";
        case 5: return "Ember";
        case 6: return "Rose";
        case 7: return "Ghost";
        case 8: return "Rainbow";
        case 9: return "Aurora";
        case 10: return "Sunset";
        case 11: return "Ocean";
        case 12: return "Candy";
        case 13: return "Midnight";
        case 14: return "Ice";
    }
    return "Caked Up";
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

// How see-through the panel is.
glass_name()
{
    glass = getdvarint("zmenu_glass");
    if(glass == 1)
        return "Solid";
    if(glass == 2)
        return "Clear";
    return "Normal";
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

cycle_glass(target, arg)
{
    glass = getdvarint("zmenu_glass") + 1;
    if(glass > 2)
        glass = 0;
    setdvar("zmenu_glass", glass);
    self fade_to("panel", glass_alpha(), 0.25);
}

// The colour showing now. Rainbow moves through the first seven.
theme_now()
{
    theme = getdvarint("zmenu_theme");
    if(theme != 8)
        return theme;
    if(isdefined(self.zmenu.hue))
        return self.zmenu.hue;
    return 0;
}

theme_cycle()
{
    self endon("disconnect");
    self endon("zmenu_closed");

    self.zmenu.hue = 0;
    while(true)
    {
        wait 0.6;
        if(getdvarint("zmenu_theme") != 8)
            continue;
        self.zmenu.hue++;
        if(self.zmenu.hue > 6)
            self.zmenu.hue = 0;
        self apply_color(theme_color(self.zmenu.hue), 0.6);
    }
}

apply_color(color, time)
{
    self.zmenu.accent = color;
    self.zmenu.second = theme_second(self theme_now());
    self color_elem("panel", panel_color(color), time);
    self color_elem("bar", color, time);
    self color_elem("thumb", self.zmenu.second, time);
    self color_edges(color, time);
}

color_edges(color, time)
{
    self color_elem("left", color, time);
    self color_elem("right", color, time);
    self color_elem("line", color, time);
    self color_elem("under", color, time);
}

color_elem(name, color, time)
{
    elem = self.zmenu.hud[name];
    if(!isdefined(elem))
        return;
    if(time > 0)
        elem fadeovertime(time);
    elem.color = color;
}

hud_create()
{
    self hud_destroy();
    self notify("zmenu_splash");
    self destroy_list(self.zmenu.splash);
    self.zmenu.splash = undefined;

    x = menu_left();
    w = menu_width();
    self.zmenu.accent = theme_color(self theme_now());
    self.zmenu.second = theme_second(self theme_now());
    accent = self.zmenu.accent;
    white = vec(1, 1, 1);
    pale = vec(0.86, 0.8, 0.95);
    grey = vec(0.68, 0.62, 0.78);

    // The panel, its edges, and the lines under the title and the options.
    self hud_box("panel", x, 0, w, 480, panel_color(accent), glass_alpha(), 1);
    self hud_box("left", x - 2, 0, 2, 480, accent, 1, 3);
    self hud_box("right", x + w, 0, 2, 480, accent, 1, 3);
    self hud_box("line", x, -160, w, 2, accent, 1, 3);
    self hud_box("shine", x, -160, 50, 2, white, 0.85, 4);
    self hud_box("under", x, 122, w, 2, accent, 1, 3);
    self hud_box("thumb", x + w - 4, -8, 2, 260, self.zmenu.second, 0.9, 3);

    // The selection bar, with a lighter top half so it looks glossy.
    self hud_box("bar", x, row_y(0), w, 18, accent, 0.95, 2);
    self hud_box("gloss", x, row_y(0) - 5, w, 8, white, 0.16, 3);

    self hud_text("brand", "CENTER", x + (w / 2), -206, 1, pale);
    self hud_text("title", "CENTER", x + (w / 2), -182, 2, white);
    for(i = 0; i < menu_rows(); i++)
    {
        self hud_text("row" + i, "LEFT", x + 14, row_y(i), 1.3, white);
        self hud_text("val" + i, "RIGHT", x + w - 12, row_y(i), 1.2, white);
    }
    self hud_text("desc", "CENTER", x + (w / 2), 140, 1, white);
    self hud_text("help", "CENTER", x + (w / 2), 158, 1, grey);
    self hud_text("spot", "CENTER", x + (w / 2), 178, 1, pale);

    // The last four rows and the footer are archived: see the top of the file.
    self hud_archive("desc");
    self hud_archive("help");
    self hud_archive("spot");
    for(i = 9; i < menu_rows(); i++)
    {
        self hud_archive("row" + i);
        self hud_archive("val" + i);
    }

    self hud_set("brand", menu_name());
    self hud_set("help", "[{+speed_throw}]/[{+attack}] move  [{+activate}] pick  [{+melee}] back");

    // Everything fades in, and slides in from the side if it is at one.
    slide = 0;
    if(getdvarint("zmenu_side") == 1)
        slide = 40;
    if(getdvarint("zmenu_side") == 2)
        slide = -40;

    keys = getarraykeys(self.zmenu.hud);
    for(i = 0; i < keys.size; i++)
    {
        elem = self.zmenu.hud[keys[i]];
        if(slide != 0)
            elem move_from(elem.home_x + slide, 0.2);
        elem fadeovertime(0.2);
        elem.alpha = elem.full_alpha;
    }

    // The panel and its edges unfold from the middle of the screen.
    self unfold("panel", w);
    self unfold("left", 2);
    self unfold("right", 2);

    self.zmenu.drawn = "";
    self.zmenu.depth = 0;
    self thread hud_animate(x, w);
}

unfold(name, width)
{
    elem = self.zmenu.hud[name];
    elem setshader("white", width, 8);
    elem scaleovertime(0.22, width, 480);
}

hud_archive(name)
{
    self.zmenu.hud[name].archived = true;
}

// Starts an element at start_x and glides it home.
move_from(start_x, time)
{
    self hud::setpoint(self.side, "CENTER", start_x, self.home_y);
    self hud::setpoint(self.side, "CENTER", self.home_x, self.home_y, time);
}

// Constant movement: the edges drift between two colours, the bar
// breathes, and a light runs along the line under the title.
hud_animate(x, w)
{
    self endon("disconnect");
    self endon("zmenu_anim");

    wait 0.4;
    tick = 0;
    while(true)
    {
        // "Moving effects" is off in Settings.
        if(getdvarint("zmenu_still") != 0)
        {
            self fade_to("shine", 0, 0.2);
            wait 0.5;
            continue;
        }

        if(tick % 4 == 0)
        {
            self fade_to("shine", 0.85, 0.2);
            self color_edges(self.zmenu.second, 1);
            self.zmenu.hud["shine"] hud::setpoint("LEFT", "CENTER", x + w - 50, -160, 1);
        }
        if(tick % 4 == 2)
        {
            self color_edges(self.zmenu.accent, 1);
            self.zmenu.hud["shine"] hud::setpoint("LEFT", "CENTER", x, -160, 1);
        }

        glow = 0.95;
        if(tick % 2 == 0)
            glow = 0.72;
        self fade_to("bar", glow, 0.5);

        tick++;
        wait 0.5;
    }
}

fade_to(name, alpha, time)
{
    elem = self.zmenu.hud[name];
    if(!isdefined(elem))
        return;
    elem fadeovertime(time);
    elem.alpha = alpha;
}

// A white flash on the selection when an option is picked.
hud_flash()
{
    elem = self.zmenu.hud["bar"];
    if(!isdefined(elem))
        return;
    elem.color = vec(1, 1, 1);
    elem fadeovertime(0.3);
    elem.color = self.zmenu.accent;
}

// Fades the menu out, then removes it.
hud_close()
{
    self notify("zmenu_anim");
    self destroy_list(self.zmenu.fading);
    self.zmenu.fading = self.zmenu.hud;
    self.zmenu.hud = empty_array();

    keys = getarraykeys(self.zmenu.fading);
    for(i = 0; i < keys.size; i++)
    {
        elem = self.zmenu.fading[keys[i]];
        if(!isdefined(elem))
            continue;
        elem fadeovertime(0.15);
        elem.alpha = 0;
    }
    self thread hud_close_finish();
}

hud_close_finish()
{
    self endon("disconnect");
    self endon("zmenu_anim");
    wait 0.2;
    self destroy_list(self.zmenu.fading);
    self.zmenu.fading = undefined;
}

// Removes the menu at once, with anything still fading out.
hud_destroy()
{
    self notify("zmenu_anim");
    self destroy_list(self.zmenu.fading);
    self destroy_list(self.zmenu.hud);
    self.zmenu.fading = undefined;
    self.zmenu.hud = empty_array();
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

// Shown once, when the match starts.
hud_splash()
{
    self endon("disconnect");
    self endon("zmenu_splash");
    if(self.zmenu.open)
        return;
    theme = self theme_now();

    name = self hud::createfontstring("default", 2.6);
    name hud::setpoint("CENTER", "CENTER", 0, -150);
    name settext(menu_name());
    line = self hud::createicon("white", 2, 2);
    line hud::setpoint("CENTER", "CENTER", 0, -132);
    line.color = theme_second(theme);
    hint = self hud::createfontstring("default", 1.3);
    hint hud::setpoint("CENTER", "CENTER", 0, -118);
    hint.color = vec(0.8, 0.83, 0.9);
    hint settext("[{+speed_throw}] + [{+melee}] to open");

    parts = array(name, line, hint);
    self.zmenu.splash = parts;
    for(i = 0; i < parts.size; i++)
    {
        parts[i].hidewheninmenu = true;
        parts[i].archived = false;
        parts[i].alpha = 0;
        parts[i] fadeovertime(0.5);
        parts[i].alpha = 1;
    }
    line scaleovertime(0.6, 260, 2);
    wait 4.5;
    for(i = 0; i < parts.size; i++)
    {
        parts[i] fadeovertime(0.5);
        parts[i].alpha = 0;
    }
    wait 0.6;
    for(i = 0; i < parts.size; i++)
        parts[i] destroy();
}

hud_box(name, x, y, width, height, color, alpha, sort)
{
    elem = self hud::createicon("white", width, height);
    elem hud::setpoint("LEFT", "CENTER", x, y);
    elem.side = "LEFT";
    elem.home_x = x;
    elem.home_y = y;
    elem.color = color;
    elem.alpha = 0;
    elem.full_alpha = alpha;
    elem.sort = sort;
    elem.hidewheninmenu = true;
    elem.archived = true;
    self.zmenu.hud[name] = elem;
}

hud_text(name, side, x, y, scale, color)
{
    elem = self hud::createfontstring("default", scale);
    elem hud::setpoint(side, "CENTER", x, y);
    elem.side = side;
    elem.home_x = x;
    elem.home_y = y;
    elem.color = color;
    elem.alpha = 0;
    elem.full_alpha = 1;
    elem.sort = 10;
    elem.hidewheninmenu = true;
    elem.archived = false;
    self.zmenu.hud[name] = elem;
}

// Only sends text to the game when it changes.
hud_set(name, text)
{
    elem = self.zmenu.hud[name];
    if(isdefined(elem.shown) && elem.shown == text)
        return;
    elem.shown = text;
    elem settext(text);
}

hud_set_value(row, option)
{
    name = "val" + row;
    elem = self.zmenu.hud[name];

    if(isdefined(option.number))
    {
        elem.shown = undefined;
        elem.color = vec(0.95, 0.85, 0.45);
        elem setvalue(option.number);
        return;
    }

    text = "";
    color = vec(0.85, 0.87, 0.92);
    if(isdefined(option.page))
    {
        text = ">";
        color = vec(0.72, 0.64, 0.85);
    }
    else if(is_on(option.toggle))
    {
        text = "OFF";
        color = vec(0.68, 0.62, 0.78);
        if(option.state)
        {
            text = "ON";
            color = vec(0.35, 0.95, 0.55);
        }
    }
    else if(isdefined(option.value))
    {
        text = option.value;
        color = vec(0.95, 0.85, 0.45);
    }
    elem.color = color;
    self hud_set(name, text);
}

hud_update()
{
    if(!self.zmenu.open)
        return;

    page = self menu_page();
    rows = menu_rows();
    count = self.zmenu.options.size;
    x = menu_left();

    // Scroll the list only when the cursor would leave it.
    if(page.cursor < page.first)
        page.first = page.cursor;
    if(page.cursor >= page.first + rows)
        page.first = page.cursor - rows + 1;
    if(page.first > 0 && page.first + rows > count)
        page.first = int(max(0, count - rows));

    // Long titles (with a player's name) get smaller text.
    title = self.zmenu.hud["title"];
    title.fontscale = 2;
    if(self.zmenu.title.size > 20)
        title.fontscale = 1.3;
    self hud_set("title", self.zmenu.title);

    spot = 0;
    if(count > 0)
        spot = page.cursor + 1;
    self hud_set("spot", spot + " / " + count);

    // On a new page, the title and rows glide in one after another:
    // from the right going deeper, from the left going back.
    drawn = page.name + self.zmenu.stack.size + self.zmenu.title;
    fresh = drawn != self.zmenu.drawn;
    self.zmenu.drawn = drawn;
    from = 26;
    if(self.zmenu.stack.size < self.zmenu.depth)
        from = -26;
    self.zmenu.depth = self.zmenu.stack.size;
    if(fresh)
        self glide_in(title, from, 0, 0.15);

    for(i = 0; i < rows; i++)
    {
        option = self.zmenu.options[page.first + i];
        row = self.zmenu.hud["row" + i];
        if(!isdefined(option))
        {
            self hud_set("row" + i, "");
            self hud_set("val" + i, "");
            continue;
        }

        picked = page.first + i == page.cursor;
        row.color = row_color(page.first + i - page.cursor);
        if(fresh)
        {
            row.nudged = picked;
            self glide_in(row, from, row_step(picked), 0.1 + (i * 0.03));
            self glide_in(self.zmenu.hud["val" + i], from, 0, 0.1 + (i * 0.03));
        }
        else
            self nudge_row(row, picked);
        self hud_set("row" + i, option.label);
        self hud_set_value(i, option);
        // Coloured values are hard to read on the bright bar.
        if(picked)
            self.zmenu.hud["val" + i].color = vec(1, 1, 1);
    }

    desc = "";
    option = self.zmenu.options[page.cursor];
    if(isdefined(option))
    {
        if(isdefined(option.desc))
            desc = option.desc;
        else if(isdefined(option.page))
            desc = "Open this page";
        else if(is_on(option.toggle))
            desc = "Switch on or off";
    }
    self hud_set("desc", desc);

    y = row_y(page.cursor - page.first);
    self.zmenu.hud["bar"] hud::setpoint("LEFT", "CENTER", x, y, 0.12);
    self.zmenu.hud["gloss"] hud::setpoint("LEFT", "CENTER", x, y - 5, 0.12);

    // Scrollbar: its size and place show how much of the list is on screen.
    // Hidden when everything fits.
    thumb = self.zmenu.hud["thumb"];
    if(count <= rows)
    {
        thumb.alpha = 0;
        return;
    }
    size = int(max(16, 260 * rows / count));
    place = int((260 - size) * page.first / (count - rows));
    thumb.alpha = 0.9;
    thumb setshader("white", 2, size);
    thumb.height = size;
    thumb hud::setpoint("LEFT", "CENTER", x + menu_width() - 4, -148 + place + int(size / 2));
}

// Every row is easy to read. The selected one is pure white on the bar.
row_color(away)
{
    if(away == 0)
        return vec(1, 1, 1);
    return vec(0.84, 0.8, 0.9);
}

// How far the selected row's text steps to the right.
row_step(picked)
{
    if(picked)
        return 6;
    return 0;
}

nudge_row(row, picked)
{
    if(is_on(row.nudged) == picked)
        return;
    row.nudged = picked;
    row hud::setpoint("LEFT", "CENTER", row.home_x + row_step(picked), row.home_y, 0.1);
}

glide_in(elem, from, step, time)
{
    elem hud::setpoint(elem.side, "CENTER", elem.home_x + from, elem.home_y);
    elem hud::setpoint(elem.side, "CENTER", elem.home_x + step, elem.home_y, time);
    elem.alpha = 0;
    elem fadeovertime(time);
    elem.alpha = 1;
}

// ---------------------------------------------------------------
// Names: "zm_bgb_near_death_experience" -> "Near Death Experience"
// ---------------------------------------------------------------
pretty(name, prefix)
{
    if(!isdefined(level.zmenu_upper))
    {
        level.zmenu_upper = empty_array();
        lower = "abcdefghijklmnopqrstuvwxyz";
        upper = "ABCDEFGHIJKLMNOPQRSTUVWXYZ";
        for(i = 0; i < 26; i++)
            level.zmenu_upper[lower[i]] = upper[i];
    }

    if(isdefined(prefix) && issubstr(name, prefix))
        name = getsubstr(name, prefix.size);

    words = strtok(name, "_");
    text = "";
    for(i = 0; i < words.size; i++)
    {
        word = words[i];
        first = word[0];
        if(isdefined(level.zmenu_upper[first]))
            first = level.zmenu_upper[first];
        if(i > 0)
            text += " ";
        text += first;
        if(word.size > 1)
            text += getsubstr(word, 1);
    }
    return text;
}
