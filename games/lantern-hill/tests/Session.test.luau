local Session = require("../src/shared/Session")

assert(Session.next("loading", "loaded") == "playing", "starts playing once loaded")
assert(Session.next("loading", "loadFailed") == "closed", "closes when loading fails")
assert(Session.next("loading", "left") == "closed", "closes when the player leaves early")
assert(Session.next("playing", "left") == "closed", "closes when the player leaves")
assert(Session.next("playing", "loaded") == nil, "can't load twice")
assert(Session.next("closed", "loaded") == nil, "a closed session stays closed")
