-- ROADS-KIT (roadkit1): lines of the side quests "The Courier's Boat" (rk2).
return {
  kind = "text", lang = "en", ns = "rk2",
  lines = {
    where = "THE COURIER'S LANDING by the Tobin River, R5",
    step_find = "MARL's boat drifted off on the Tobin with the mail bag in it. A side arm of the calm reach runs west into the rock. SURF in and look.",
    step_back = "You have the mail bag. Bring it to MARL at the landing south of Riverbend.",
    marl_name = "COURIER MARL",
    marl_ask = { "My boat! One bad knot and off it went, with the whole mail bag in it.", "It turned into that crack in the rock, on the far bank up from here. The walls go straight up. I can't swim that.",
      "If you've got a POKeMON that carries you over water, would you look?" },
    marl_wait = "Up the river, far bank. A crack in the rock with water in it. You'd ride right past it.",
    marl_thanks = { "The bag! And still dry! You've saved half the valley's letters.", "Take this. And this. I insist." },
    marl_done = "I tie two knots now.",
    bag_full = "Your bag is full. I'll keep it here for you.",
    bag_found = { "A rowboat lies on the beach with a torn rope on its bow. There's a mail bag under the seat.", "You took the MAIL BAG." },
  },
}
