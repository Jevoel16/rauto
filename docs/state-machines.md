# State machines

The template has none. When a game gets one, add it here.

## Lantern Hill: player session

Owner: `games/lantern-hill/src/shared/Session.luau`. The server keeps one session for each player, and progress is written only from `playing`, so a failed load never replaces a good save.

| State     | Event        | Next state |
| --------- | ------------ | ---------- |
| `loading` | `loaded`     | `playing`  |
| `loading` | `loadFailed` | `closed`   |
| `loading` | `left`       | `closed`   |
| `playing` | `left`       | `closed`   |

Any other pair is rejected. A full server also sends `loadFailed`, because the player never gets a plot.

## Toxic or Tasty: player session

Owner: `games/toxic-or-tasty/src/shared/Session.luau`. Same table as Lantern Hill's player session.

## Toxic or Tasty: mushroom

Owner: `games/toxic-or-tasty/src/shared/Mushroom.luau`

| State     | Event      | Next state |
| --------- | ---------- | ---------- |
| `growing` | `grabbed`  | `pulled`   |
| `growing` | `withered` | `gone`     |
| `pulled`  | `picked`   | `held`     |
| `pulled`  | `released` | `growing`  |
| `held`    | `used`     | `gone`     |
| `held`    | `dropped`  | `gone`     |

`held` ones are saved with the player, the others are not. `used` covers eating, selling and brewing. Any other pair is rejected, so two players can't pick the same mushroom and nobody can use one twice.

## Toxic or Tasty: health

Owner: `games/toxic-or-tasty/src/shared/Health.luau`. Strength and time left exist only while poisoned.

| State      | Event    | Next state                                                    |
| ---------- | -------- | ------------------------------------------------------------- |
| `healthy`  | `poison` | `poisoned`                                                    |
| `poisoned` | `poison` | `healthy`, after dying and losing stats (`Profile.eat`)       |
| `poisoned` | `cure`   | `healthy`, or `poisoned` and weaker if the potion is too weak |
| `poisoned` | `tick`   | `healthy` once the time is up, otherwise `poisoned`           |

`cure` and `tick` leave a healthy player healthy.

In the tutorial a second `poison` never kills. The worse of the two strengths stays, with a new timer.

## Toxic or Tasty: riding

Owner: `games/toxic-or-tasty/src/shared/Riding.luau`

| State     | Event        | Next state |
| --------- | ------------ | ---------- |
| `walking` | `mountBroom` | `broom`    |
| `walking` | `mountBoar`  | `boar`     |
| `broom`   | `dismount`   | `walking`  |
| `boar`    | `dismount`   | `walking`  |

Any other pair is rejected. Dying sends `dismount`.

## Toxic or Tasty: portal

Owner: `games/toxic-or-tasty/src/shared/Portal.luau`. Each portal has its own state.

| State      | Event      | Next state |
| ---------- | ---------- | ---------- |
| `hidden`   | `entered`  | `occupied` |
| `hidden`   | `faded`    | `closed`   |
| `occupied` | `finished` | `closed`   |

Any other pair is rejected, so a second player can't follow the first one in. `finished` is sent when the time is up, the player goes back through the well, poison kills them, or they leave the game.

## Toxic or Tasty: tutorial

Owner: `games/toxic-or-tasty/src/shared/Tutorial.luau`. Saved with the player.

| State     | Event       | Next state |
| --------- | ----------- | ---------- |
| `find`    | `picked`    | `plant`    |
| `plant`   | `planted`   | `wake`     |
| `wake`    | `woke`      | `collect`  |
| `collect` | `collected` | `grow`     |
| `grow`    | `bought`    | `read`     |
| `read`    | `opened`    | `decide`   |
| `read`    | `used`      | `done`     |
| `decide`  | `used`      | `done`     |
| any       | `skipped`   | `done`     |

Any other pair is rejected, and nothing leaves `done`. A player can only send `opened` and `skipped`; the server sends the rest.

## Toxic or Tasty: garden bed

Owner: `games/toxic-or-tasty/src/shared/Garden.luau`. Saved with the player. The kind exists only while something grows, and the poison only while `sprouting`.

| State       | Event      | Next state  |
| ----------- | ---------- | ----------- |
| `empty`     | `planted`  | `sprouting` |
| `sprouting` | `wokeGood` | `earning`   |
| `sprouting` | `wokeBad`  | `stinking`  |
| `earning`   | `taken`    | `empty`     |
| `stinking`  | `taken`    | `empty`     |

Any other pair is rejected, so a bed never holds two and a sprout can't be taken out. `taken` is only sent after a won fight. Whether a sprout is poisonous stays on the server.

## Toxic or Tasty: fight

Owner: `games/toxic-or-tasty/src/shared/Fight.luau`. One for each player at most, in `src/server/Fights.luau`. Not saved: leaving halfway leaves the mushroom in its bed.

| State      | Event        | Next state |
| ---------- | ------------ | ---------- |
| `fighting` | `foeDown`    | `won`      |
| `fighting` | `playerDown` | `lost`     |
| `fighting` | `fled`       | `lost`     |

Nothing leaves `won` or `lost`. `fled` covers running away, taking too long, dying and leaving the game.

## Toxic or Tasty: daily quiz

Owner: `games/toxic-or-tasty/src/shared/Quiz.luau`. Each server runs one, in `src/server/Quizzes.luau`.

| State       | Event        | Next state  |
| ----------- | ------------ | ----------- |
| `idle`      | `opened`     | `lobby`     |
| `lobby`     | `nobodyCame` | `idle`      |
| `lobby`     | `started`    | `asking`    |
| `asking`    | `closed`     | `revealing` |
| `revealing` | `asked`      | `asking`    |
| `revealing` | `finished`   | `results`   |
| `results`   | `cleared`    | `idle`      |

Any other pair is rejected. Answers only count in `asking`, one for each player and question. The right answer is sent to players only in `revealing`.
