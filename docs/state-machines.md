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
