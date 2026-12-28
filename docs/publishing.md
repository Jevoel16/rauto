# Publishing and earning

Checked on 2026-12-24. Roblox changes these rules often, so look at the linked pages before relying on a number.

## Publish

I publish by hand. Claude never does.

1. Check that the account may publish on the [eligibility page](https://create.roblox.com/settings/eligibility/public-publish).
2. Open `build/<game>.rbxl` in Studio, then **File > Publish to Roblox**. The first time, create a new experience. After that, choose the same one.
3. Fill in the content and maturity questionnaire on the Creator Dashboard. A game can't go public without it.
4. For Toxic or Tasty and Don't Wake the Mushroom, open **Experience Settings > Security** and turn on **Allow Mesh / Image APIs**. Without it, players see simple block shapes and plain panels.
5. Add the icon, thumbnails and description, then set the game to public.
6. Write the place ID in the game's `brief.md`.

Roblox's [December 2025 announcement](https://devforum.roblox.com/t/new-requirements-to-publish-and-update-public-experiences/4143953) asks for ID verification or a purchase made since January 1, 2025. Newer guides also describe extra steps to reach all ages, such as Roblox Plus or a 1,000 Robux fee per game. I couldn't confirm those on an official page, so go by what the eligibility page says.

## Sell passes and products

Publish the game first. Then, on the [Creator Dashboard](https://create.roblox.com/dashboard/creations), open the game and go to **Monetization**.

1. Create each pass or developer product and set its price.
2. Copy its ID into the game's `Passes.luau` or `Products.luau`, then build and publish again.
3. Buy one of each yourself to check that it arrives.
4. For paid random items, such as ride wheel spins, say so in the maturity questionnaire. Keep the product **unlisted**, so it is only sold in the game, next to its odds. Roblox's rules: [paid random items](https://create.roblox.com/docs/production/monetization/paid-random-items).

Roblox doesn't refund a purchase the game fails to grant, so test every product after each change to the purchase code.

## Get paid

Selling Robux to other people is against Roblox's rules. The [Developer Exchange](https://create.roblox.com/docs/production/monetization/developer-exchange) buys them from the creator instead:

- $0.0038 for each earned Robux
- at least 30,000 earned Robux ($114) per cash-out, once a month
- age 13 or older, a verified email, a payment account and a tax form

There is a higher rate for some purchases by verified adults in the US.
