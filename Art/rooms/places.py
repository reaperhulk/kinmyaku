"""The places beside the mountain, each behind a doorway in the street, drawn like the rooms.

Usage: places.py          writes GameCore/Sources/GameCore/Places/*.json, one file for each place
The characters are those of the rooms, and some more: `D` a doorway, `L` a stone lantern, `P` a painting to look at, and `B` boards that
slide away when every lantern burns. At the hot spring there are also `k` clay that holds the water back, `W` the spring itself, and `T` the
bath that it fills. In the kiln `L` is a hearth, and `k` the clay in the doors between its rooms. In the walled garden `U` is the crack that lets
the daylight in, `/` and `\\` are mirrors, `6` to `9` the seeds in the order in which they wake, `=` stone lattice that light falls through,
and `x` `y` `z` the hatches that the first three seeds push open. The first `D` from the top is where she comes in, and in the kiln the last. Behind Finn's door `X` `Y` `Z` are
the doors that open when he says so, and `*` is what he has for her. In the bell hall `A` is the stone where
a phrase is heard, `i` `j` `l` `m` `o` the bells from the lowest to the highest, and `u` `v` the floors that open. Lanterns and paintings count from the top down.
"""
import rooms
from rooms import HERE, room, write
START = len(rooms.ROOMS); PLACES = HERE + '/../../GameCore/Sources/GameCore/Places/'

# An old stair in three flights, dark until its five lanterns burn. The last painting is behind the boards at the bottom.
room('lantern_path', 0, 'quiet', '''
######################################
#..............#######################
#.....................################
#.................L.....cc...#########
#.D...L..........###....cs...........#
#########..P............ss...........#
###############.........ss...........#
#....#################..s1...........#
#...L########################........#
#..##############################....#
#....############################....#
#....#######.........................#
#.............................L......#
#.............................#......#
#.............................#....P.#
#............................#########
#................P...##cgcc###########
#...........###########..L.###########
#######BBB############################
#######............................###
#######............................###
#######............................###
#######............................###
###................................###
###................................###
###................................###
###.................P...........D..###
######################################
''', '''
path_painting_1 11.6 5.25; path_painting_2 35 14.25 .95; path_painting_3 17.6 16.2
path_wall 14.6 26.95 1.85 flip; path_wall 26.6 26.95 1.85
path_gold_1 23.2 23.45 1.15; path_gold_1 17.8 23.45 1.15 flip; path_gold_2 22.6 25.05 .95; path_gold_2 18.4 25.05 .95 flip
path_crowd 11.6 26.92; path_crowd 28.2 26.92 1 flip; path_sun 20.55 21.6; path_bowl 20.5 26.85 1.12
old_root_1 1.6 1 .9; old_root_2 21 2 .9; old_root_1 27.6 3 .8; root_hair_2 8 1 .8; root_hair_3 13.6 1 .8; root_hair_1 32.6 4 .9; root_hair_2 35.4 4 .8
moss_hanging 4.4 1 .8; moss_hanging 23 3 .8; lantern_hung 15.8 2 .8; lantern_lost_hung 30.6 4 .9
fern_1 1.6 5 .7; pot_broken 8 5 .7; mushroom_glow 14.4 6 .7; fern_2 16.4 7 .7; moss_1 20.6 7.03 .7; pot_jar 22.6 8 .7; mushroom_2 28.3 8 .7; fox_statue 31 9 .9; fern_1 33 9 .7; mushroom_shelf 36.6 8.4 .7
mushroom_shelf 33.2 11 .6; fern_2 32.2 15 .8; stalactite_1 22.4 11 .8; root_hair_3 25.4 11 .9; stalactite_2 13.4 11 .8; root_hair_2 9 12 .9; old_root_2 6 12 1; lantern_lost_hung 19.6 11 .9
moss_2 27.4 16.03 .7; pot_tall 22.2 16 .7; mushroom_1 14.4 17 .7; fern_1 11 18 .8; pot_mended 5.2 18 .8; little_shrine 2.4 18 .9; mushroom_glow 6.2 18 .6; moss_1 2 12.03 .7
old_root_1 10.6 19 1.1; old_root_2 31.6 19 1.1; root_hair_3 14.4 19 1; root_hair_3 27 19 1; moss_hanging 24 19 .9; fern_1 4 27 .8; fern_2 34.2 27 .7; mushroom_glow 5.4 27 .7
firefly 4 3; firefly 13 3.4; firefly 20 5; firefly 31 7; firefly 32 12.4; firefly 24 13; firefly 9 14; firefly 3 15; firefly 9 22; firefly 30 21; firefly 16 21
moth 6 3.4 .7; moth 29 12 .7
''')

# Tamaki's spring: the water has to be let down from basin to basin, through three plugs of old clay, into the bath at the bottom.
room('hot_spring', 1, 'quiet', '''
####################################
#..............................#####
#..............................#####
#.D............................#####
##########....#######.........W#####
##########..........#~~~~~~~~~~#####
##########..........k~~~~~~~~~~#####
##############..####################
####............####################
####............####################
####............#......#############
####............k......#############
#####################..#############
#................###............####
#................###............####
#..................#............####
#..................k............####
#.D............P.###################
####TTTTTTTTTT######################
####################################
''', '''
bath_sign 5.2 4 .9; snow_lantern 7.6 4 .8; snow_bank_1 1.6 4 .7; icicles_2 4 1 .8; icicles_1 9.4 1 .8; hang_ice_chimes_1 12.4 1 .9; icicles_3 17.4 1 .8; hang_ice_curtain 20.6 1 .9; icicles_2 24.6 1 .9; icicles_1 28.6 1 .7
cairn 15.8 4 .7; snow_bank_2 18.4 4 .8; puffins 16.9 4 .7; bath_rocks_1 20.1 4.1 .6
ice_lantern 12 7 .8; ember_plant 17.4 7 .7; icicles_3 17.6 5 .5
hang_ice_chimes_2 6.4 8 .8; icicles_1 10.6 8 .7; pool_hot_spring 7.6 12.02 .7; ember_plant 5 12 .8; bath_buckets 10.4 12 .8; ice_lantern 13.4 12 .8; sulphur_mound 4.9 12 .6
ice_flowers 18.6 12 .7; icicles_2 19.4 10 .5
basalt_1 30.4 17 .8; basalt_2 28.4 17 .7; ember_plant 23.6 17 .8; snow_lantern 25.6 17 .8; icicles_1 23.6 13 .8; hang_ice_curtain 27.4 13 .8; icicles_3 30 13 .7
bath_screen 9 18.02 1; bath_screen 6.2 18.02 1; bath_buckets 14.7 18 .8; bath_rocks_1 3.3 18.1 .8; bath_rocks_2 14.1 18.1 .7; ice_lantern 1.3 18 .7; hang_pennants 8.6 13 1; hang_ice_chimes_1 14.4 13 .8; icicles_2 3.4 13 .6; bath_sign 15.5 18 1
''')

# Haru's kiln: rooms one above the other inside the hill. She lights the lowest hearth, and the fire climbs through every door that is open.
room('climbing_kiln', 3, 'quiet', '''
########################################
########################################
########################################
###############################........#
##########################....#........#
##########################....#........#
##########################....#........#
##########################....#........#
###################......#....B........#
###################......#....B........#
###################......k.L..B..P...D.#
###################.....################
############......#.....################
############......#...##################
############......k.L.##################
############.....######1################
#c.........#.....#######################
#cc........#...#########################
#g.........k.L.#########################
#.........##g###########################
#.........##1###########################
#.......################################
#.DP.L..################################
########################################
########################################
''', '''
kiln_wood 8.9 21 .6; wall_hands 3.4 19.9 .8
red_stalactite_1 3.6 16 .8; red_stalactite_2 8.4 16 .8; dry_grass_1 1.4 23 .7; spinifex 8.4 21 .6
red_stalactite_2 13.4 12 .7; hang_gourds 12.8 12 .8; red_stalactite_1 20.4 8 .7; hang_gourds 22.4 8 .7; red_stalactite_2 27.6 4 .7; hang_gourds 26.4 4 .8
red_stalactite_1 32 3 .8; red_stalactite_2 36.6 3 .8; hang_gourds 34.6 3 .9; woven_baskets 32 11 .8
''')

# Tovo's cave: the sea breathes in and out of it. At low water she can walk through at the bottom, and at high water it lifts her up to the shrine.
# How high the water stands is in Tide.swift.
room('tide_cave', 4, 'quiet', '''
########################################
########################################
########################################
########################################
#................##############........#
#................#######...............#
#................#######...............#
#................#######...............#
#.D..P...........#######...............#
#########........#######........P.L..D.#
############.....#######.......#########
#########........#######.......#########
#########........#######.......#########
#########........#######.......#########
#########........#######.......#########
#########........#######.......cg#######
#########........#######.......#########
#######5c........#######.......#########
#########.....##########.......#########
#########........#######.......#########
#########........#######.....###########
#########........###.###.......#########
###########......###.###.......#########
#########......................#########
#########......................#########
#########......................#########
########################################
########################################
''', '''
wall_porthole 6.8 6.4 .8; driftwood 7 9 .7; sea_stalactite_1 3.8 4 .7; hang_buoy_bell 11.6 4 .9; sea_stalactite_2 14.6 4 .9; wall_starfish 16.2 9 .7; wall_mussels 9.6 17.4 .8; lobster_pot 10 10 .6; shells 10.8 10.02 .6
kelp_1 13.4 26 1; kelp_2 15.4 26 1; coral_1 11.8 26 .8; sea_fan 16.3 26 .7; anemone 14.4 26 .7; barnacle_barrel 9.8 22 .6; pool_rocks 18.6 26 .7; crab 21.6 26 .7; shells 22.6 26.02 .7
kelp_3 25 26 1; coral_2 28.8 26 .9; kelp_1 27.4 26 .8; sponge 30.2 26 .7; amphora_fallen 26.2 26 .7; wall_starfish 24.8 14 .8; wall_mussels 30.2 13 .8; sea_stalactite_1 26 5 .9; sea_stalactite_2 29.4 5 .7; wall_porthole 25.2 8 .7
hang_bunting_shells 34.4 4 1; glass_floats 32.4 10 .7; ship_lantern 38 7 .8; cat_mosaic 31.4 8 .6
''')

# Midori's garden: daylight falls in at the top, and mirrors carry it down through four courts. Each seed that wakes pushes open the way to the next.
room('walled_garden', 2, 'quiet', r'''
######################################
#...................U..#..##.........#
#......................#..##.........#
#......................#..##.........#
#.........................##.........#
#.D..P..\.........../.....cc...6.....#
########=##########################xx#
########.##########################..#
#..........####.......7..............#
#..........####......................#
#..........####......................#
#..........####......................#
#..........####......................#
#....P../..cccc.......\..............#
#yy###################=###############
#..###################.###############
#...............##.........####..8...#
#...............##.........####......#
#...............##.........####......#
#...............##.........####......#
#...........\...cc..../....cccc..\...#
############=######################zz#
############.######################..#
#....................................#
#....................................#
#....................................#
#....................................#
#....................................#
#....................................#
#.........../..........9......P..D...#
######################################
''', '''
tile_arch 2.6 6 .8; stele 5.5 6 .9; olive_trunk 14.6 6 .8; hang_star_string 11 1 .9; hang_mint 16.8 1 .8; hang_dyed_wool 28.6 1 .8; tomb_jar_1 17.4 6 .7; cactus 24.6 6 .7; prickly_pear 29.2 6 .7; column_broken 33.4 6 .7
column 2.6 14 .8; stele 5.5 14 .9; tomb_jar_2 7.2 14 .6; date_basket 9.6 14 .7; hang_mint 3.4 8 .8; hang_star_string 18 8 .9; hang_dyed_wool 27.4 8 .8; cactus 16.6 14 .7; rug 27.6 14 .8; column_drum 30.6 14 .8; tomb_jar_3 25.2 14 .7
column 5 21 .8; prickly_pear 8.6 21 .8; hang_star_string 8 16 .9; hang_mint 25 16 .8; tomb_jar_1 19.4 21 .7; column_broken 14.4 21 .7; date_basket 24.8 21 .7; cactus 31.6 21 .6
stele 30.5 30 .9; column 3.4 30 1; column 16.8 30 1; tile_arch 33.5 30 .9; cactus 7 30 .9; prickly_pear 14.6 30 .9; column_broken 27.6 30 .8; hang_star_string 6 23 1; hang_dyed_wool 14.6 23 1; hang_star_string 31 23 1; hang_mint 27.6 23 .9; tomb_jar_2 1.6 30 .7
''')

# Below the pagoda: three halls that sing. Whoever rings the bells of a hall in the same order opens the floor to the next.
room('bell_hall', 1, 'quiet', '''
######################################
#.....................################
#.....................################
#......i....j....l....################
#.....................################
#.D..P........A.......################
###################uu#################
#########............................#
#########............................#
#########................l...........#
#########............................#
#########......j...i............m....#
#########...............#####........#
#########.P.....A......#######.......#
############vv########################
#....................................#
#....................................#
#....................................#
#....................................#
#....................................#
#............l.........o.............#
#....................................#
#....................................#
#.....j......##...i...###......m.....#
#...........####.....#####...........#
#...P...A..######...#######........D.#
######################################
''', '''
song_painting_1 5.1 5.1; song_painting_2 11.6 13.6; song_painting_3 4.1 25.25
icicles_1 3.4 1 .9; icicles_3 9 1 .8; icicles_2 14.4 1 .9; hang_ice_chimes_1 19.6 1 .8; snow_bank_1 8.6 6 .7; snow_lantern 21.9 6 .65; ice_shards_1 1.7 6 .6
icicles_2 12.4 7 .9; hang_ice_curtain 22 7 .8; icicles_1 31.6 7 .9; hang_ice_chimes_2 28.6 7 .8; snow_lantern 14.9 14 .7; ice_shards_2 22.4 14 .7; snow_bank_2 33.4 14 .7; ice_flowers 35.4 14 .6
icicles_1 5 15 1; hang_ice_curtain 10 15 .9; icicles_3 17.6 15 1; hang_ice_chimes_1 27 15 .9; icicles_2 33.6 15 1; frozen_fall 36 26 .9; ice_shards_3 2.2 26 .8; snow_lantern 10 26 .8; snow_lantern 29 26 .8; ice_flowers 18.6 26 .6; snow_bank_1 6 26 .8
''')

# Behind the last door in the hall of the great bowl, which opens only when Finn says so: three rooms, each smaller than the one before.
room('finns_doors', 0, 'quiet', '''
######################################
#............#########################
#............#########################
#............#.........###############
#............#.........###############
#............#.........#.......#######
#............X.........#.......#######
#............X.........Y.......#....##
#.D..........X..P......Y.......Z..*.##
######################################
######################################
''', '''
old_root_1 3.4 1 .8; root_hair_2 8.6 1 .8; lantern_hung 6.2 1 .8; moss_hanging 11.4 1 .7; mushroom_glow 11.6 9 .6; fern_1 1.4 9 .7; moss_1 7 9.03 .7
root_hair_3 15.6 3 .7; lantern_hung 21 3 .7; mushroom_2 22.2 9 .6
root_hair_1 26 5 .6; mushroom_glow 30.2 9 .5; moss_2 27.4 9.03 .6
''')

if __name__ == '__main__': write(rooms.ROOMS[START:], PLACES)
