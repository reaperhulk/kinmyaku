"""Layer 1: Japan. Digging, wall jumps and falling rock, and two places to come back to."""
from rooms import room

# The foxes look at the soft earth in the shrine's base.
room('fox_shrine', 0, 'landmark', '''
????ssssssss????
??ss........ss??
?s............s?
d..............d
d....tttttt....d
tt...tttttt...tt
?t...s.*..t...t?
?tttttttttttttt?
''', '''
root_arch 8 3.4 1.2; old_root_1 3.4 1.05 .9; old_root_2 12.8 1.05 .9; root_hair_2 6.4 1.05 .8; lantern_hung 5 1.0 .9
lantern_hung 11 1.0 .9
little_shrine 8.2 4; fox_statue 6 4 .8; fox_statue 9.9 4 .8; stone_lantern 3 7.02 .9; stone_lantern 12 7.02 .9
fern_1 1.4 5.02 .7; fern_2 14.6 5.02 .7; moss_1 5.6 4.02 .7; mushroom_glow 11.2 7 .7; firefly 4 3; firefly 7.4 2.4; firefly 12.4 3.4
moth 10.6 2.6 .7
''', stamp='japan')

# Dig the earth from under the rock, and step aside.
room('sleeping_boulder', 0, 'puzzle', '''
###########
#g.......1#
#g.*...O###
#######c###
d.........d
d.........d
###########
''', '''
old_pick 5.4 3 .8; crack_2 7.5 3.5 .8; lantern_lost_hung 2 4 .8; crate 9 6 .8; mushroom_2 4.4 6 .7; moss_hanging 5.6 4
pot_jar 4.7 3 .8; daruma 6.3 3 .7
lantern_hung 4 4 .7; stone_lantern 2.6 3 .6
''')

# Lost lanterns light the way up and down between the roots.
room('lantern_stair', 0, 'challenge', '''
???ddd???
#s.....s#
#.......#
#....ttt#
#g......#
#c......#
#tt.....#
#.......#
#.....tt#
#.......2
#tt.....c
#......*#
d....tt##
d.......#
#########
''', '''
lantern_lost_hung 6.4 1 .9; root_1 1.3 1 .8; lantern_lost_hung 6.4 4 .9; lantern_hung 2.4 7 .9; mushroom_shelf 1 5.2 .7
lantern_hung 6 9 .8
fern_1 3 14 .7; lantern_lost 4.4 14 .9; pot_broken 6.6 14 .7; moss_2 1.9 6.03 .6; moss_1 6.4 8.03 .6; firefly 4 5; firefly 5 10
firefly 3 12
''')

# A miner's corner, with a cat in the cart if it is that sort of day.
room('miners_corner', 0, 'quiet', '''
??ttttttttt??
?t.........t?
d...........d
d....e......d
ttttttttttttt
''', '''
timber_frame 2.6 4 .95; timber_frame 10.4 4 .95; rail 4 4; rail 5 4; rail 6 4; rail 7 4; cart_wheel 5.15 3.86; cart_wheel 5.85 3.86
cart 5.5 3.78
lantern_hung 4 1 .9; lantern_hung 8.4 1 .8; crate 8.3 4 .8; daruma 8.3 3.56 .55; old_pick 7.4 4 .9; pot_mended 9.2 4 .7
moss_hanging 6.2 1; mole 11.4 4.05 .6; mole_mound 11.4 4.02 .7
''')

# High up in the roots hangs a kite. Spring boots reach it.
room('lost_kite', 0, 'puzzle', '''
###########
#g.......g#
#1......e*#
#####.#####
#.........#
#.........#
d.........d
d.........d
###########
''', '''
lost_kite 6.6 1.3 .8; root_3 2.6 1 .7; lantern_lost 3 3 .8; fern_2 7.2 3.02 .6; moss_hanging 3.4 4; moss_hanging 7.4 4
root_hair_2 1.8 4 .8; lantern_hung 8.6 4 .9
mushroom_1 2.4 8 .7; fern_1 8 8.02 .8; moss_1 5 8.03 .8; crate 3.8 8 .7; firefly 5.5 5.4; firefly 4.4 2.2
''', needs=['springBoots'])

# Moths, a waterfall and glowing mushrooms. Nothing to do but sit.
room('moth_garden', 0, 'quiet', '''
???sssssss????
??s.......ss??
?s..........s?
d............d
d............d
ss.........sss
?s....e..sss??
??tttttttt????
''', '''
waterfall 3.4 1 .8; waterfall_foam 3.4 7 .8; old_root_1 11 2.05 .9; root_hair_3 7.4 1.1 .9; lantern_hung 8.6 1 .8; lantern_hung 4.7 1 .7
mushroom_glow 5 7; mushroom_glow 7.8 7 .8; mushroom_glow 10.4 5 .8; mushroom_1 8.7 7 .8; mushroom_2 12.2 5 .7; fern_1 2.6 7.02 .7
fern_2 9.4 6.02 .7; moss_2 11.4 5.03 .7
moth 5.4 3.2 .9; moth 7.4 3.6 .7; moth 10 2.8 .8; firefly 3 3.4; firefly 6 2.2; firefly 8.6 4.4; firefly 11 3.8; firefly 6.6 5
''')

# Behind soft earth, small and easy to miss.
room('hollow_cedar', 0, 'secret', '''
??tttt??
?t....t?
t.....gt
%....1gt
tttttttt
''', '''
root_hair_1 2.6 1.1 .8; mushroom_glow 2.1 4 .8; pot_mended 3.2 4 .7; pot_tall 4 4 .7; mushroom_shelf 1 2.6 .6; firefly 3.4 2.4
''')

# The far shelf is out of reach until there is a line to throw.
room('rope_well', 0, 'puzzle', '''
###########
#g.......3#
#3..*....g#
#####.#####
#.........#
#.........#
#.........#
#.........#
d.........d
d.........d
###########
''', '''
root_3 7.4 1 .7; lantern_lost_hung 2.6 1 .7; fox_statue 6.8 3 .7 flip; stone_lantern 2.7 3 .7; moss_hanging 3.4 4; root_hair_3 7 4.1
root_1 2 4 .9; lantern_hung 8.4 4 .9
fern_1 2 10.02 .8; mushroom_1 3.4 10 .8; moss_2 5.4 10.03; crate 7.4 10 .8; pot_broken 8.6 10 .7; ladder 6.4 10 .8; firefly 5.6 7
firefly 3.6 6
''', needs=['grapple'])
