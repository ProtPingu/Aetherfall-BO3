// ---------------------------------------------------------------
// Progress bar for slow jobs, in the menu's colours.
//   job = progress_job("UNLOCKING CHALLENGES", target, 131);
//   self thread progress_loop(job);      each player who should see it
//   job.done = 40;                       as the work goes on
//   progress_finish(job, "ALL DONE");
// Hidden while the menu is open: the game can only draw so much at once.
// ---------------------------------------------------------------
progress_job(title, target, total)
{
    job = spawnstruct();
    job.title = title;
    job.target = target;
    job.total = total;
    job.done = 0;
    job.finished = false;
    return job;
}

progress_finish(job, title)
{
    job.title = title;
    job.done = job.total;
    job.finished = true;
}

// Left end and length of the bar itself.
progress_left()
{
    return -146;
}

progress_width()
{
    return 292;
}

progress_loop(job)
{
    self notify("zmenu_progress");
    self endon("zmenu_progress");
    self endon("disconnect");

    self progress_remove();
    tick = 0;
    while(!job.finished)
    {
        // The player it was for has left.
        if(!isdefined(job.target))
        {
            self progress_remove();
            return;
        }
        if(self progress_blocked())
        {
            wait 0.1;
            continue;
        }
        if(!isdefined(self.zm_progress))
        {
            self progress_create(job);
            tick = 0;
        }
        self progress_draw(job, tick);
        tick++;
        wait 0.2;
    }

    if(self progress_blocked())
        return;
    if(!isdefined(self.zm_progress))
        self progress_create(job);
    self progress_done(job);
}

// The menu is open, or still fading out.
progress_blocked()
{
    if(!isdefined(self.zmenu))
        return false;
    return self.zmenu.open || isdefined(self.zmenu.fading);
}

progress_filled(job)
{
    return int(max(1, progress_width() * job.done / job.total));
}

// Rainbow moves through the first seven colours, like the menu.
progress_theme(tick)
{
    theme = getdvarint("zmenu_theme");
    if(theme == 8)
        return int(tick / 3) % 7;
    return theme;
}

progress_create(job)
{
    self progress_remove();
    self.zm_progress = empty_array();

    x = progress_left();
    w = progress_width();
    filled = progress_filled(job);
    accent = theme_color(progress_theme(0));
    second = theme_second(progress_theme(0));
    white = vec(1, 1, 1);

    self progress_box("panel", x - 14, -166, w + 28, 44, panel_color(accent), glass_alpha(), 1);
    self progress_box("edge", x - 14, -188, w + 28, 2, accent, 1, 3);
    self progress_box("track", x, -156, w, 10, white, 0.12, 2);
    self progress_box("fill", x, -156, filled, 10, accent, 1, 3);
    self progress_box("gloss", x, -159, filled, 4, white, 0.2, 4);
    self progress_box("shine", x, -156, 30, 10, white, 0, 5);
    self progress_box("tip", x + filled - 1, -156, 3, 14, second, 1, 6);

    self progress_text("title", "LEFT", x, 1.2, white);
    self progress_text("number", "RIGHT", x + w - 12, 1.4, white);
    self progress_text("percent", "LEFT", x + w - 10, 1.2, white);
    self.zm_progress["title"] settext(job.title);
    self.zm_progress["number"] setvalue(int(100 * job.done / job.total));
    self.zm_progress["percent"] settext("%");
}

progress_box(name, x, y, width, height, color, alpha, sort)
{
    elem = self hud::createicon("white", width, height);
    elem hud::setpoint("LEFT", "CENTER", x, y);
    elem.color = color;
    elem.sort = sort;
    self progress_add(name, elem, alpha);
}

progress_text(name, side, x, scale, color)
{
    elem = self hud::createfontstring("default", scale);
    elem hud::setpoint(side, "CENTER", x, -174);
    elem.color = color;
    elem.sort = 10;
    self progress_add(name, elem, 1);
}

progress_add(name, elem, alpha)
{
    elem.hidewheninmenu = true;
    elem.archived = true;
    elem.alpha = 0;
    elem fadeovertime(0.25);
    elem.alpha = alpha;
    self.zm_progress[name] = elem;
}

progress_draw(job, tick)
{
    x = progress_left();
    filled = progress_filled(job);

    // The same time as the loop's wait, so the bar grows without jumps.
    self.zm_progress["fill"] scaleovertime(0.2, filled, 10);
    self.zm_progress["gloss"] scaleovertime(0.2, filled, 4);
    self.zm_progress["tip"] hud::setpoint("LEFT", "CENTER", x + filled - 1, -156, 0.2);
    self.zm_progress["number"] setvalue(int(100 * job.done / job.total));

    // "Moving effects" is off in Settings.
    if(getdvarint("zmenu_still") != 0)
        return;

    // The bar drifts between the theme's two colours.
    if(tick > 0 && tick % 3 == 0)
    {
        theme = progress_theme(tick);
        color = theme_color(theme);
        if(tick % 6 == 0)
            color = theme_second(theme);
        self progress_color("fill", color, 0.6);
        self progress_color("edge", color, 0.6);
    }

    // A light runs along the filled part and fades out at the end.
    if(tick % 5 == 2 && filled > 50)
    {
        shine = self.zm_progress["shine"];
        shine hud::setpoint("LEFT", "CENTER", x, -156);
        shine hud::setpoint("LEFT", "CENTER", x + filled - 30, -156, 0.8);
        shine.alpha = 0.6;
        shine fadeovertime(0.8);
        shine.alpha = 0;
    }
}

progress_color(name, color, time)
{
    elem = self.zm_progress[name];
    elem fadeovertime(time);
    elem.color = color;
}

// Fills up, flashes white, turns green, then fades away.
progress_done(job)
{
    w = progress_width();
    green = vec(0.2, 0.95, 0.45);

    self.zm_progress["fill"] scaleovertime(0.2, w, 10);
    self.zm_progress["gloss"] scaleovertime(0.2, w, 4);
    self.zm_progress["tip"].alpha = 0;
    self.zm_progress["shine"].alpha = 0;
    self.zm_progress["number"] setvalue(100);
    self.zm_progress["title"] settext(job.title);
    self.zm_progress["fill"].color = vec(1, 1, 1);
    self.zm_progress["edge"].color = vec(1, 1, 1);
    self progress_color("fill", green, 0.5);
    self progress_color("edge", green, 0.5);
    self progress_color("number", green, 0.5);
    self progress_color("percent", green, 0.5);
    self menu_sound("uin_pip_open");
    wait 2.5;

    // Opening the menu removes the bar early.
    if(!isdefined(self.zm_progress))
        return;
    keys = getarraykeys(self.zm_progress);
    for(i = 0; i < keys.size; i++)
    {
        self.zm_progress[keys[i]] fadeovertime(0.4);
        self.zm_progress[keys[i]].alpha = 0;
    }
    wait 0.5;
    self progress_remove();
}

progress_remove()
{
    self destroy_list(self.zm_progress);
    self.zm_progress = undefined;
}
