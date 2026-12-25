"""Layer 4: Australia, Madagascar, Botswana and Tanzania. Very hard rock, and light that opens seals."""
from rooms import room

# A miner's home underground, and one more seam behind the wall.
room('opal_dugout', 3, 'landmark', '''
????tttttttt???
??tt........tt?
?t............t
d.............d
d...e.........d
ttttt.........d
?t...s........d
?t.*4sttttttttt
?ttttt4?4??????
''', '''
gum_branch_2 4.4 1 .8; gum_branch_1 10.4 1 .9; miner_lamp 3 2 .8; miner_lamp 7.6 1; miner_lamp 12.4 2 .8; dugout 2.6 5 .7
road_sign 4.3 5 .5
windpumps 7.6 7; windlasses 10 7 .9; roo 12 7 .8 flip; opal_1 2.4 8 .6; dry_grass_2 6.6 7.03 .8; dry_grass_1 13.4 7.03
''', stamp='australia')

# Up through the roots of the baobab, past everyone who lives there.
room('lemur_roots', 3, 'landmark', '''
???tttttt???
??t......t??
?t........t?
t*.........t
tttt.......t
t..........t
t......ttttt
t..........t
t..........t
tttt.......t
t..........t
d..........d
d..........d
tttttttttttt
''', '''
baobab_root_1 4.6 1.1 .8; baobab_root_2 7.4 1.1; baobab_root_1 9.8 7 .8; miner_lamp 6 1 .9; miner_lamp 2.4 5 .8; miner_lamp 8.4 7 .8
miner_lamp 2.4 10 .8
baobabs 6 13 .95; lemurs 2.8 4 .9; lemurs 8 6 .8; lemurs 9.4 6 .6; chameleons 2 9 .7; baobab_root_arch 9 13 .9; butterfly_1 5 3.6
butterfly_2 6.4 8.4; dry_grass_3 2.4 13.03 .8; weaver_nest 3.6 1.1 .8
''', stamp='madagascar')

# The river comes through once a year. The elephants know when.
room('river_delta', 3, 'landmark', '''
????ttttttt????
??tt.......tt??
?t...........t?
d.............d
d.............d
ttt.........ttt
??t~~~~~~~~~t??
??tt~~~~~*~tt??
???ttttttttt???
''', '''
miner_lamp 4.4 1.2; miner_lamp 10.6 1.2; baobab_root_2 8 1 .8; weaver_nest 6 1.05 .8; weaver_nest 6.7 1.05 .6
weaver_bird 6.4 2.6 .8
elephants 1.4 5 .8; papyrus_1 3.8 7 .9; papyrus_2 10.8 7 .9; dugout_canoe 7.2 6.12 .9; meerkats 13 5 .7; meerkats 13.6 5 .55
butterfly_2 9 3.4; dry_grass_2 12.3 5.03 .7
''', stamp='botswana')

# Somebody walked here three and a half million years ago. Follow them.
room('first_footprints', 3, 'landmark', '''
????tttttttt????
??tt........tt??
?t............t?
d..............d
d..............d
tttttttttttttstt
?????????tt.*.t?
??????????tttt??
''', '''
paw_prints 2.4 4.98 .7; paw_prints 4 4.98 .7; paw_prints 5.6 4.98 .7; paw_prints 7.2 4.98 .7; paw_prints 8.8 4.98 .7
paw_prints 10.4 4.98 .7; paw_prints 12 4.98 .7
acacias 3 5; giraffes 6 5 .8; acacias 10.4 5 .8; termite_mound_1 14.6 5 .7; miner_lamp 5 1.05 .8; miner_lamp 8.6 1.05 .9
drum 1.2 5 .7; dry_grass_2 7.8 5.03 .8; butterfly_1 8.4 2.8 .8
''', stamp='tanzania')

# The old mirror still turns toward whatever light there is.
room('mirror_hall', 3, 'tool', '''
????#########
?ttt#ggSS...#
t...#44SS...#
t...######..#
d...........d
d..*........d
ttttttttttttt
''', '''
sun_door 9.4 6 .9; mirrors 5.4 6 1; sun_disc_dim 7.4 6 .8; miner_lamp 2 2 .9; miner_lamp 6.8 4 .7; miner_lamp 10.6 1 .7
red_stalagmite 11 6 .6; dry_grass_1 2 6.03
''', tool='mirrorLamp')

# It lay down in the mud, and somebody finds the ribs very comfortable.
room('bone_bed', 3, 'quiet', '''
???tttttttttt???
??t..........tt?
?t.............t
d..............d
d.......e......d
tttttttttttttttt
''', '''
dinosaur 7.6 5.02 1.15; egg_nest 12.6 5 .8; egg_nest 13.7 5 .6; miner_lamp 4 1.1 .8; miner_lamp 11.4 1.1 .9
red_stalactite_1 8.6 1 .8; dry_grass_1 1.6 5.03; dry_grass_2 11.6 5.03 .8
''')

# Light has to go round two corners.
room('two_suns', 3, 'puzzle', '''
###############
#4g...S...S...#
#4*...S...S...#
########..###S#
#............S#
#..#######SSSS#
d..#..........#
d..S..........#
d..S..........#
###############
''', '''
mirrors 6 9 .9; sun_disc_dim 2 9 .7; miner_lamp 1.8 4 .7; miner_lamp 7 6 .8; miner_lamp 4.4 1 .7; miner_lamp 8.6 1 .7
sun_door 11 9 .9; opal_big 4 3 .6; termite_mound_1 9 9 .7; dry_grass_1 4.8 9.03
''', needs=['mirrorLamp'])

# The burrow filled with water, and whoever dug it moved upstairs.
room('drowned_burrow', 3, 'puzzle', '''
###############
d.............d
d.............d
##~~###########
##~~~#~~~#~~~~#
#~~#~~~#~~~#~~#
############~~#
#~~~#~~~#~~~~~#
#~#~~~#~~~#~~~#
#~~############
#~~~#~~~#~~~*4#
#~#~~~#~~~#~~4#
###############
''', '''
meerkats 7 3 .8; meerkats 7.7 3 .6; miner_lamp 5 1 .7; miner_lamp 11 1 .7; dry_grass_2 9 3.03 .8; termite_mound_1 12.6 3 .8
opal_1 8.5 6 .5; opal_1 4.4 9 .5; opal_2 4.4 12 .6; opal_1 8.5 12 .5
''', needs=['divingBell'])
