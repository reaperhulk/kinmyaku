"""Layer 3: Jordan, Egypt and Morocco. Pouring sand, and the grapple line."""
from rooms import room

# The way in is not through the door.
room('treasury', 2, 'landmark', '''
????tttttt????
??tt......tt??
?t..........t?
t............t
t............t
t............t
d............d
d............d
d..tttttttt..d
t..tttttttt..t
t..t..*...s..t
tttttttttttttt
''', '''
treasury 7 8.02 1.15; column 3.6 8 .7; column 10.4 8 .7; brass_lamp_1 3 2 .9; brass_lamp_2 11 2 .9; column_drum 1.6 11 .8
sand_pile_1 1.8 11.02 .8
torches 2.4 9.2 .9; torches 11.6 9.2 .9; tomb_jar_1 8 11 .7; tomb_jar_3 8.7 11 .7; brass_lamp_3 5 10 .5; scarab 7.4 11 .7
''', stamp='jordan')

# Let the sand out before going in.
room('painted_tomb', 2, 'landmark', '''
###############
d....#::::::###
d....#::::::###
###..#::::::###
###..c::::::.*#
d....##########
d....##########
d....##########
###############
''', '''
tomb_picture 1.9 7.8 .7; tomb_jar_1 1.2 8 .7; tomb_jar_2 2 8 .8; torches 4.6 6.4 .8; obelisk 1.6 3 .7; scarab 3.4 8 .8
brass_lamp_2 1.4 5 .6; brass_lamp_3 3.6 1 .8; cat_statue 2.7 3 .6
''', stamp='egypt')

# Lamps, tiles and mint tea, and a balcony for whoever can throw a line.
room('riad', 2, 'landmark', '''
#############
#...........#
#..*........#
######.######
#...........#
#...........#
#...........#
#...........#
#...........#
d...........d
d...........d
#############
''', '''
brass_lamp_3 4 1 .7; brass_lamp_1 9 1 .7; teapot 8.4 3 .8; tagine 9.8 3 .8; rug 11.4 1.2 .8
tile_arch 3 11 1.05; tile_arch 10 11 1.05; brass_lamp_1 2.6 4; brass_lamp_2 4.6 4 .9; brass_lamp_3 8.4 4 1.1; brass_lamp_1 10.6 4 .9
awning 6.5 8.6; teapot 6 11 .9; tagine 7.1 11 .9; fennecs 8.6 11 .8
''', needs=['grapple'], stamp='morocco')

# A dry well. The line that was left here still holds.
room('dry_well', 2, 'tool', '''
############
#gg.......2#
#32.......3#
#####..#####
#..........#
#..........#
#..........#
#..........#
d..........d
d..*.......d
############
''', '''
brass_lamp_2 2.6 4 .9; brass_lamp_1 9 4 .9; sand_fall 10.2 4 1; sand_pile_2 9.8 10.02 .8; column_broken 1.8 10 .8; column 7.4 10 .9
column_drum 8.4 10 .8; torches 5.4 8.4
tomb_jar_2 4.8 10 .8; lizard 6.4 10 .7; brass_lamp_3 4 1 .7
''', tool='grapple')

# Water, shade, and somebody who has made friends with the statue.
room('oasis', 2, 'quiet', '''
???tttttttt???
??t........tt?
?t...........t
d............d
d.........e..d
tt......tttttt
?t~~~~~~t?????
??t~~~~tt?????
??tttttt??????
''', '''
palm 1.2 5 .8; palm 8.6 5 .9; camels 12.2 5 .75 flip; cat_statue 9.8 5 .7; brass_lamp_1 6.4 1 .9; brass_lamp_3 10.4 1.2 .8
scarab 11 5 .7
''')

# From hold to hold, over a long way down.
room('lantern_swing', 2, 'challenge', '''
##################
#................#
d................#
d...............*#
###.........######
###..............#
###..............#
###..............#
d................#
d................#
##################
''', '''
brass_lamp_1 5 1 .9; brass_lamp_2 8.6 1 .9; brass_lamp_1 12 1 .9; brass_lamp_3 15.4 1 .9; rug 14 1.2 .8; tomb_jar_3 15 4 .7
sand_pile_2 6 10.03; column_broken 9 10 .9; column_drum 10.6 10 .9; sand_pile_1 13 10.03; fennecs 14.8 10; torches 4 7.4
mummy_case 16.4 10 .8
''', needs=['grapple'])

# Tiles that only sunlight opens, and a mirror brings the sun.
room('sun_gallery', 2, 'puzzle', '''
##############
d...#...S...g#
d...#...S..*g#
###.#...SSSS##
###.#.......##
d...#.......##
d...........##
d...........##
##############
''', '''
obelisk 1.6 3 .7; brass_lamp_2 5.8 1 .8; brass_lamp_1 9.6 1 .7; sphinx 8.8 8 .9; torches 2.4 6.4 .9; column 6 8 .9; column 11 8 .9
scarab 4 8 .8; tomb_jar_2 1.4 8 .8
''', needs=['mirrorLamp'])
