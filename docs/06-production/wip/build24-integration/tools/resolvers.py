def project_g5(i, ours, theirs):
    if i == 0:
        return ours + theirs
    return ('enabled=PackedStringArray("res://addons/admob/plugin.cfg", "res://addons/gut/plugin.cfg", '
            '"res://addons/meadow_notify/plugin.cfg", "res://addons/play_app_update/plugin.cfg", '
            '"res://addons/play_in_app_review/plugin.cfg")\n')


def hub_g5(i, ours, theirs):
    head = ours.split("## Lekcije vodiča čekaju")[0]
    return head + (
        "## Lekcije vodiča čekaju dok je poruka otvorena (i dok ekran „Update needed\" drži igru, P15,\n"
        "## i dok Pip pita za podsjetnike, build 24 G5).\n"
        "func is_notice_open() -> bool:\n"
        "\treturn (_save_notice != null and _save_notice.is_open()) \\\n"
        "\t\tor (_newer_notice != null and _newer_notice.is_open()) or AppUpdate.is_blocking() \\\n"
        "\t\tor Reminders.is_asking()\n")


RESOLVERS = {
    "project_g5": project_g5,
    "hub_g5": hub_g5,
}


def settings_g5_k10(i, ours, theirs):
    marker = "\n\n## Build 24 (G5): prekidač vodi Reminders"
    body, funcs = ours.split(marker, 1)
    return theirs + body + marker + funcs


def homefield_e3(i, ours, theirs):
    goals = ours.split("\n")[0] + "\n"
    return goals + theirs


def keep_both(i, ours, theirs):
    return ours + theirs


RESOLVERS.update({
    "settings_g5_k10": settings_g5_k10,
    "homefield_e3": homefield_e3,
    "keep_both": keep_both,
})


def catalog_arena(i, ours, theirs):
    o_dop, o_rest = ours.split("\n\n## #109", 1)
    t_dop, t_rest = theirs.split("\n\n## #110", 1)
    return o_dop + "\n" + t_dop + "\n\n## #109" + o_rest.rstrip("\n") + "\n\n## #110" + t_rest


RESOLVERS["catalog_arena"] = catalog_arena


def stage_badge(i, ours, theirs):
    return ("\t\t# Build 23 · D3: i vijenac koji čeka claim (isto kao nagrada Level Patha);\n"
            "\t\t# build 24 § 8.8: i tačka spremne sljedeće besplatne sezone.\n"
            "\t\tvar reward := GameState.is_season_playable(id) and (\n"
            "\t\t\tGameState.has_level_reward_ready(id) or GameState.meadow_trophy_ready(id))\n"
            "\t\tif reward or _ready_dot_on(id):\n")


RESOLVERS["stage_badge"] = stage_badge


def news_5b(i, ours, theirs):
    step5b = theirs.split("\t# 6 · Reduce motion")[0]
    return step5b + ours


def take_ours(i, ours, theirs):
    return ours


RESOLVERS.update({"news_5b": news_5b, "take_ours": take_ours})
