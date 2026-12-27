-- COLOSSEUM+ CPLUS-BAG-1 (cpbag1, 2026-12-27): THE BAG UPGRADES' giver (plus/bag/BagUpgrade, COLOSSEUM_PLUS.md 49). Not a
-- tracked quest: it only carries RONA's P*DA mail (PlusMail). plus/bag/BagUpgrade sets `bagup.tip` when the first upgrade
-- can be crafted (BUILDER LEVEL 3, also for an old save already past it) or the first time a pocket overflows into the PC.
return {
  kind = "quest",
  id = "bagup",
  title = "Bag Upgrades",
  type = "side",
  placeholder = true,
  flags = { "tip" },
  mails = { { id = "tip", from = "rona_name", subject = "mail_subject", body = "mail_body", when = { flag = "bagup.tip" } } },
  scripts = {},
}
