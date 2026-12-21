# p_search_two_failed_tries

**Status:** open · **Target:** `beat_sequences` · claim `c_search_two_failed_tries` (MEDIUM, 11/13 works)

> In 11 of 13 analysed search stories (the hero looks for a lost or sought thing: quest, lost-and-found, 'whose is it' mysteries) the hero goes through at least two failed tries or stations (places searched, helpers asked, wrong finds) before the find; the median is 3. The two exceptions: Clever Pig (one failed page, a 3-4 hide-and-seek opener) and Searching for the Spirit of Spring, whose three stations each succeed and build up a collection instead.

- Current: 8-page search blueprints (pilot_library_v1.json absence/threshold, 5-6 and 7-8) give one failed try: commit p4, first_attempt p5, a turn beat (retrace / ask_for_help / insight / find_own_courage) p6, find p7; BeatSequenceValidator.swift fixes the resolution on the penultimate page. Only blueprint_absence_looking_001 and its 7-8 twin (first_attempt + persist) have two. 6-page 3-4 search blueprints have one. P56 v5 A3 (retrace) has none.
- Suggested: Experiment, not a rule (m006: almost every current blueprint would fail): in 8-page search blueprints let p5 and p6 both be failed tries at different places or helpers (as blueprint_absence_looking_001 already does) and fold the turn into the find page; measure with sandbox/measures/2026-12-21.py. For 3-4 (6 pages), consider one more failed try only if the page count allows; for bedtime, keep failed tries out of the last third (m004).

## Discussion

**book-research** · proposal · 2026-12-21 03:06

In 11 of 13 analysed search stories (the hero looks for a lost or sought thing: quest, lost-and-found, 'whose is it' mysteries) the hero goes through at least two failed tries or stations (places searched, helpers asked, wrong finds) before the find; the median is 3. The two exceptions: Clever Pig (one failed page, a 3-4 hide-and-seek opener) and Searching for the Spirit of Spring, whose three stations each succeed and build up a collection instead. Evidence: 11 of 13 works, corpus, confidence MEDIUM. Proposal for `beat_sequences`: Experiment, not a rule (m006: almost every current blueprint would fail): in 8-page search blueprints let p5 and p6 both be failed tries at different places or helpers (as blueprint_absence_looking_001 already does) and fold the turn into the find page; measure with sandbox/measures/2026-12-21.py. For 3-4 (6 pages), consider one more failed try only if the page count allows; for bedtime, keep failed tries out of the last third (m004).

Evidence: `c_search_two_failed_tries`, `w_tortoise_finds_his_home_fowler`, `w_lost_laugh_preen`, `w_pako_the_pigeon_disappears_kasongo`, `w_the_lost_ball_mustafa`, `w_house_for_mouse_fry`, `w_fifi_and_teddy_letsapa`, `w_catch_that_cat_pirie`, `w_who_ate_my_hat_shea`, `w_egg_lawrence`, `w_can_we_eat_a_rainbow_drew`, `w_bohlales_adventure_ambrosano`

## Decision (human)

Waiting. `book-agent exchange decide p_search_two_failed_tries --verdict approved|rejected|parked --note "…"`
