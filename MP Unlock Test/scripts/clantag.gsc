// Changes your own clan tag without using the game's tag editor.
// Saved to the player's account.
// In a private match the game can keep showing scripts the old tag, so this
// always saves and never decides from what it reads back. The lobby is the
// real check.
// The old tag is never printed: special characters in it could crash the game.
do_clear_clantag(target, arg)
{
    self endon("disconnect");

    // First time: an empty tag. Next time: a plain letter, in case the game
    // ignores empty ones. Then empty again, and so on.
    self.mp_tag_letter = !is_on(self.mp_tag_letter);
    tag = "x";
    name = "the letter x";
    if(self.mp_tag_letter)
    {
        tag = "";
        name = "an empty tag";
    }

    self setdstat("clantagstats", "clanname", tag);
    wait 0.5;
    uploadstats(self);
    wait 1;

    self iprintlnbold("Sent ^2" + name + "^7. Finish the match, then look in the lobby");
    now = self getdstat("clantagstats", "clanname");
    if(isdefined(now) && now == tag)
        self iprintlnbold("This match already shows the new tag");
}
