"""Layer 5: Ireland, Scotland, Rapa Nui, Chile and Italy. Caves the sea has got into."""
from rooms import room

# Stepping stones for a giant. The highest one is hollow.
room('causeway', 4, 'landmark', '''
????tttttttt???
??tt........t??
?t...........t?
t........ttttt?
d........tt*.tt
d........tttstt
d.....ttt....tt
tttt.ttt......d
???ttt........d
????ttttttttttt
''', '''
causeway_2 7.4 6 .6; causeway_1 10.2 3 .7; round_tower 1.4 7 1; harp 2.9 7 .7; sheeps 12 3 .6 flip; ship_lantern 4 1.2 .9
ship_lantern 8 1.1 .8; ship_lantern 9.4 6 .7; spiral_stone 10.6 9 .8; causeway_1 13 9 .6
''', stamp='ireland')

# Something in the loch would like to be left alone.
room('loch', 4, 'landmark', '''
????tttttttt????
??tt........tt??
?t............t?
d..............d
d..............d
ttt..........ttt
??t~~~~~~~~~~t??
??t~~~~~~~~~~t??
??tt~~~~~~~~tt??
???tt~~~*~~tt???
????tttttttt????
''', '''
castle 13.6 5 .8; cow 1.7 5 .75; ship_lantern 5 1.1 .9; ship_lantern 10.4 1.1 .9; loch_monster 8 6.6 .9; kelp_2 5.6 10 .9
kelp_3 10 10 .9; fish_1 6 8 .8; fish_2 9.6 7.8 .7; bottle 7.4 10 .7; sea_stalactite_1 7.6 1 .7
''', stamp='scotland')

# They stand with their backs to the sea. One of them stands on a door.
room('moai_row', 4, 'landmark', '''
????tttttttt???
??tt........tt?
?t...........t?
d.............d
d.............d
d.............d
tttttttttttsttt
?????????t..t??
?????????t.*t??
?????????tttt??
''', '''
stone_platform 5 6 1.25; moai_plain 3.4 5.7 .8; moai 5 5.7 .9; moai_plain 6.6 5.7 .8; moai_plain 8.6 6 .8; moai_buried 11.6 6.04 .9
ship_lantern 4 1.1 .8; ship_lantern 9.6 1.1 .8; sea_stalactite_2 6.6 1 .8; causeway_1 1 6 .5; crabs 10 6 .7
''', stamp='rapaNui')

# Houses on legs, painted in every colour there was.
room('stilt_houses', 4, 'landmark', '''
???ttttttttt???
??t.........tt?
?t............t
d.............d
d.............d
tt..........ttt
?t~~~~~~~~~~t??
?t~~~~~~~ttttt?
?tttt~~~tt.*.t?
????t~~~~~tttt?
????tttttttttt?
''', '''
stilt_house_1 3.6 7.6 .95; stilt_house_2 6.2 7.6 .95; stilt_house_3 8.8 7.2 .9; guanacos 12.6 5 .75 flip; copihue_vine 4 1 .8
copihue_vine 9.6 1.1 .7; ship_lantern 6.4 1 .9; ship_lantern 11.4 8 .5; crabs 7 10 .7; kelp_1 5.6 10 .8; fish_1 6.6 8.8 .7
shells 12.3 9 .5
''', stamp='chile')

# The villa sank with its lamps lit. It is a long swim to the last room.
room('sunken_villa', 4, 'landmark', '''
################
d..............d
d..............d
##~~~###########
#~~~~~~~~~~~~~~#
#~~~~~~~~~~~~~~#
############~~~#
#~~~~~~~~~~~~~~#
#~~~~~~~~~~~~~~#
#~~~############
#~~~~~~~~~~~~~~#
#~~~~~~~~~~~~~*#
#~~~~~~~~~~~~55#
################
''', '''
amphora 7 3 .8; amphora 7.6 3 .6; lemon_branch 9 1 .9; ship_lantern 5 1 .6; ship_lantern 12 1 .8
sea_column 6 6 .9; sea_column 10 6 .9; ship_lantern 8 4.02 .7; fish_1 5 5 .7; cat_mosaic 7.4 9 .8; sea_column 5 9 .9
sea_column 10 9 .9; ship_lantern 12.4 7.02 .7; turtle 11.4 8.2 .7
sea_column 5.4 13; sea_column_broken 8 13; amphora 10 13 .9; ship_lantern 6.8 10.02 .7; ship_lantern 12 10.02 .7; coral_1 3 13 .8
anemone 11.6 13 .7; seahorse 9.2 11.4 .7
''', needs=['divingBell'], stamp='italy')

# It was lowered down from somewhere, and nobody pulled it up again.
room('bell_chamber', 4, 'tool', '''
???ttttttt???
??t.......t??
?t.........t?
d...........d
d...........d
d......*..e.d
tt...tttttttt
?t~~~t???????
?t~~5t???????
?ttttt???????
''', '''
diving_bell 5.4 1 1.15; ship_lantern 3 1.2 .8; ship_lantern 9.4 1.2 .8; anchor 10 6 .8; fishing_net 8 1 .8; bottle 11.4 6 .7
kelp_1 2.4 9 .8; fish_2 3.4 7.8 .6
''', tool='divingBell')

# The light at the bottom of the sea, and who keeps it.
room('lighthouse', 4, 'quiet', '''
????ttttttt???
??tt.......t??
?t..........t?
t...........t?
t...........t?
t.......e...tt
d....ttttt...d
d....ttttt...d
tttttttttttttt
''', '''
lighthouses 6.4 6 1.35; fishing_boat 2.7 8.05 .8; anchor 11.4 8 .8; fishing_net 3.4 1.6 .8; ship_lantern 2.6 2 .7
ship_lantern 10.4 1.2 .7; crabs 12.4 8 .7; shells 4.4 8 .6
''')

# Hold your breath from one pocket of air to the next.
room('kelp_passage', 4, 'challenge', '''
#############
d...###...###
d...###~~~###
#~~####~~~#~#
#~~~~~~~~~~~#
#~~~~~~~~~~~#
#########~~~#
##.....##~~~#
#5*....##~~~#
#5g#~~~~~~~~#
####~~~~~~~~#
#############
''', '''
kelp_2 4 6 .9; kelp_1 6.4 6; kelp_3 8.4 6 .7; ship_lantern 2 1 .7; ship_lantern 8.5 1 .5; ship_lantern 4.6 7 .7; jellyfish 5.4 4.2 .5; fish_1 7.6 4.8 .7
fish_3 10.6 7.6 .7; coral_1 5.6 11 .8; sea_fan 8 11 .8; anemone 6.8 11 .7; shells 4.6 11 .7
''')
