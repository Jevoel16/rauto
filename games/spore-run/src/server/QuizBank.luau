-- Kept on the server, because players' devices can read everything in Shared.
-- Never ask or hint whether a real mushroom can be eaten. Sources: docs/quiz-sources.md

-- Image IDs, or 0 for a photo that isn't uploaded. Upload with plain names: a device can look up an image's name.
local PHOTOS = {
	lionsMane = 133403259216869,
	shaggyInkCap = 110503526458332,
	turkeyTail = 86933425922329,
	birdsNest = 139224663013176,
	morel = 84131432700533,
	bleedingTooth = 101118986855342,
	amethystDeceiver = 118980466934484,
	orangePeel = 128253292397097,
	candlesnuff = 95045950829786,
	yellowStagshorn = 102437346161093,
	hoofFungus = 133649102874866,
	skyBlue = 109426288178368,
	redCage = 76547340858917,
	scarletElfCup = 83359894387520,
	collaredEarthstar = 89624784858920,
	octopusStinkhorn = 81718506040907,
	commonPuffball = 115761379514707,
}

local NAME = "What is this one called?"

-- `ask` is used while there is no photo, `askPhoto` once there is. The first option is the right one.
local QUESTIONS = {
	{
		photo = "lionsMane",
		askPhoto = NAME,
		ask = "Which one grows as a white clump of long, dangling spines?",
		options = { "Lion's mane", "Turkey tail", "Scarlet elf cup", "Hoof fungus" },
		fact = "Lion's mane has hanging spines instead of gills. It often grows on beech and maple trees.",
	},
	{
		photo = "shaggyInkCap",
		askPhoto = NAME,
		ask = "Which one has a tall white cap covered in shaggy scales?",
		options = { "Shaggy ink cap", "Orange peel fungus", "Candlesnuff fungus", "Turkey tail" },
		fact = "The shaggy ink cap is also called the lawyer's wig.",
	},
	{
		photo = "turkeyTail",
		askPhoto = "Which bird's tail gave this fungus its name?",
		ask = "One striped, fan-shaped fungus is named after a bird's tail. Which bird?",
		options = { "Turkey", "Penguin", "Owl", "Flamingo" },
		fact = "Turkey tail looks like a wild turkey's spread tail feathers. It grows all over the world.",
	},
	{
		photo = "birdsNest",
		askPhoto = NAME,
		ask = "Which one looks like a tiny cup with little eggs in it?",
		options = { "Bird's nest fungus", "Lion's mane", "Amethyst deceiver", "Hoof fungus" },
		fact = "The tiny eggs in a bird's nest fungus are packets of spores.",
	},
	{
		photo = "morel",
		askPhoto = "What is this kind of mushroom called?",
		ask = "Which mushroom has a cap full of pits, like a honeycomb?",
		options = { "Morel", "Puffball", "Ink cap", "Earthstar" },
		fact = "A morel's cap is a network of ridges and pits, a lot like a honeycomb.",
	},
	{
		photo = "bleedingTooth",
		askPhoto = "What are the red drops on this fungus?",
		ask = "The young bleeding tooth fungus is covered in red drops. What are they?",
		options = { "Liquid it pushes out", "Ladybirds", "Berries", "Paint" },
		fact = "The bleeding tooth fungus oozes red drops while it is young. Later it turns plain brown.",
	},
	{
		photo = "amethystDeceiver",
		askPhoto = NAME,
		ask = "Which small mushroom is bright purple when it is young?",
		options = { "Amethyst deceiver", "Morel", "Yellow stagshorn", "Turkey tail" },
		fact = "The amethyst deceiver is named after amethyst, a purple gemstone.",
	},
	{
		photo = "orangePeel",
		askPhoto = "This fungus is named after something people drop. What?",
		ask = "One bright orange, cup-shaped fungus looks like something people drop. What?",
		options = { "Orange peel", "A traffic cone", "A carrot", "A basketball" },
		fact = "The orange peel fungus really does look like bits of peel left on the ground.",
	},
	{
		photo = "candlesnuff",
		askPhoto = NAME,
		ask = "Which one has thin black branches with white tips?",
		options = { "Candlesnuff fungus", "Scarlet elf cup", "Common puffball", "Morel" },
		fact = "Candlesnuff fungus grows in groups on rotting wood. It is also called carbon antlers.",
	},
	{
		photo = "yellowStagshorn",
		askPhoto = "This fungus is named after part of an animal. Which part?",
		ask = "A bright yellow, branching fungus is named after part of an animal. Which part?",
		options = { "A stag's antlers", "A cat's whiskers", "A duck's feet", "A fox's tail" },
		fact = "Yellow stagshorn is jelly-like and grows on the dead wood of conifer trees.",
	},
	{
		photo = "hoofFungus",
		askPhoto = NAME,
		ask = "Which one grows on tree trunks and is shaped like a horse's foot?",
		options = { "Hoof fungus", "Bird's nest fungus", "Shaggy ink cap", "Amethyst deceiver" },
		fact = "Hoof fungus is also called tinder fungus. It grows on tree trunks.",
	},
	{
		photo = "skyBlue",
		askPhoto = "Which country has this mushroom on its 50-dollar note?",
		ask = "Which country has a bright blue mushroom on its 50-dollar note?",
		options = { "New Zealand", "Canada", "Singapore", "Jamaica" },
		fact = "The sky-blue mushroom is on New Zealand's 50-dollar note, next to a bird called the kokako.",
	},
	{
		photo = "redCage",
		askPhoto = NAME,
		ask = "Which one looks like a hollow ball made of red bars?",
		options = { "Red cage fungus", "Lion's mane", "Hoof fungus", "Bird's nest fungus" },
		fact = "The red cage fungus starts as a white egg. The cage unfolds when the egg splits.",
	},
	{
		photo = "scarletElfCup",
		askPhoto = NAME,
		ask = "Which one looks like a small, bright red bowl?",
		options = { "Scarlet elf cup", "Candlesnuff fungus", "Common puffball", "Turkey tail" },
		fact = "The scarlet elf cup is bright red inside and paler on the outside.",
	},
	{
		photo = "collaredEarthstar",
		askPhoto = NAME,
		ask = "Which one has a round ball sitting on a star of pointed arms?",
		options = { "Collared earthstar", "Orange peel fungus", "Shaggy ink cap", "Morel" },
		fact = "A young earthstar is a ball. Its skin then splits into pointed arms and lifts the middle up.",
	},
	{
		photo = "octopusStinkhorn",
		askPhoto = "Which sea animal is this fungus named after?",
		ask = "A stinkhorn with long red arms is named after a sea animal. Which one?",
		options = { "Octopus", "Dolphin", "Seahorse", "Crab" },
		fact = "The octopus stinkhorn has four to eight arms. It also smells like something rotten.",
	},
	{
		photo = "commonPuffball",
		askPhoto = "What happens when a raindrop hits this one after it ripens?",
		ask = "What happens when a raindrop hits a ripe puffball?",
		options = { "It puffs out spores", "It rolls away", "It turns blue", "It closes like a flower" },
		fact = "A ripe puffball has a hole in the top. A raindrop is enough to push out a puff of spores.",
	},

	{
		ask = "What do mushrooms make instead of seeds?",
		options = { "Spores", "Nuts", "Pollen", "Eggs" },
		fact = "Spores are so small that you need a microscope to see just one.",
	},
	{
		ask = "What is the hidden, thread-like part of a fungus called?",
		options = { "Mycelium", "Nectar", "Coral", "Bark" },
		fact = "A mushroom is only the part you see. The mycelium spreads through soil or wood.",
	},
	{
		ask = "What do you call a scientist who studies fungi?",
		options = { "A mycologist", "A geologist", "An astronomer", "A zoologist" },
		fact = "Mycology is the study of fungi. The word comes from the Greek for fungus.",
	},
	{
		ask = "Which group do mushrooms belong to?",
		options = { "Fungi", "Plants", "Animals", "Bacteria" },
		fact = "Fungi have a kingdom of their own, separate from plants and animals.",
	},
	{
		ask = "Which are fungi more closely related to?",
		options = { "Animals", "Trees", "Grass", "Bacteria" },
		fact = "Fungi and animals share an ancestor that lived after plants had already split off.",
	},
	{
		ask = "Fungi are built with chitin. Where else is chitin found?",
		options = { "In insect shells", "In bird feathers", "In human hair", "In tree bark" },
		fact = "Chitin makes the walls of fungus cells strong, and the outer shells of insects too.",
	},
	{
		ask = "What is a circle of mushrooms in the grass called?",
		options = { "A fairy ring", "A crop circle", "A moon wheel", "A goblin gate" },
		fact = "Old stories said fairies made them. Really, a fungus is growing under the ring.",
	},
	{
		ask = "Some fungi make rotting wood glow. What is that glow called?",
		options = { "Foxfire", "Moonshine", "Owl light", "Frostbite" },
		fact = "Foxfire is a faint blue-green light that some fungi make in rotting wood.",
	},
	{
		ask = "How much land does one giant honey fungus in Oregon cover?",
		options = { "Over 1,000 football fields", "One classroom", "One tennis court", "Half a football field" },
		fact = "It covers 2,385 acres. It is one of the largest living things ever found.",
	},
	{
		ask = "Where is most of Oregon's giant honey fungus?",
		options = { "Under the ground", "In the treetops", "At the bottom of a lake", "Inside a cave" },
		fact = "It hides in the soil and under tree bark. Mushrooms only pop up in autumn.",
	},
	{
		ask = "Some mushrooms have a ring around the stem. What is it?",
		options = { "What's left of a veil", "A bite mark", "A spider's web", "A growth ring, like a tree's" },
		fact = "A thin veil covers the young gills. When the cap opens, the veil tears and leaves a ring.",
	},
	{
		ask = "What are the thin blades under many mushroom caps called?",
		options = { "Gills", "Fins", "Petals", "Scales" },
		fact = "Gills make the spores and drop them into the air.",
	},
	{
		ask = "What does a spore print show?",
		options = { "The colour of the spores", "The mushroom's age", "The time of day", "Animal footprints" },
		fact = "Leave a cap on paper and its falling spores make a coloured pattern.",
	},
	{
		ask = "A lichen is a fungus living together with what?",
		options = { "Algae", "Ants", "Ferns", "Worms" },
		fact = "The algae make food from sunlight and the fungus gives them a home. Some use bacteria instead.",
	},
	{
		ask = "Many forest fungi team up with which part of a tree?",
		options = { "The roots", "The flowers", "The seeds", "The topmost leaves" },
		fact = "The fungus brings the tree water and minerals, and the tree shares its sugar.",
	},
	{
		ask = "What do leafcutter ants do with the leaves they collect?",
		options = { "Farm a fungus on them", "Weave a roof", "Make boats", "Trade them with bees" },
		fact = "Leafcutter ants carry leaves home to feed their underground fungus gardens.",
	},
	{
		ask = "About how many spores can one giant puffball make?",
		options = { "Trillions", "About ten", "A few hundred", "Exactly one" },
		fact = "One big puffball can hold around seven trillion spores.",
	},
	{
		ask = "A giant puffball is often about as big as what?",
		options = { "A football", "A pea", "A grape", "A bus" },
		fact = "Some grow much bigger, up to 80 centimetres across.",
	},
	{
		ask = "When does the barometer earthstar open its arms?",
		options = { "When the air is damp", "At midnight", "When it hears a sound", "When it snows" },
		fact = "Its arms curl up again in dry weather, which protects the spores inside.",
	},
	{
		ask = "Where do truffles grow?",
		options = { "Under the ground", "On rooftops", "In the sea", "On top of flowers" },
		fact = "Truffles grow close to tree roots. Animals dig them up and spread their spores.",
	},
	{
		ask = "People once carried hoof fungus around. What did it help them do?",
		options = { "Start fires", "Write letters", "Catch fish", "Tell the time" },
		fact = "Otzi, a man who lived about 5,000 years ago, was found with pieces of it.",
	},
	{
		ask = "Which colour is the milk inside an indigo milk cap?",
		options = { "Blue", "Pink", "Black", "Yellow" },
		fact = "The blue milk slowly turns green once air touches it.",
	},
	{
		ask = "Which medicine comes from a mould?",
		options = { "Penicillin", "Aspirin", "Sunscreen", "Toothpaste" },
		fact = "Moulds are fungi. Penicillin comes from one called Penicillium.",
	},
	{
		ask = "Bakers use yeast to make bread rise. What is yeast?",
		options = { "A tiny fungus", "A crushed seed", "A kind of salt", "An insect" },
		fact = "Yeast is a fungus made of single cells, far too small to see one by one.",
	},
	{
		ask = "Stinkhorns smell awful. Which visitors does that bring?",
		options = { "Flies", "Bats", "Fish", "Penguins" },
		fact = "Flies land on the smelly slime, then carry its spores to new places.",
	},
	{
		ask = "What is special about Australia's ghost fungus?",
		options = { "It glows in the dark", "It floats in the air", "It can whistle", "It is invisible" },
		fact = "The ghost fungus makes its own soft light at night.",
	},
	{
		ask = "How do the tiny eggs leave a bird's nest fungus?",
		options = { "Raindrops splash them out", "Birds carry them", "They hatch and walk", "They melt" },
		fact = "A raindrop can throw them about a metre away.",
	},
	{
		ask = "What happens to a shaggy ink cap as it gets old?",
		options = { "It turns into black goo", "It turns to stone", "It shrinks to a seed", "It grows leaves" },
		fact = "It dissolves itself into something that looks like black ink.",
	},
	{
		ask = "What can plants do that fungi can't?",
		options = { "Make food from sunlight", "Grow in soil", "Live in a forest", "Take in water" },
		fact = "Fungi soak up food from the things around them, such as fallen leaves.",
	},
	{
		ask = "Which important forest job do many fungi do?",
		options = { "Break down dead wood", "Guard bird nests", "Wake up the owls", "Stop the wind" },
		fact = "Fungi are recyclers. They turn dead wood and leaves back into food for the soil.",
	},
	{
		ask = "Why is the amethyst deceiver called a deceiver?",
		options = { "Its colour fades", "It hides from people", "It copies sounds", "It moves at night" },
		fact = "Its purple fades with age, which makes it hard to recognise.",
	},
	{
		ask = "What does an octopus stinkhorn look like before it opens?",
		options = { "A white egg", "A black feather", "A green leaf", "A blue shell" },
		fact = "Red arms push out of the egg and spread wide.",
	},
}

return { PHOTOS = PHOTOS, QUESTIONS = QUESTIONS }
