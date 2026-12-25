"""Layer 2: Iceland and Antarctica. Steam vents, the spring boots, and ledges that need them."""
from rooms import room

# The boots stand among warm stones, with somewhere to try them at once.
room('warm_stones', 1, 'tool', '''
##############
#gg.........g#
#33.........3#
######..######
#............#
#............#
d............d
d..*.........d
##############
''', '''
ice_lantern 4 3 .8; penguin_chick 9.6 3 .6; icicles_2 3.6 4 .8; icicles_1 10.8 4 .8; steam_vent 5 8 .8; cairn 2 8 .7
ice_lantern 6.4 8 .9
turf_house 8.8 8 .85; puffins 11.6 8 .7; snow_bank_1 6.6 8.03; snowflake_1 5 5.4; snowflake_2 9 5; snowflake_3 7 6
aurora_2 7 1.1 .6
''', tool='springBoots')

# A longship under the northern lights. Steam carries whoever waits for it.
room('northern_lights', 1, 'landmark', '''
???ttttttttt???
??t.........tt?
?t............t
t.............t
t*...........gt
ttttt.....ttttt
?ttt.......ttt?
t.............t
t.............t
t.............t
d......^......d
ttttttttttttttt
''', '''
aurora_1 7 1.1 .9; aurora_3 9.6 2.1 .8; aurora_2 4 2.2 .7
ice_lantern 3 5 .7; ice_lantern 11.6 5 .7; puffins 12.6 5 .6; turf_house 12 11 .85; longship 3.4 11 .95; steam_vent 7.5 11 .8
ice_lantern 5.6 11 .8; ice_lantern 9.4 11 .8; puffins 10.2 11 .7
icicles_2 11.6 7.02 .6; icicles_1 2.6 7.02 .7; snow_bank_1 9 11.03; snowflake_1 6 5; snowflake_2 8.4 4; snowflake_3 9 8
snowflake_1 5 8.4
''', stamp='iceland')

# The penguins got up there somehow.
room('penguin_camp', 1, 'landmark', '''
##############
#............#
#............#
#*...........#
#tt..........#
######.#######
#............#
#............#
d............d
d............d
##############
''', '''
aurora_1 8 1.1 .8; penguins 4.2 5 .7; penguins 8.4 5 .75 flip; penguin_chick 9.2 5 .65; iceberg 10.6 5 .55; ice_lantern 2.4 4 .7
icicles_3 3.4 1 .8; snow_bank_1 8 5.03; snowflake_2 6 2.4; snowflake_1 10 3
icicles_2 2.4 6 .8; icicles_1 9 6 .8; icicles_3 11.6 6 .7; tent 3 10 .9; flag_pole 4.6 10 .9; camp_flag 4.6 8.56 .9; sled 7.4 10 .7
ice_lantern 6 10 .8; snowman 9.4 10 .8; penguins 11 10 .6; snow_bank_2 10 10.03 .8
''', needs=['springBoots'], stamp='antarctica')

# Three breaths of steam, one above another.
room('steam_ladder', 1, 'challenge', '''
#########
#g......#
#*......#
##.....##
#.......#
#.....^.#
#....####
#.......#
#.......#
#.......#
#^......#
####....#
#.......#
#.......#
d.......d
d....^..d
#########
''', '''
steam_vent 6.5 6 .7; steam_vent 1.5 11 .7; steam_vent 5.5 16 .8; ice_lantern 2.4 16 .8; basalt_hung 5 1 .7; icicles_2 2.4 12 .7
icicles_1 6.8 7 .7; ice_lantern 2.7 11 .6
ice_shards_3 7 16 .5; snowflake_1 4 8; snowflake_2 5 13; snowflake_3 3 5; puffins 5.3 6 .5
''')

# Fire on one side and ice on the other.
room('fire_meets_ice', 1, 'quiet', '''
??tttttttttt??
?t..........t?
t............t
d............d
d..........e.d
ttt........ttt
??tttttttttt??
''', '''
lava_fall 9.4 1 1.1; lava_splash 9.4 6 .9; lava_bubble 8.2 6 .8; basalt_2 6.8 6 .7; basalt_hung 11 1 .7; basalt_1 12.8 5 .6
frozen_fall 4 1 1.1; icicles_3 2.4 1 .8; icicles_2 5.6 1 .8; ice_shards_2 3.8 6 .8; ice_shards_1 5.2 6 .6; snow_bank_1 1.6 5.03 .7
ammonite 6.6 2.7 .7; puffins 1 5 .6
''')

# Something very big lay down here, long ago.
room('whale_fall', 1, 'quiet', '''
???tttttttt???
??t........tt?
?t...........t
d............d
d............d
tt....e.....tt
?tttttttttttt?
''', '''
aurora_3 7 1.1 .8; whale_bones 7.4 6 1.1; snow_bank_1 4 6.03; snow_bank_1 10 6.03 .8; ice_lantern 2.6 6 .8; ice_lantern 11.4 6 .6
icicles_2 4 1 .7; icicles_3 9 1 .7
penguin_chick 1.4 5 .6; snowflake_1 5 3; snowflake_2 8 2.4; snowflake_3 10 3.6
''')

# A chimney of ice with a floor too far below it.
room('ice_chimney', 1, 'puzzle', '''
###########
#gg......3#
#33....*.e#
#####.#####
#.........#
#.........#
#.........#
#.........#
d.........d
d.........d
###########
''', '''
aurora_2 5.6 1 .6; ice_lantern 3.6 3 .7; penguin_chick 8.6 3 .5; icicles_3 2 4 .8; icicles_1 7.4 4 .8; icicles_2 3.8 4 .7
frozen_fall 8.8 4 1.1
ice_shards_1 2.2 10 .8; ice_shards_2 8.6 10 .7; snow_bank_2 5.4 10.03 .9; ice_lantern 4 10 .8; cairn 6.6 10 .7; snowflake_1 4 6
snowflake_2 6 5.6; snowflake_3 3 7.6
''', needs=['grapple'])
