# Journal

the Hack Club Fallen journals for this project, copied here so they live in the repo. newest first. text is as written, images are resized to fit (the originals were up to 9MB each). the hours are what i logged on Fallen, see the [time log](time-log.md) for the per-day totals.

## 2026-12-04: 0.08h

so, i really dont have much time to do stuff today, so it was just starting 30 prints:

last night 2 chassis printed, and this moring-noon some switches printed 

(sitting on top and on the plate respectively)

![](media/journal/360fbf79ac63.webp)

then i sliced and started this (it might not be done when i get back from my small trip XD)

![](media/journal/2a8a083dc494.webp)

uber small file 

![](media/journal/9934b68a8e5c.webp)

## 2026-12-03: 4.58h

ok so today was basicaly the same as yesterday, a little faster cuz i had done it before tho

started with the switches (little bit of scraping and sanding)

![](media/journal/19c00ca813e8.webp)

then the magnets in them

![](media/journal/935a3ebc8cda.webp)

then all the switches were done

![](media/journal/1489b2a85522.webp)

then i sanded all the keycaps 

![](media/journal/111b8c1e4d44.webp)

and removed support, then put the levitator magnets in them... one upside down

it would not come out and i didnt think i had an extra keycap so i tried to shatar the magnet with a puncher thingy...

and well... the magnet came out 

![](media/journal/bae967bd1530.webp)

luckily i did actually have another keycap, i just didnt realize it >w<

and after like 3 hours of work, tile number 2 is finished \^w^/

![](media/journal/3e949ccb3131.webp)

i had to setup key-maps and stuff, but eventually i got to this

![](media/journal/af55722fa7f5.webp)

(color indicates key type)

i had to find the source of the pwm whine that started tho, turns out i wasn't using the hardware brightness on the leds, and the pwm of the leds caused the buck converter to whine, after using hardware brightness it was good tho

(btw this is the first devlog i have typed with this keyboard)

## 2026-12-02: 3.75h

okie, so i have all the parts printed to assemble 1 whole tile, so ima do that

the keycaps are gonna be fun. i dont really like the texture of the layerlines so i usualy sand them, 1 down 29 to go:

![](media/journal/a89c9afd74a7.webp)

not much else to say for that

i sanded them all and de supported them

![](media/journal/c76cddf49964.webp)

now for the switches

it seems that when i printed 30 of them at the same time the fan never turned on (it did before because of minimum layer time) so the overhangs sagged a bit

![](media/journal/1001f959926c.webp)

this made it so i had to manually shave down every single switch by hand, or reprint them... i am impatient so i manually shaved every one down.

that took a while but its done now ^w^

![](media/journal/c7b1483ff2a3.webp)

huh, i forgot to take any pictures of inserting all the magnets (aka the finger/fingernail obliterater 9000™) but here is them all in the chassis:

![](media/journal/d2436f2106d0.webp)

then i put all the levitator magnets into the keycaps

![](media/journal/155b39ffabdc.webp)

and then the last step, putting on the keycaps (which was surprisingly very dihficult)

![](media/journal/ea42bf0e3879.webp)

and it looks SOO GOOOD!!!! >w<

![](media/journal/50d14f87d5b3.gif)

now i just gotta do that 4... more... times... 

my fingers hurt...

## 2026-12-01: 4.37h

notes for v0.0.2 of all of the parts:

chassis/insert: inset it, make the undercut for the switch smaller

the new magnets arrived today \^w^/

![](media/journal/766804f09810.webp)

i tested out the new chassis i printed out and the 'new' insert, turns out it was not in fact new, and still had the old settings ( ¬_ლ) (it still sticks out and isnt flush)

![](media/journal/88ad6aa668fe.webp)

but i am just gonna deal as my time is running short >~<

the first 2 fully populated chassis (in inserts) work

![](media/journal/43a59879d132.webp)

and the 'special' switches are work (the ones with cutouts because of components)

(forgot to take picture)

i started printing a backplate, but it didnt stick

![](media/journal/0e423322e273.webp)

so i started it again with adhesive on the plate this time and it worked

![](media/journal/966607caddc7.webp)

and the fancy reflective effect looks so good >w<

![](media/journal/48359aaf16e9.gif)

 

i also sliced up a bunch of files to print

## 2026-11-30: 2h

okie, so last night 30 switches printed, and while i was at school today 30 keycaps printed.

why so many? idk im just a girl™

![](media/journal/4ca926076614.webp)

i obliterated my fingers inserting the magnets into 15 switch stems and sheaths (debated about counting time painting my nails so they would be strong enough to insert the magnets, but i need to finish this project soon (╥﹏╥)) 

![](media/journal/bcbc94eea5b3.webp)

i put them all (half) in the chassis and on a pcb

![](media/journal/88df3ac4b68c.webp)

and just as i suspected they collided with components on the board, so i had to physically alter them to make it fit

![](media/journal/ce7e1ee7adeb.webp)![](media/journal/32084b81ff0a.webp)

but hey, even after the modification, it works (ﾉ◕ヮ◕)ﾉ*:･ﾟ✧

but i desided i should generate the alterations instead of doing it 5 times, so i got all the switches to render in the chassis in openscad:

(upside down >w<)

![](media/journal/ca98b3626a4d.webp)

(that better ^w^)

![](media/journal/40044705dbbf.webp)

i then measured where it was 'clipping' the components and made a script to make cuts in some sheaths for the spisific keys.

and also the stems were just barely graseing the pogopin housing so i made jut out less

![](media/journal/9399e47f0a99.webp)![](media/journal/df177c72dc89.webp)

and i made a long overdue centralized script that generates all of the stl's for the project all at once (big time saver)

![](media/journal/37223dc49d7e.webp)

UwU

## 2026-11-29: 1.5h

ok today i am gonna get the 'levitator' magnet built into the keycap

kinda like this

![](media/journal/301b3e0f23c4.webp)

 

lol 'tacked on there' would describe it well

![](media/journal/2e946d5a147d.webp)

thats better:

![](media/journal/06f2b6c38a05.webp)

turns out there are like a million triangles (makes painting support hard)

![](media/journal/a0a03f0fa288.webp)

so i fixed that

![](media/journal/f7c0c4a25b95.webp)

now the print:

![](media/journal/0905b434987f.webp)

they work ^w^ (at least the magnet fits)

![](media/journal/c72f17dc1d2a.webp)

i accidentally mixed the 'good' switches in with my container of bad ones so i need to print some new ones

and this is why you clean the bed (at least 1 still works)

![](media/journal/e4006b81fa2e.webp)

now i am gonna print 30 switches at the same time, what could possibly go wrong?

![](media/journal/235aba187ea9.webp)

i eepy, so ima go eep (may or may not be a lie, cuz terra)

## 2026-11-28: 4.72h

okie so today my goal was to print all the new swithches

i printed a batch of 15 overnight (pic taken after i stole some)

![](media/journal/792794da67e6.webp)

but they like weren't _smooth_ , even at a tolerance of 0.06mm when 0.03mm worked (better) on the bigger stem/magnet ones.

i printed some 0.08mm to see if that helped

![](media/journal/af43210e0726.webp)![](media/journal/6286ce993229.webp)

it didnt really

after a like hour or to of digging i _FINALLY_ found it, when the stem diameter got smaller, the main 'cutout' on the sheath got smaller too, but faster than the floor, so it made this weird 'staircase' effect:

![](media/journal/961987a5dbf7.webp)

(normal one for refrence):

![](media/journal/c2e2ccb76770.webp)

it was at this point my computer decided it hated me, i have no idea why, i only had 38 active workspaces on 3 monitors, like its not even that many ヽ(._.)ﾉ (and only using 55 of 64GiB of ram and 31 of 32 GiB of swap)(oh, and a 60 (docker) container homelab running in the background)

![](media/journal/e51a652b956e.webp)

eventually i closed enough stuff so that i was getting more than 16fps on my desktop and i edited the generator to get this:

![](media/journal/c537613603b3.webp)

i printed a test print, and it worked!! (0.03mm tolerance)

## 2026-11-27: 0.17h

another fragmented journal, didnt really _think_ about this at all today just prints and stuff

printed chassis

and some keycaps

and about to do more switches

![](media/journal/9c59a7ef0be4.webp)

i ofc did some test fitting, but didnt have time for much more (and forgot to take pictures and i dont have my phone rn... so oh well)

## 2026-11-26: 1.2h

(this log/journal is _VERY_ fragmented(over the course of ~14h), i basically counted time like hackatime does, 2 min for every heartbeat (picture) i took (not all uploaded)(36 pictures to be exact))

so i started by testing out the chassis i printed overnight.. there was a bug causing the switches to not fit, i thought it was just cuz the stem was bigger than the sheath (spoiler, not really the problem, but a little bit)

![](media/journal/b96b454a7b20.webp)

the part in front of the magnet wasn't getting removed in the 'under cut' so i thought it was just hitting there

![](media/journal/e80b460f4034.webp)

so i fixed that and started a new print, then stopped it cuz i realized i could speed it way up with slicer settings, and i started another one.

i then started messing with the keycaps, trying to get them smoother, cuz the 'clear' filament made the imperfections way more noticeable 

![](media/journal/83bbc03436eb.webp)

i tried sand paper, and that worked a little, but too much to do for a lot of keycaps

![](media/journal/e6d0d4a8b74f.webp)

so i got my dremel and this sorta rounded like 'scotch bright' ah head for it

![](media/journal/1133015e3a8f.webp)

honestly, it looks slightly worse now, but it _feels_ nicer ʅ(｡◔‸◔｡)ʃ

![](media/journal/2439bd486c37.webp)

 

then i realized it wasn't just the under cut, the whole hole was just too small, so i stopped it again

![](media/journal/4ca9d0b0beb6.webp)

and started a new one, this time only a a partial chassis 

and it finished:

![](media/journal/344eb6b2f1c3.webp)

this time it worked

![](media/journal/62a86f52d200.webp)

and so i am soon going to start a full print over night

i also worked on the bottom plate art a little (no idea when that slots in)

![](media/journal/698bb6dac513.webp)

## 2026-11-25: 3h

okie so the screws and new petg filament arrived today

it looks like the bottom plate is going to be 1mm thick purely due to the screw head height

![](media/journal/fc6290d5e5dc.webp)

i am testing out some switches using the 3x1mm N52 magnets because i need the magnet to not stick out too far and hit on the pogo-pin housing like it is on the one below (14:58)

![](media/journal/e752f1d075ab.webp)![](media/journal/276984f386e2.webp)

 

i am thinking about the bottom plate now that i have screws, and rubber feet: 

![](media/journal/f7f5c1d6bfa1.webp)

i have these pretty good ones from my last keyboard, and there is enough for all my tiles.... -1 foot. but honestly it is to much to bother with rn so i an just gonna deal

working on the bottom art

![](media/journal/915a1d57a2bd.webp)

i found the original script i used for generating it, modified it, very smooth

![](media/journal/767547036c88.webp)

first new switches tolerances were to low, and there was a bug in riskable's scad that i had to fix (like 5 actually, wasn't designed to 'go' so small ig)

 

new switch has a actuation of like 80g (really really heavy) so i need to fix that

![](media/journal/53a959b8e425.webp)

so i think i found one of the reasons that the tolerance is worse:

![](media/journal/e51b59d4d7e7.webp)

that little white section in the notch, that's not suppose to be there, tis another bug

 

well, the new one has a actuation of like 45g, wich is close enough i my book for the ~35g i was aiming for

 

okie now that i have another switch i like i am gonna print new chassis, _yay_ another 10(15) hour print 

![](media/journal/f0abbe62e16b.webp)

(if you couldn't tell this was like a 2 hour session and then a million 2-5 min sessions; also why the writing is so fragmented)

## 2026-11-24: 5.17h

you just got to love those 13h prints, start it when you go to eep, not done when you wake up, makes for a great way to keep your room warm tho :p

![](media/journal/a2517b26beb0.webp)

(wow i am still eepy (8:22))

i swear every time i look at the print ETA it goes up

i have the inserts ready

![](media/journal/94c9632b6b3d.webp)

BWOOOO originaly it was suppose to end at 7:00, but now it says its going to end at 11:02 (in 10 min)

so i think i have a structural issue with my magnet inserts, 72D is not in fact stiff enough, it flexes too much out of the slots (11:22)

![](media/journal/08397bdedd62.webp)

ima reprint the inserts in petg to see if it is better (and with lower tolerance)(11:32)

pro tip: if you are printing something with a first layer of 0.05mm, make sure the bed is cleaned and adhesived properly, and when the print is done, wait for the bed to cool (totaly dont know from experience)(12:34)

unrelated note, for some odd reason my print failed, _no idea_ why tho (ᵕ—ᴗ—)

![](media/journal/5fbfe91389c3.webp)

I am now very _patiently_ waiting for the bed to cool (waiving it around in the air to cool faster)(12:47)(insert metal sheet sound here)

pro tip: if you are printing something with a first layer of 0.08mm, make sure the bed is cleaned and adhesived properly, and when the print is done, wait for the bed to cool (totaly dont know from experience)(13:02)

IM TIRED OF THESE STUPID INSERTS (╯°□°)╯︵ ʇɹǝsuᴉ (13:26)

ngl probably gonna call it a day for this.

oh i did firmware in the gaps too:

keypress send on frame

sync that frame to the usb polling

auto orientation of the layout based on usb port position

## 2026-11-23: 12.2h

so last night i was printing the new chassis design on my printer, and i thought "why not, why shouldn't i turn on the filament dryer" i didn't think it would do anything cuz the filament in it was basically brand new, but it actually helped quite a bit (8:11)

THE SWITCHES ACTUALLY FIT NOW!!! (ﾉ◕ヮ◕)ﾉ*:･ﾟ✧

and i can like _**PRESS**_ them!! (8:32)

now i just need to print ones the right size so that they don't stick past the end of the chassis >w< (43% rn, 8min left) (8:41)

done:

![](media/journal/69f477935062.webp)

now to add keyboard to the HID stack in the firmware (9:13)

YAYAY "4343434343434343434343434" THAT WAS TYPED WITH A VOIDED OBLIVION TILE!!!! (10:03)

now for rapid trigger while i wait for keycaps to print, then Osu! for _testing_ ofc; what else would it be for?

(btw these are the keycaps, super high res image)

![](media/journal/37abc2ef37d1.webp)

BAAAA WHY IS THIS LIKE SO EXCITING!! its not like it has been 2 years since i started this project or anything

im having a problem where the keys press with just a wiggle from the keycap (actuation point too high probably) although 1 of the switches is a lot more loose than the other one so ima try printing with higher tolerances (,,>﹏<,,) (10:48)

also i finished rapid trigger, realized it was bad cuz 1 ACD ≠ uniform distance, it is on a curve, so i wrote a table, then decided a function would be better, so i wrote a exponential and a power rule that need testing (no idea when, was scattered between 3d printing stuff)

WOW printing a switch with a 0.25mm nozzle makes it way more accurate for some reason (11:11)

that higher accuracy also means that the magnet tolerance was too high (˶˃ ᵕ ˂˶) so i need to turn that down, although it was too late for me to realize that cuz i have already started the lower tolerance stem print (11:32)

ok so even 0.07mm tolerance is too high, gotta go lower (12:15)

oh! and the TPU arrived (12:25) ill print the inserts... someday :3

welp, i got the 2nd flash chip 'driver' written, now i need to design the schema... (12:48)

the 0.05mm tolerance switches finished, and they are _still_ too loose! and also the magnets are also too loose, another round i guess (13:14)

I design the user-storage schema, i would write it here but i am lazy :p (13:39)

i am totally not gonna count the time i just spent playing Osu! twords fallen (it was only 15 min, and i was actually testing) (13:56)

BWOOOOO i printed the same ones again (╥﹏╥) (also 1 of 2 failed) (15:01)

i have been working on this for a bit in the chassis generator, i thought it would be good cuz then there are no overhangs but i can get the switches flush in the top, i now realize it is kinda dumb

![](media/journal/d778f57a85d4.webp)

i could print the overhangs just fine

ok that is a little better (15:34)

![](media/journal/e9fed2e997a5.webp)

AAHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHH the stupid magnet is still falling out (15:51)

welp modified the switch scad, 43rd times the charm i guess

YAYAYA it finaly stays in (16:45) now i will go print the magnet inserts

okie the TPU magnet inserts have been started (did absolutly zero filament tuneing >w<)(16:58)

(also the storing of the keys calibration works now (17:23))

THE INSERTS WORK!!!

[insert picture i forgot to take earlier here] [oh wait i did take a picture]

![](media/journal/e946f24dfb3a.webp)

also i am slopeing the top of the magnet insert now too

![](media/journal/53da98b688df.webp)

i am trying to make this cool video where i hot attach the 2nd tile to the first and the animation on the leds immidetly turns on on the 2nd one, but i got to do a bunch of firmware stuff first

FINALLY (20:17)

![](media/journal/22c197ad22c1.gif)

huh, i thought had more screenshots/pictures, but apparently not (any other good ones)

welp... now the _real_ firmware communication (i feel like i have said that like 5 times before) scheduled frame, here i come! (20:25)

i am too lazy rn to write a devlog thing for the firmware, i just wokred on it, OKAY? thats good enough. hmph.

ok fine, ill say something. every ms the central sends a sync down and the tiles send their keys back up. it's written but not tested, so it probably doesn't work yet (￣ヘ￣;) there. happy?

## 2026-11-22: 3.5h

okie, so i am working on the switches today (ikr its been a while)

am i gonna tune the retraction first? no! cuz i dont fell like it, we are just gonna throw the absolute defaults at my printer and see how it does

![](media/journal/c5c69cea9899.webp)

while i wait for that to print ima think about the keycaps

riskable suggested printing my keycap at a 45 with supports so i sliced that up

![](media/journal/9255afe3c41e.webp)

just a little seam blocking:

![](media/journal/a256bbc35d62.webp)

so the switch finished... so turns out that my chassis design is wrong (〃ω〃)

![](media/journal/03648a267521.webp)

it is suppose to be something more like this (riskable's keyboard chassis design)

![](media/journal/f9f26c337356.webp)

got it mostly working:

![](media/journal/ecfe60a1a113.webp)

ima start a lower tolerance switch while i wait

![](media/journal/7ed1991da8b2.webp)

yeah.. definitely not gonna use a tolerance of 0.08mm

(very stuck) >~<

i got the generator to do them correctly 

![](media/journal/4341af43944a.webp)

(oh and other note, the magnet inserts for the chassis had way to high of tolerance, it was too loose they just slipped out😝)

so i am gonna basically reprint everything tonight, chassis, switches, inserts, maybe even keycaps :P

so turns out i am gonna have even more 'little problem' because of these 0402 passives

![](media/journal/64eb74a8367a.webp)

the top 2 are fine but the bottom 2 get hit when i put the switch sheath in it... that's a problem for future me, ima actually like eep for once (ദ്ദി ´ ﹃｀)

## 2026-11-21: 1.5h

i was planning on waiting for the tpu to arrive but i resized i can just test this in the petg XD

turns out my slicer hates me, even with a .25mm nozzle

![](media/journal/350bc18d8552.webp)

and a 0.15mm nozzle

![](media/journal/55de5299ab17.webp)

apparently it just has to be more than the first layer height (i set it to 0.099mm vs the 0.1mm the thing is)

![](media/journal/adb53113c468.webp)

wow in the time that it took me to write that it is almost done ^w^

![](media/journal/577c0d613a5e.webp)

i mean... it worked i just need to print the chasses now

![](media/journal/60cbd50f2f71.webp)

now to print 3 more

![](media/journal/159a9af2bb01.webp)

i guess i also have to print 2 chassis to test them... but my printer is in use... i also am gonna make them symmetrical instead of having more space on one side than the other

there we go:

![](media/journal/b5a95a6d3c74.webp)

ima actually start looking at key caps again

i need to figure out how to print this without destroying the cross hole thingy cuz it sorta needs supports at the moment

![](media/journal/f1c512be41d5.webp)

okie so the other 3 inserts finished printing so i started 2 of the new chassis those will take a while

i gotta go eat dinner now to bye (im acting like this is a live chat lol)

## 2026-11-20: 6.5h

okie firmware again again lol

first the update script. it talks to the tiles over raw hid now (the config app thing from yesterday) instead of the test firmwares console. and it got slow again on purpose lol, ~3.5s a tile cuz its one little packet a ms. a few seconds for something you barely ever do is fine, and now the real firmware can update itself without the test one

![](media/journal/b288344d1f2f.webp)

which made the test firmware kinda pointless, so i retired it. everything it could do lives in the real firmware now, as 2 extras you can leave out when building it. one for typing commands at it, one for the poking and measuring stuff. the one people actually get would have neither, like a store bought keyboard. both tiles on it and bad apple still streams. ONE FIRMWARE

and moving everything over found a big problem lol. with the leds on, the keys were getting read every 1.7ms instead of every 0.2ms!! thats slower than the pc even asks for them (once a ms) !!(;ﾟﾛﾟﾉ)ﾉ

turns out sending the colours to the leds took 1.5ms and the key reading just sat there waiting for it every time it finished going through all the keys. the test firmware did the leds on their own so it never showed up there

![](media/journal/d9602ce76656.webp)

so now the leds only get sent once a ms, and the data goes 10x faster (8mhz instead of 800khz). 2mhz only got the keys to every 0.84ms so i went way higher, the max (15mhz) worked fine on both tiles but im not running it at the datasheet max lol, 8 leaves some room. keys are back to every ~0.25ms with the leds on and the readings arent any noisier

![](media/journal/b95b9d1b8cd1.webp)

also when you plug it in it shows up as Voided Oblivion now instead of my name lol

![](media/journal/accb07ee9d16.webp)

and the big one, how the tiles find each other

before, the plugged in tile shouted "youre here" at its neighbours and every tile passed it on, and they all numbered the shouts so the same one didnt go round forever. thats what the restart bug yesterday was, and the random number fix only made it rare (1 in 256). (i said it was fixed yesterday, it was mostly fixed lol)

now the plugged in tile goes and asks each tile whos next to it, one ring at a time, and builds the map itself. "whos next to you and which side of them is touching" is enough to know exactly where everyone is and if theyre upside down. no numbering so that bug is just gone

AND IT WORKED FIRST TRY (on 2 tiles but still) d(๑˃ᴗ˂̵)b

![](media/journal/95d9140519f3.webp)

next up is a 3rd tile so the asking around actually gets tested, then the real path the data takes, then the 1ms timing stuff :3

## 2026-11-20: 1.57h

So i had a epiphany while i tryed to go fall asleep last night, i can use tpu and it indestructible layer adhesion as inserts for the magents instead of epoxy, so i made it:

![](media/journal/e0dfa310340a.webp)![](media/journal/32de764b27e6.webp)

problem is that it is that corner will probably fall off, maybe just a lil

adjusting settings i got this:

![](media/journal/1d22833d7f24.webp)

but it needs more so i did this:

![](media/journal/5dbabd11c0d6.webp)

(sorry for the sorta lame journal, idk im just not in it rn)

## 2026-11-19: 5.25h

okie firmware again:

first, if the plugged in tile restarted it sometimes couldnt find the other tile anymore, turns out it started counting its searches from 0 every boot so the other tile was like "already heard that one" and just ignored it. now it starts from a random number

then updates. first theory: the slow part was waiting for the tile to say "got it" after every chunk, so i made it send 2 chunks ahead... and that barely did anything

turns out the plugged in tile was busy reading the keys the whole time and the update only got squeezed in between reads

turned the keys off during updates and its like 5x faster YIPPEE

![](media/journal/bb74fb82d499.webp)

which made me go wait why does reading the keys take that long anyway. the old firmware waits after switching to each key (so the reading settles) and nobody ever wrote down why it was that long lol, so i made it try shorter and shorter waits to see where it breaks

with nobody touching anything it was fine even with no wait at all

![](media/journal/193edb6c2cbe.webp)

but if you hold a key down, the key right after it needs a bit to come back down. 2us was still fine, 1us was already off

![](media/journal/521ac836192c.webp)

so its 4us now, all the keys get read 2x as fast and theres still room to spare

(also the key magnets should all face the same way, mixed ones make the jump between keys twice as big)

AND THE RELAY SM RELAYS!! (the bit relay thing) one tile echoes back whatever the other one sends and the other one times how long it takes to come back. first try messed up every single message cuz of one wrong delay lol, fixed that and they all came back fine ✧٩（๑•̀ω•́๑）۶✧

![](media/journal/6d921bed8a5c.webp)

also if an update gets stuck halfway (like yesterday) the tile just gives up on its own after a bit now instead of sitting there forever

last thing, the real firmware can finally talk to the other tiles and take updates over them!!

and both firmwares have raw hid now (the thing keyboard config apps use), so thats how the config app will talk to it later

![](media/journal/b8a062f4a27c.webp)

next up is moving the update script onto that, then the real firmware doesnt need the test one at all for updates :3

## 2026-11-18: 2.68h

okie more firmware:

updates actually write now, a tile can get new firmware without being plugged into anything ᕦ(˶ᵔᗜᵔ˶)ᕤ

i wrote a script that sends updates through the tile that is plugged in to the furthest tiles first so if one breaks it doesnt take the ones behind it with it

the first try got a tile stuck halfway (my script was off by a byte) but i got it back out without unplugging it

more chassis:

i can _**not**_ for the life of me get more than 2 magnets in to this thing (probably lower tolerances would help) 

![](media/journal/f8c8ec4aba8a.webp)

and i need to figure out how to fix these overhangs... 

![](media/journal/8addac82a8f3.webp)

so i was going to print another one tonight, but it turns out that i didn't push all the files i needed from my laptop... so i guess i wont ╮(─ω─)╭

## 2026-11-18: 2.25h

okie so yesterday i made the scad generator better, and started a new print, that finnished last night and it fits great, i would put a picture here but i am at school and i am not allowed to take out my phone (yes i brought the print and pcb to school, like a normal person (,,¬⤙¬,,)) ... wait, i forgot that i fixed the cameras on my laptop ≽^•̀ ⩊•́ ^≼ (arch linux on a surface pro)

![](media/journal/f51b14f8a1ea.webp)

wow that is horrendous image quality ( ✗ ᯅ ✗)⁭ ⁭

cant really see any _dih_ ference from the last one in the picture, but it fits without _shoving it the fweak on until it submits™_ (cuz i added a tolerance setting to the generator yesterday) 

so now i have some things to do to make improvements: 
- make it not brick shaped (esthetically)
- add magnet cutouts to the chassis generator
- work on the actually things that make it a keyboard (switches)

obviously i am gonna do the first 2 >w<

i also need to finish tuning this filament (but i cant rn cuz i am not at home)

okie so i got is sorta working

![](media/journal/f1eb28df7e35.webp)

still some overlaping and stuff happening (teardrops are so that it prints without a big overhang and makes an easy place to put superglue/epoxy)

okie, got spaceing worked out some 

![](media/journal/7d4f92a3c32c.webp)

but the cylinder that makes sure the screw hole is good is cutting into the magnet area a little

there we go (now the last step)

![](media/journal/de53391e1170.webp)

i also had to like add a bunch of defaults to everything so i could add a 'step' and min/max so i could have more precision in the parameters pane

so turns out i forgot that the usb-c port cutouts were a thing... ill need to be careful around them

![](media/journal/7f0fde6c2915.webp)

(also i added a 'teardrop angle' setting)

hmm maybe i could do something like this instead

![](media/journal/44fcc9211899.webp)

and the rest would get filled in by epoxy

ok so i sorta did that

![](media/journal/036af35c50f0.webp)

but definitely need to make it a lot 'smother'

hmmm maybe this is too smooth (ᯣ ⤙ ᯣ)

![](media/journal/440391761c1c.webp)

that's better: 

![](media/journal/7a7d01b9a3c4.webp)

(made it a parameter)

now to add like champhers and fillits and stuff (openscad _loves_ these things `\( ˙¬_¬˙ )/`)

wow this looks really weird (idk, it just lookst like the old animation 'quality' curvy surfaces)

![](media/journal/851bd3efd224.webp)

that is going to be interesting to see how bed adhesion handles this

hmmmm now i am thinking... could i make some sort of 'band'(like steel/aluminum) that goes all the way around to enforce the edges? ehh thats a bit _too_ much unless i find out that i do in fact need it ー( ´ ▽ ` )ﾉ

wow... i just realized i have been working on this file for like... 5, 7 hours now? and i have not committed it yet, i did that (as well as some 'random ah file cleanup'™)

## 2026-11-17: 1.22h

okie so i back, and i fixed some of the 'necked' issues, but i found another isssue...

![](media/journal/7db1a64b1405.webp)

there are a bunch of floating shelfs (, •_•)

hopefully this helps

![](media/journal/e85ba35181b4.webp)

it did a little, and my internet also broke so i have to use hotspot now

![](media/journal/4713fa9cefae.webp)

just a few 0mm walls left

finnallllyyyyy (19:44)

![](media/journal/5e319a80eb21.webp)

now to print it

wow, anything ever _remotely_ related to internet just hates me today, i had to _manually_ use a _usb_ to get the file to my printer, what are we in, the _stone age_?

well it is started now. uhhhhhhhhhhhhhhhhhhhh idk what else to do rn, i guess terra maybe.

## 2026-11-17: 2.37h

okie, so yesterday i printed the 'uber beta chassis™', and it mostly fit, just need to ease up tolerances on the pogopin cutouts and get rid of these little 'islands' (12:24)

![](media/journal/b1098ccc6ad8.webp)

and apparently i have a memory leak or something in my script cuz it absolutely obliterated my 16gb of ram on my laptop

okie, i sorta gor rid of the islands but now these _really_ thin walls exist 

![](media/journal/9e1fc574231e.webp)

i just made the cut blocks thing to to a switch cutout -0.1mm so that when the real one happens it doesn't leave a 0mm wall (12:58)

![](media/journal/9efcd5f027bb.webp)

now to fix these things 

![](media/journal/6cf56cfafaaf.webp)

it was there because something was droping anything under 0.5mm² the things i am trying to get rid of (－‸ლ) (13:08)

now to get rid of things like this (unnecessarily complex geometry)

![](media/journal/c000a8b42e19.webp)

uhggg, they just wont go away (13:27)

![](media/journal/9ac4263130a6.webp)

bwooo why is it using like 12gb of ram?? (╥﹏╥) it would be fine if i was on my desktop (64gb of ram)

okie so i wrote a thing that parses my svg better, so hopefully that fixes it (˶˃ ᵕ ˂˶) (this is gonna take a while)

i finished writing it (14:34) and my laptop is no longer getting obliterated by openscad `\(>o<)/` 

![](media/journal/f99b4de914fb.webp)

there are still a few problem areas tho, but i dont have time to fix them rn so ima end here :3

## 2026-11-16: 1.4h

okie so i worked on firmware a bit 

the grid doesnt rebuild itself every few seconds anymore, only when a tile gets plugged in or pulled out

and updates are gonna go through just the tile plugged into my pc, got a test of it sending stuff across working (doesnt write anything yet tho)

and the chassis print finished, it actually _dih_ d almost work first try (✧0✧)

![](media/journal/8adef7a13fb1.webp)

just a little tight around the pogo pins and warped/bent the pcb a bit for it to fit and a bit stringy

(the table is straight showing the pcb is ~~gay~~ not flat) 

![](media/journal/5b6dd8c38205.webp)

## 2026-11-16: 0.33h

so i finally got back to that pressure advance tower i printed like a week ago (17:45)

![](media/journal/d12b9b09d399.webp)

it printed 'best' at 8mm, witch comes out to a PA of 0.040, really far off from the 0.045 default (17:50)

so with this knowledge, i am gonna print the alpha chassis™

welp, this will take a bit (17:56)

![](media/journal/d58718ab4620.webp)

it tis started (18:02)

![](media/journal/27233336d7e3.webp)

ill be back later :3

## 2026-11-16: 4h

[timelapse](https://lapse.hackclub.com/timelapse/wmsGRdFjCqs6)

I am actualy starting on chassis design today (this is written after but in a sorta present tense cuz i had some notes)

so, i spent _way too long_ trying different methods to get the margins and stuff out of kicad into inkscape, but idk why IT HATED ME. it just WOULD NOT be scaled correctly >:c, i tryed printing, plotting, printing (different settings), plotting (different settings), eventual i found some combination that worked (after scaling in inkscape)

why did i use inkscape you might ask? cuz all the 'scetching tools' hated me (fusion hates linux, freecad just hates me in particular (๑•̀-•́๑)) 

after i got the stuff into inkscape i manually did a bunch of stuff to make outlines so that my openscad generator could eventually use it:

![](media/journal/617faa918435.webp)

(also that is the lapse)

eventually (with a little guidance from claude) i combined riskable's (void switch creator) personal keyboard script thing he had (he sent it to me a long time ago) with my svg (converted to points) and was able to get this thing:

![](media/journal/83bb99872295.webp)

(ik it looks really bad at this point, but it does get better)

i added better 'per component(group)' heights and was able to get this:

![](media/journal/e3fbbe8939e0.webp)

and that was when i realized i couldn't use the raw courtyard lines cuz there were a billion thin walls, so i had to go in by hand and draw 'joined groups' to cut out for

![](media/journal/3f25b32c5aba.webp)

(the 30 hall sensors, leds and their passives didn't need grouping cuz they already get cut out by the switch path) :P

that helped some but i still needed to make the groups able to have different heights withing the group (forgot to get before screenshot) (・_・;)

but i did that and this is the result:3

![](media/journal/05cc10c9bbb5.webp)

I am sure this is gonna work first try `\(>w<)/`

(no timestamps on this one cuz it was very intermittent lapse and then huddle time) (2.78h of lapse, 1.25 of huddle)

## 2026-11-15: 7.03h

okie so yesterday i said core 1 was cycle planned... it was NOT lol. so today i made a REAL one (only took like 7h this time :3)

this time i did the design first (in the docs, like a responsible person™ for once)

DMA dumps the bytes into RAM so core 1 doesnt have to

everything runs on a 600 cycle tick (4us) and never waits

no more copying frames around (yesterday one frame got copied like 10 times... no wonder it was slow)

frames go along a 'tree' from the central (so nothing loops back)

also flipped one of my old decitions from byte relaying to bit relaying cuz the relay SM i want to make later was actually a bit relay the whole time (,,¬﹏¬,,)

the DMA part just worked!! but the tick was late like every single loop, turns out the old loop took 625 cycles just doing NOTHING and the whole tick is 600 (╯°□°)╯︵ ʞɔᴉʇ

![](media/journal/8b020ab43147.webp)

so i rewrote core 1 pretty much from scratch, now it only does link stuff and all the grid/remote/rgb stuff moved over to core 0. it even compiled first try which was very sus (・_・ヾ

and it worked!! HELLO, pings, the stress test, all fine YIPPEE

but it was still too slow whenever a frame acctualy came in, so i mesured how long each byte takes, i planned for like ~12 cycles a byte and it was taking ~60 ヽ(｀Д´)ノ

so i looked at the assembly (scary) and i think the compiller was saving EVERYTHING back to memory after every single byte?? so i made it keep stuff in locals and only save at the end, and it was barely ever late after that

then i tried giving it its own function so it had more registers to work with... and that made it worse

welp. put it back and just changed some types, 0 late

AND BAD APPLE ON ALL 4 TILES, 0 BAD FRAMES ANYWHERE YIPPEEEE (yesterday the bottom 2 were losing most of theirs) ٩(˶˃ ᗜ ˂˶)۶

![](media/journal/a6f92b8d8f2a.gif)

(bottom not glitchy this time)

the only weird thing is tile 2 (the far one from the central) gets its frames from 2 _dih_ frent tiles cuz the tree gets rebuilt every few seconds and whoever answers first wins. nothing gets doubled tho so its fine i think

after that i gave the payload bytes there own little loop and now its like 8 instructions a byte (was ~60!!) FINALLY

![](media/journal/99fe0909124b.webp)

then RGB!! before it was only gray, so now my pc tells the tiles if its gray or rgb, each tile gets its colours in 2 halves cuz a whole tile of rgb doesnt fit in one frame, and the leds actually draw them now :3

made a rainbow test and it worked first try YAYAYAYIPPEE

![](media/journal/12b660dfe030.gif)

and ALSO GIFS WORK!!! (take that no-videos rule >:c) 

![](media/journal/f04c5eaed0c9.gif)

then i moved the grid finding stuff out of the test firmware and into the real firmware (finally), so the actual keyboard can use it later. also g all and t all find the grid first now cuz they only go along the tree

next up is making it actually a keyboard (keys go to the central, central goes to usb), which means more design docs first lol. also the tree rebuilding has to go, cant be dropping keypresses. but not rn, im just a grill™

## 2026-11-15: 12.37h

i didnt think this would take 11h ・__・, but at least it works now... and good thing i took notes (git commits and code comments, best notes :P)

okie so last time the tiles only kinda talked to each other and i was halfway through the cycle planned loop

finished the loop, core 1 just goes round all 4 edges forever now and never waits on anything, it was a lot better but it still stalled somtimes, which was weird cuz there was nothing in it that waits... like WHAT ARE YOU WAITING FOR

turns out it was runing from flash?? and the other core is reading flash too so it like... waits on its own code i think

moved the whole loop into RAM and the worst stall went from 48us to like 5us

HELLO actually gets a reply now, and pings are like 100us (way faster than the 306us from last time), and once the other tile had the new firmware too it was like 30us

![](media/journal/6c978340bc1e.webp)

then i stress tested both directions at once, 41k frames, 0 bad, 0 lost

COMMUNICATION ACTUALLY WORKS YIPPEE ＼(^ᗜ^)／

next problem, every tile got a new random id every boot so i never knew which one was which, so now each tile reads its chip id and looks it up in a table of the numbers i wrote on the boards, and the usb shows up as that number too so i can just type vo 4(a little shortcut i made for tio :3) and get tile 4

then the tiles started figureing out the grid, the one i type on yells "where is everyone" and every tile works out its spot and which way its turned and yells back

![](media/journal/dc3dd33f05d1.webp)

(this is mirrored btw, i didnt notice yet)

and then a 'walk' that goes across every key on every tile, its so satisfying ngl :3

i can also tell other tiles stuff now, and they answer back

![](media/journal/4cb9c27c36d5.webp)

except the long answers kept getting lost most of the time(ofc the one time i go to screenshot it it works) :\ core 1 was stalling AGAIN

first theory was locks (core 1 waiting on stuff core 0 was holding), so i got rid of all of them, that helped a bit

then memcpy was still in flash so i moved that to RAM too, helped a bit more

then i tried turning interrupts of on core 1, nothign

then doing the crc a byte at a time, also nothing UHHGGGhhhggg

welp. finally mesured where the time was actually going, and its just... copying frames around (like 10us per frame, 20 when 2 land at once, and core 1 only gets ~9.6us before it starts droping bytes). so probably DMA?? which is a problem for future me (˶. .)

the grid stuff got the names from my naming doc too (central, flipped, which side N faces) and 'up' is set by hand for now cuz all 4 tiles are plugged into usb from 2 different sides rn

![](media/journal/7f704952151f.webp)

peak setup with 5 usb-c to c cables :3

then the grid kept coming out mirored, and tile 4 kept saying its neighbors were on the wrong sides (they were NOT). first i thought the firmware had the edge names roated, but that didn't match up either. checked the schemtic and...

I FOUND THE BUG!!! the pin map i wrote like months ago had the top and bottom rx+tx pins swapped, so i swapped them back and now the grid is right YIPPEE (and fixed the docs too :P)

![](media/journal/dc4bbd5c2c46.webp)![](media/journal/f5eb2b6ae500.webp)

also g all on (opens the pd gates) only did the gates on the tile i typed it into, which was not the point at all >:c so now it goes to every tile, and t all runs a command on every tile

rgb streaming!! here we come bad apple

why bad apple you may ask? well uhh.... ~~its funny/iconic~~ its a 'stress test'™ 

(it acctualy found bugs tho (╥﹏╥))

first try only tile 4 lit up... cuz it's the only one with a charger, the others only have normal usb so the leds had nothing to run off. open the gates and boom, power everywere >w<

and then it played! and then only the top 2 were doing anything

![](media/journal/0c5409168ce7.webp)

first theory: the central was rescaning the grid every few seconds, and with all the video flying around it would miss tiles

so i made it only scan once per video... and that made it WORSE

i think the links kinda glitch out for a sec right after the gates turn on so the one scan just misses stuff?? idk. now it rescans but can only add tiles

still only the top 2. second theory: the leds pulling a bunch of current and messing up the signal, so i turned the brightness all the way down(l br 1, its out of 10)... exactly the same :P

so i looked at the link counters on the bottom tile, and like most of everything coming down from the top was corrupt or just straight up lost

![](media/journal/0128c49d3767.webp)

the 'throw out duplacate frames' thing had ended up in flash AGAIN

why is it always flash

so every frame took like 75us and i guess the next one just ran over it. anyway moved it to RAM (11us now, still a bit over the 9.6 tho hmm) and all 4 tiles play bad apple (ﾉ◕ヮ◕)ﾉ*:･ﾟ✧

i have a video of like 80% of it playing and i was gonna put it right here BUT APPARENTLY YOU CANT ATTACH VIDEOS TO THESE. i spent all day getting bad apple on 4 pcbs and i cant even show it moving uuuhhhgggggg (╯°□°)╯︵ oǝpᴉʌ

ima upload it to slack after this >:c

(trust me its so much cooler moving)

its not perfect tho (ofc it isnt), the bottom 2 still lag out way more than the top ones. idk why its lagging, but i got a vid so its a problem for future me

_future me: why did you do this to meee!??!?!?_

next up is probably DMA, but not rn cuz its late and im just a girl™

(bwoo i didnt think it was gonna take a whole hour to write this, now its a 12h journal, writing journals counts as time right?)

## 2026-11-13: 4.17h

i got both tiles to light up at the same time (0% bloom)

![](media/journal/448e6ae86f99.webp)

for this i just manualy told each tile to turn on, but the gates work (pd gates)

the communication however was not working, only about 50% of pings got pongs

first theory: PIO interrupt was on core 0 and the taskes on core 1, so i tryed swaping them, to no avail

then i stoped doing wakeup thigns, just always looking, that got pings to 100% but `HELLO` didnt work :\

then i tried measuring where all the stalls were (causing missed readings) but couldent pin down what it was.

so, i did what any reasonable person would do, i started writing a cycle planned loop so it does exactly what i want it to without waiting

![](media/journal/714307881037.webp)![](media/journal/6fa242dbcf10.webp)

## 2026-11-13: 3.12h

so i made my pcbs gay/queer :P (11:30)

![](media/journal/b90af3f6a090.webp)![](media/journal/61c1057618c9.webp)

the rgb is a little bright

ok this one is acctualy gay (11:50)

![](media/journal/8d7beb50ec86.webp)

ngl i am probably spending a little too much time on these... but my friend says its a cannon event

![](media/journal/1c2cc7a93279.webp)

also i can get like 1,320 fps (average 😝)

okie so this took a while (13:40) communication in the firmware is a thing now

![](media/journal/316797f2611d.webp)

`> hello`

`N: nb 0 ok 0 bad 0 lost 0 sent 0`

`E: nb 1 ok 0 bad 0 lost 0 sent 0`

`S: nb 0 ok 0 bad 0 lost 0 sent 0`

`W: nb 0 ok 0 bad 0 lost 0 sent 0`

`> ping e`

`rtt 306 us`

it communicates now YIPPEE

## 2026-11-12: 2.75h

Okie, so i started working on the firmware, this time writing the code myself instead of just the spec and handing it to claude (although i did still have to ask it rust questions cuz im not uber good at rust (⸝⸝๑﹏๑⸝⸝)) (the original testing firmware was just written by claude)

![](media/journal/bf77452c9bcc.webp)

I (re)wrote the serial terminal to be interactive and auto switch to bootsel mode when the serial baud is set to 1200 (not default thin with the rust toolchain)

also turns out that arch really hates me using rust, cuz the arch rust package 'hid' rustup so cargo couldent build for the rp2350, and i had to set a udev rule for picotool and yada yada yada

I then refactored the keyscan and added it to the seiral thing, measures noise and stuff too

![](media/journal/b976553db404.webp)

then i added the pd stuff to the serial monitor(bwwo i dont even know what to call it anymore, im just a girl™) and the pd contract works too, i can also enable the +5vp by hand, just need to refactor the rgb too now. (and a whole lot more, still have more design docs for the firmware than code lol)

![](media/journal/645ac5149841.webp)

## 2026-11-11: 3.18h

14:13

ok so the temp tower finished printing (yesterday) and WOW it is so much better than the other filament! (not super noticeable in pics)

![](media/journal/bc854b6c638f.webp)![](media/journal/81d27a226efa.webp)

235℃ looks like it is probably the best... same as the other filament >w<

now calibration cube!!

apparently i forgot to make my nozzle park in the parking spot at the end of the print :P silly me

![](media/journal/7db89c62f83a.webp)

it is now there, but not this print cuz its already started :3 (14:26)

now back to chassis docs (14:28)

![](media/journal/ee9e830ca20b.webp)

one of these days i will actually have to start on the design of the chassis, not rn tho cuz the cube finished printing. (14:49)

X: 19.96

Y: 19.98

Z: 20.13

X and Y are fine, but Z... it _has_ an elephants foot, which means it _should_ be _less_ than 20mm, its probably the top surface, its not super smooth, so that could add like ... wait not a whole layers worth of extra, maybe ironing _could_ help?

![](media/journal/dbe980963da3.webp)

maybe a lower extrusion multiplier on top surfaces? nvm i dont think that is a setting. maybe a flow calibration in general, i know the actual 100mm command=100mm movement (already calibrated) the question is, what about the filament

so now we do the spiral vase cube test (15:11)

![](media/journal/544993fbcec8.webp)

While thats going, ima try and see why PCB #3's rgb doesnt work. it has 5v at the leds... so its got to be the data signal somehow...

the spiral cube test is done (15:30)

i often forget that with petg i need to clean and re-hairspray the bed like every print

![](media/journal/36b0643bbfd9.webp)

measuring the wall, i am getting ~0.44mm, so the extrusion multiplier should be 90.7% (vs the 95% it was before) cuz (0.42(expected)/0.44(measured))*0.95 is 0.907

Round 2: FIGHT! (idk who the opponent is tho :P) (15:45)

back to troubleshooting bleh

im thinking that it could be ~~1 of~~ 2 things, level shifter broken, or a random led in the chain somehow messed up the whole thing time to go heat it up _YAY!!!_

while that heats up, the "Round 2: FIGHT!"™ finished and it mesures 0.42mm now (same as expected) now "Round 2: FIGHT!": calibration cube edition™

PCB #3

![](media/journal/f87ca858bf4c.webp)

it looks so different (ﾉ◕ヮ◕)ﾉ*:･ﾟ✧ (not)

i replaced the level shifter and swapped the first led with one later in the chain, now we just gotta wait for it to cool _(:3」∠)ᶻ 𝗓 𐰁

(16:13)

(i should really sort my box of spare components)

80℃ is cool enough (huh, my emoticons dont have a 'hand wave away' entry)

YAYAYAYIPPEE i now have 4 fully working pcbs. just one more to go... the first one i assembled, the one i created this abomination to get the usb to work

![](media/journal/8b44f843830f.webp)

(16:26)

question is, do i try to fix the usb or deal with the abomination...

(try to fix is the right answer)

16:46

I replaced the usb switch, level shifter, zenner diode, and the bottom left hall sensor(it was not reading right) 

that is cooling now, but the new cube finished

X: 19.94

Y: 19.95

Z: 20.08

the top surface it quite a bit smoother now, that's probably what did it

Now for Pressure Advance

print started (16:53)

back to PCB #1

98.2℃ is cool enough to test, right? >w<

YAY! PROGRESS!!! both usb ports work now (for data) 

but rgb and that one hall sensor still dont work :3d_sad:

genuinely no idea what makes the one hall sensor not work, it _could_ be related to the rgb not working... 

welp, reheat number like 20 for this board. this is fine ( ๑ ; ﹏ ; ๑ )⌒

ok i replaced the 1st led and just removed the 2nd one and now its cooling, hopefully this isolates the problem from 'before leds' vs 'in led chain' (17:11)

UHHHHGG the (isolated) LED doesn't workuhh. later i guess

## 2026-11-10: 2.22h

okie so the new petg arrived so ima test it (18:26)

i decided that i wanted to keep the filament in my dryer just cuz it has a better 'holder' than my printer rn, but i needed to extend the ptfe tubeing so i made this abomination

![](media/journal/c62bc8a5ebd0.webp)

the 2 tubes dont even have the same inner dynamiter >~< but it works

okie new temp tower is started (18:33)

I am probably gonna have to order some more new petg, cuz this is THE MOST opaque petg i have seen in my entire life ヽ(≧Д≦)ノ

ok, maybe not (laser through the filament)

![](media/journal/0a6bd58e0e06.webp)

ill probably just have to wait till something is actually printed to test this (18:48)

i am now gonna try and see why the pcbs that are broken are broken (˃̣̣̥᷄⌓˂̣̣̥᷅)‧º· 

ok so, number 5 (works perfectly) draws 0.03A at 5V

![](media/journal/340a4343a470.webp)

but #4 draws 0A... so first test, does 3V3 exist? the answer is... no. (・︵・) well hopefully it is easy to fix

yeah, absoulutly nothing out of the LDO (19:06) welp, time for another round of hotplate (replacing ldo chip)

PCB #4 HATES MEE (╯°□°)╯︵ ꓭꓛꓒ (19:23)

apparetnly i had something sticking off the bottom so it took way longer than i thought it would to heat up, it just took me 10 min to figure that out 

ok so pcb #2's 2nd usb wasnt working, but the PD chip saw something when i held it at the right angle... so i tried to just hand reflow the pins and now vbus is shorted to ground yippee (￢ _￢ )

but after replaceing the LDO on #4 it shows up in lsusb!!! on BOTH usb ports!!!!!!! and a whole .. 5.. leds work, up to the one that i knocked of the board and replaced, who would have guessed!

Ok so this was my issue (that was a nightmare to get off without damaging anything)(20:11)

![](media/journal/025b549e9650.webp)

I replaced it so here we go.

YAYAYAYAYA #2 WORKS FULLY (20:29)

![](media/journal/cb67edec0d5b.webp)

for #4, i wonder why the led i replaced didn't work

![](media/journal/68fe6a7f0e31.webp)

(solder didn't wick)

YAYY #4 WORKS NOW TOO ٩(>ᴗ<)و

No idea what is wrong with PCB #3 but i need to go

## 2026-11-09: 2.08h

Bllllllleeeeeeeeeeeggggggggghhhhhhhh

these pcbs are being homophobiccuuuh

#1, RGB doesn't work, and the only 1 usb works

#2's USB port apparently didn't solder good and so i ripped it off by accident and that was a whole... 1.5h ordeal 

#3's RGB doesn't work

#4 same as #2

#5 works perfectly (ﾉ◕ヮ◕)ﾉ*:･ﾟ✧

USB ordeal: 

![](media/journal/7e2e9a2b0ddf.webp)

when soldering the usb housing on by hand it didnt wick down to the actual legs of the usb housing so it was only attached by the smd pins, and it broke off, idk why but i really really struggled to get the solder to wick down

and then i accidentally filled the solder holes without the usb port in it 

![](media/journal/e0e1ff497a35.webp)

so i tried to use a heat gun to push it the rest of the way down, that was a struggle knocked off a led and cap doing that... 

eventually i just put them both on the hot plate again then soldered with my iron while it still was hot, and that did it

update: #2 USB(1) works, not usb 2 tho even for power but #4 doesn't (ﾉ>╭╮<)ﾉ*:･ﾟ✧

## 2026-11-09: 1.17h

14:11

okie, so the new silicone wiper things arrived:

![](media/journal/3b854f37214c.webp)

now i just gotta attach it

14:23 attached (ﾉ◕ヮ◕)ﾉ*:･ﾟ✧

![](media/journal/2114daebb97e.webp)

(that took longer than i expected (⁄>⁄ ▽ ⁄<⁄)

now i just need to adjust it

sorry for bad pic:

![](media/journal/40ac4ff07431.webp)

that took _way_ longer than i expected it to (14:51)

now i just need to set up the klipper config

ok i finished writing the cfg (15:07)

![](media/journal/672e8d3cde2d.webp)

now time to test it 

ok I tested it, and it works **Yippee** ＼(^o^)／

## 2026-11-09: 1.5h

I did some meth to calculate how much force i need and how many magnets are required to keep the tiles together 'nicely' 

I had claude help me write a script to do the magnet(ic field) calculations cuz i am too lazy to do that rn 

![](media/journal/0ec58f68a1aa.webp)

This table shows the force of different 'arrays' that i could do

## 2026-11-08: 0.18h

![](media/journal/30a08d9d9c28.webp)

I started the identify section of the 'chassis' mechanical design doc. summary so far: i need to put as many magnets as i can get to fit in the edge of the chassis, you might even say a _stupendous_ amount :P

## 2026-11-08: 3h

[timelapse](https://lapse.hackclub.com/timelapse/z2_fDf03QGb-)

I assembled the 5th pcb, it felt like it took linger than the 4th one, dropped more pieces :/ however, the solder paste application went better this time (forgot to take pic) 

![](media/journal/f0dd9db7ef67.webp)

I still have a bunch of extra parts lol 

![](media/journal/3237151cf1c4.webp)

and now all i have to do is finish the mechanical side of it (◕⌓◕;)

this is fine, every thing is fine. 

good petg arrives tomorrow so that s good, ill be able to start on it with a _real_ baseline

## 2026-11-08: 0.2h

so... turns out that my silicone wiper thing i bought a long time ago is not the size i expected:

![](media/journal/43ae6f90bac7.webp)

so i have a few options:
- redesign the thingy
- physically modify the part to work
- order the silicone thingy the design expects

looking at the price of ordering one... its only like \$5 for 8 and would arrive tomorrow and i am lazy rn and don't want to mess with the design

## 2026-11-07: 1.18h

18:44

so, the wiper thing is done, everything printed flawlessly... except this little fella:

![](media/journal/a3fe755426a8.webp)

so ima reprint that real quick with better settings

ok that is started now (18:56) now time to clean up the other parts

okie thats done now:

![](media/journal/0f0a3abccd77.webp)

time for heat set inserts (╯°▽°)╯*✲ﾟ*｡⋆

done :P (19:15)

![](media/journal/944994c860a0.webp)

still have like 5min till the reprint of the little fella that didn't print so great™ finishes reprinting, so ima get the print for the pei stop ready

![](media/journal/e3d560d6d0c1.webp)

reprint finished, i think it's safe to say it turned out better, just a little bit 

![](media/journal/2404a979e0c9.webp)

and now it is assembled(19:34):

![](media/journal/fcdbbcbb0665.webp)

welp... i must not have 'soaked' my piece of cardboard long enough (like the thing suggested) because it stuck to it pretty bad, but the thingy is 'close enough'/'_passing_ grade'

![](media/journal/cc4d20a6f8a6.webp)

and now... we wait.

just kidding( ›◡ु‹ ) cuz this is not the only thing i am multiplexing rn (get it cuz like multitasking, but multiplex... he.. he.. ill see myself out)

i started the pei stop print so that'll be faster now

## 2026-11-07: 1.37h

11:34

Ok, so the temp tower i printed yesterday finished:

![](media/journal/c35d210366c1.webp)

I found a few things 
- i _really_ need to buy better filament, and i did cuz i can get reimbursed after so i don't have to wait for approval (asked [here](https://hackclub.slack.com/archives/C0C9JQEPFL6/p1794000768863749))
- 235℃ is the best temp for this filament
- and... I needed to tighten my nozzle ( ¬_ლ)

The nozzle being loose caused 2 things:

little peices of plastic being 'shaved' off by the wobble

![](media/journal/b12f6b737e9a.webp)

(wow i should really clean out under my print bed)

And it also caused the horrendous outer wall (in)consistency

![](media/journal/8b3e1b226175.webp)

i have updated my printer settings to 235℃

okie, now time for generic calibration cube (11:51):

![](media/journal/dbb27150a07f.webp)

Cube started (*◕ᗜ◕)ﾉ. * ･ ｡ﾟ (11:56)

Ok maybe i should genuinely make my printer starts better cuz like it'll probably save time in the long run... like i have these little fellas

![](media/journal/27f4de3a598c.webp)

i bought them so that i could have the startup process wipe the nozzle automatically... i bought them almost over a year ago (*ﾉзﾉ*).

the question is, would making a 'upgrade' for my voron count as time twords fallen... as far as i can tell, i think it does.

while im at it, i should make some other improvements as well:
- nozzle wiper (already said)
- bed-plate aligner
- startup not need to mesh the whole plate every time (just remember and do 4 motor gantry level)

12:14

after 'researching' i found a whole... _1_ option for the wiper that i wouldn't have to design myself: [this](https://www.printables.com/model/882364-new-version-adjustable-gantry-mounted-nozzle-seal)

it needs these materials:
- Silicone brush (i have)
- Silicone High Temp RTV (i dont think i have)
- HVAC aluminium self adhesive tape (optional) (i think i have)

plus random hardware (screws, filament etc) that i definitely already have

12:32

i do infact have some RTV stuff rated pretty high temp, so i have all the materials

(photo removed cuz i can only have 10 >:c)

and the the print file is ready for when the cube finishes

![](media/journal/88fd503062f4.webp)

which is apparently right now :P

gotta love taking off and putting on enclosure doors all the time

![](media/journal/18533ee7b4cb.webp)

filament swap complete (12:43)

ok now for _**the cube**_

X 19.95mm

![](media/journal/16c1eaa17083.webp)

Y 19.94mm

![](media/journal/f1cb5ae46889.webp)

Z 20.15mm

![](media/journal/39e259bc9b1b.webp)

all basically close enough 

hmm... although.. i could weigh it

(photo removed cuz i can only have 10 >:c)

4.33g... vs the 4.58g the slicer thought, oh wait the skirt is 0.03g (according to the slicer) so 4.55-4.33=0.22g off, probably also 'close enough'

## 2026-11-07: 2.73h

[timelapse](https://lapse.hackclub.com/timelapse/CAgkHGdDrrG2)

holy crap lookout genuinely hates me

I really should clean the stencil _before_ it dries up

Pro tip: don't forget to take the solder paste out of the fridge

Pro tip: dont run out of alignment pegs

The paste applying didnt go great...

![](media/journal/284397818610.webp)

but only 2 shorts that i can see 

![](media/journal/698bf398d6ea.webp)![](media/journal/29a0cf17a4e9.webp)

huh, i need 400 characters... its really just tedious work that takes a while so... idk what to say, my hands were shakier than i would have liked... ¯\\_(ツ)_/¯

## 2026-11-06: 1h

Today I am going to/did tune my goofy ah roll of PETG on my printer

PETG temp tower (14:00)

![](media/journal/be83143e852d.webp)![](media/journal/8efee2849132.webp)

Hmm... i should really clean up my printer... and maybe finish building it

![](media/journal/0f6240ed3118.webp)

and i also really need to make a nozzle wiper... another day. (i'm just a girl™)

First layer!!! yippee! (14:24)(its really not that exciting, this printer works fine ╮(ツ)╭ )

![](media/journal/8453520c1bac.webp)

I am gonna actually change the first layer speed in my settings right now cuz i set it to 25mm/s a while ago and always forgot to change it back.

![](media/journal/142bca1f3024.webp)

there we go :3

Ok now that the tower is printing, ima look at purchasing some filament to replace my 3+ year old roll of white PETG >w<

Looking at random ah sources, polymaker seems pretty good, ive also had a good experience with their ASA in the past, good enough research for me :P (and it's not a bad price, (not cheap either tho))

![](media/journal/865cebbff9a6.webp)

 

14:36

this is probably gonna take a while...

![](media/journal/61d24b427854.webp)

im probably gonna speed it up a little bit cuz its being slowed down by 'minimum layer time'

ima actually end the thing here because ima switch to a entirely different 'topic'

## 2026-11-03: 1h

I wrote out a implementation plan for printing+tuning the switches ([here](https://github.com/Cloveian/Voided-Oblivion/blob/main/docs/mechanical-design/switches.md)) Next i need to actually start doing that... but i don't feel like it rn, so i wont

![](media/journal/f9b7ddf70918.webp)![](media/journal/d3becec13b8a.webp)

## 2026-11-02: 1.88h

I wrote the initial docs for the mechanical design, mostly the [switches](https://github.com/Cloveian/Voided-Oblivion/blob/main/docs/mechanical-design/switches.md). Thought of and selected a plan to test/tune switch parameters: get base things tuned (filament/nozzle size, layer height, etc. then build on top of that the 'baseline switch', then the finer stuff (like cooling, print speed, etc.) 

![](media/journal/0378713d2767.webp)
