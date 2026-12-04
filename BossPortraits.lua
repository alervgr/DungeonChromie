local _, D = ...
-- Encounter (e) and NPC (n) keys match the identifiers saved in boss splits.
-- Creature display IDs from DBM-Party-Forever and DBM-Party-Vanilla.
D.bossPortraits={
    e3409=6374, -- Blazeroar
    e3418=2317, -- KaterinatheCleaner
    e3403=7914, -- OverseerWrex
    e3415=140092, -- TheQuestioner
    e3410=4973, -- TidemistressCazass
    e3323=130436, -- BlackmawBehemoth
    e3322=130427, -- BonesnouttheUnbroken
    e3327=130440, -- ElderShamanBloodmane
    e3316=130432, -- ImpaantheImprisoner
    e3336=131644, -- UnboundSpirit
    e3334=130447, -- VarroxBleakhoof
    e3315=140708, -- Withermaw
    e3298=129891, -- ArcaneAnomaly
    e3311=145787, -- AtrexistheGraveKnight
    e3299=129894, -- FelAncient
    e3310=130235, -- LyntheIgnored
    e3300=129895, -- ManaDevourer
    e3303=130061, -- ShadeoftheArchmage
    e3302=129954, -- UnstableSentinel
    e3644=9010, -- HighlandHorror
    e3482=144224, -- RelicGuardian
    e3480=144209, -- Saltspine
    e3481=144210, -- Shadetooth
    e3496=142837, -- DurgenDirgehammer
    e3493=142826, -- FaldrimAnvilmar
    e3495=1070, -- Infurnus
    e3494=142840, -- Plunder
    e3453=141443, -- HandlerAshka
    e3449=141215, -- Nargurk
    e3451=141218, -- OverseerMugg
    e3450=141217, -- SlavecrusherGrox
    e3452=141219, -- TwilightCommanderZarmok
    e3412=144170, -- Bjork
    e3354=144175, -- Rathmael
    e3357=138667, -- TheAbandoned
    e3355=144188, -- TheButcher
    e3353=144189, -- Witherfang
    e3476=142144, -- CaptainDreadrise
    e3478=142268, -- DeathlessGuardians
    e3479=142286, -- MinloththeSerpent
    e3511=129945, -- PrimevalElemental
    e3475=144487, -- VarTaka
    e3474=144475, -- ZulAlai
    e3505=143063, -- Bolt
    e3503=143035, -- Cinder
    e3507=144515, -- DirehornMatriarch
    e3504=143129, -- KingOp
    e3502=143832, -- Nanaya
    e3499=2571, -- RavasaurHunters
    e3597=143122, -- Snowtalon
    e3500=144514, -- Thunderhoof
    e3498=142989, -- Titanosaur
    e3501=144511, -- Venomridge
    e3600=147098, -- Vitrix
    e2767=2837, e2910=2837, n4829=2837, -- Akumai
    e2763=1773, e2914=1773, n6243=1773, -- Gelihast
    e2761=5027, e2916=5027, n4887=5027, -- GhamooRa
    e2762=4979, e2915=4979, n4831=4979, -- LadySerevess
    e2765=1816, e2912=1816, n4830=1816, -- OldSerrakis
    e2766=4939, e2911=4939, n4832=4939, -- TwilightLordKelris
    e2735=2007, n11519=2007, -- Bazzalan
    e2734=11429, n11518=11429, -- Jergosh
    e2732=11611, n11517=11611, -- Oggleflint
    e2733=7970, n11520=7970, -- Taragaman
    e2785=7971, n7358=7971, -- AmnennartheColdbringer
    e2784=7864, n8567=7864, -- Glutton
    e2782=8055, n7357=8055, -- MordreshFireEye
    e2781=6124, n7356=6124, -- PlaguemawtheRotting
    e2783=11382, n7354=11382, -- Ragglesnout
    e2780=7845, n7355=7845, -- Tutenkash
    e2777=2450, n4422=2450, -- AgathelostheRaging
    e2774=6097, n4424=6097, -- AggemThorncurse
    n4425=4735, -- BlindHunter
    e2778=4642, n4421=4642, -- CharlgaRazorflank
    e2775=4644, n4428=4644, -- DeathSpeakerJargba
    n4842=6102, -- EarthcallerHalmgar
    e2776=4652, n4420=4652, -- OverlordRamtusk
    e2773=6110, n6168=6110, -- Roogug
    e2755=2353, n4275=2353, -- ArchmageArugal
    e2750=3222, n3887=3222, -- BaronSilverlaine
    e2751=3223, n4278=3223, -- CommanderSpringvale
    n3872=3224, -- DeathswornCaptain
    e2753=2352, n4274=2352, -- FenrustheDevourer
    e2752=522, n4279=522, -- OdotheBlindwatcher
    e2749=524, n3886=524, -- RazorclawtheButcher
    e2748=524, n3914=524, -- Rethilgore
    e2754=11179, n3927=11179, -- WolfMasterNandos
    e2760=1621, n1716=1621, -- BazilThredd
    n1720=2142, -- BruegalIronknuckle
    e2759=2149, n1663=2149, -- DextrenWard
    e2758=3250, n1717=3250, -- Hamhock
    e2757=825, n1666=825, -- KamDeepfury
    e2756=517, n1696=517, -- Targorr
    e3069=10115, n10363=10115, -- GeneralDrakkisath
    n10899=10222, -- GoralukAnvilcrack
    n10509=9686, -- JedRunewatcher
    e3070=14308, n16042=14308, -- LordValthalak
    e3062=2172, n9816=2172, -- PyroguardEmberseer
    n10264=9581, -- SolakarFlamewreath
    e3068=10193, n10430=10193, -- TheBeast
    e3063=9778, n10339=9778, n10429=9778, -- WarchiefRendBlackhand
    e242=8329, n9156=8329, -- AmbassadorFlamelash
    e235=12162, n9016=12162, -- BaelGar
    e245=8807, e2790=8807, n9019=8807, -- EmperorDagranThaurissan
    e234=8704, n9056=8704, -- FineousDarkvire
    e236=8756, n9033=8756, -- GeneralAngerforge
    e227=8761, n9018=8761, -- Gerstahn
    e237=8759, n8983=8759, -- GolemLordArgelmach
    e229=9212, n9319=9212, -- HoundmasterGrebmar
    e238=8658, n9537=8658, -- HurleyBlackbreath
    e232=1204, n9017=1204, -- LordIncendius
    e228=5781, n9025=5781, -- LordRoccor
    e244=12162, n9938=12162, -- Magmus
    e239=8177, n9502=8177, -- Phalanx
    e241=8652, n9499=8652, -- PluggerSpazzring
    e231=8762, n9024=8762, -- PyromancerLoregrain
    e230=7873, n9028=7873, n9031=7873, n9029=7873, n9030=7873, n9032=7873, n9027=7873, -- RingofLaw
    e243=8690, n9035=8690, n9039=8690, n9040=8690, n9037=8690, n9034=8690, n9038=8690, n9036=8690, -- TheSeven
    e233=9089, n9041=9089, -- WardenStilgiss
    e2971=7113, e2744=7113, n647=7113, -- CaptainGreenskin
    e2986=1305, e2746=1305, n645=1305, -- Cookie
    e2972=2029, e2747=2029, n639=2029, -- EdwinVanCleef
    e2969=7124, e2743=7124, n1763=7124, -- Gilnid
    e3676=556, n3586=556, -- MinerJohnson
    e2970=2026, e2745=2026, n646=2026, -- MrSmite
    e2967=14403, e2741=14403, n644=14403, -- RhahkZor
    e2968=1269, e2742=1269, n642=1269, n643=1269, -- SneedsShredder
    e346=14416, n11492=14416, -- Alzzin
    e366=11564, n14325=11564, -- CaptainKromcrush
    e367=11537, n14324=11537, -- ChoRush
    e364=11561, n14321=11561, -- GuardFengus
    e362=11561, n14326=11561, -- GuardMoldar
    e365=11561, n14323=11561, -- GuardSlipkik
    e344=5489, n13280=5489, -- Hydrospawn
    e347=11270, n11488=11270, -- IllyannaRavensoak
    e349=14173, n11496=14173, -- Immolthar
    e368=11583, n11501=11583, -- KingGordok
    e345=14378, n14327=14378, -- Lethtendris
    e348=14384, n11487=14384, -- MagisterKelendris
    e361=11256, n11486=11256, -- PrinceTortheldrin
    e363=11545, n14322=11545, -- StomperKreeg
    e350=14383, n11489=14383, -- TendrisWarpwood
    e343=11335, n11490=11335, -- ZevrimThornhoof
    e2771=6774, e381=6774, n6229=6774, -- CrowdPummeler
    e2770=6915, e380=6915, n6235=6915, -- Electrocutioner6000
    e2768=6533, e379=6533, n7361=6533, -- Grubbis
    e2772=6980, e382=6980, n7800=6980, -- MekgineerThermaplugg
    e2769=5497, e378=5497, n7079=5497, -- ViscousFallout
    e273=9564, n10268=9564, -- Gizrul
    e274=9567, n10220=9567, -- Halycon
    e267=11565, n9196=11565, -- HighlordOmokk
    e270=9929, n10596=9929, -- MotherSmolderweb
    e275=8711, n9568=8711, -- OverlordWyrmthalak
    e272=9738, n9736=9738, -- QuartermasterZigris
    e268=9732, n9236=9732, -- ShadowHunterVoshgajin
    e271=11583, n10584=11583, -- UrokDoomhowl
    e269=9733, n9237=9733, -- WarMasterVoone
    e425=12350, n12225=12350, -- CelebrastheCursed
    e426=12293, n12203=12293, -- Landslide
    e424=12334, n12236=12334, -- LordVyletongue
    e422=11172, n13282=11172, -- Noxxion
    e429=12292, n12201=12292, -- PrincessTheradras
    e423=12389, n12258=12389, -- Razorlash
    e428=13589, n13596=13589, -- Rotgrip
    e427=7125, n13601=7125, -- TinkererGizlock
    e447=5266, n6487=5266, -- ArcanistDoan
    e2818=11396, e445=11396, n4543=11396, -- BloodmageThalnos
    e448=2041, n3975=2041, -- Herod
    e449=2605, n4542=2605, -- HighInquisitorFairbanks
    e446=2040, n3974=2040, -- HoundmasterLoksey
    e444=2044, n3983=2044, -- InterrogatorVishas
    e450=2043, n3977=2043, n3976=2043, n99999=2043, -- Mograine_and_Whitemane
    e2801=11070, e463=11070, n1853=11070, -- DarkmasterGandling
    e2802=10901, e458=10901, n11261=10901, -- DoctorTheolenKrastinov
    e2803=11069, e457=11069, n10505=11069, -- InstructorMalicia
    e2804=11073, e452=11073, n10503=11073, -- JandiceBarov
    e2805=7534, e451=7534, n10506=7534, -- KirtonostheHerald
    e2806=11835, e462=11835, n10502=11835, -- LadyIlluciaBarov
    e2807=11072, e461=11072, n10504=11072, -- LordAlexeiBarov
    e2808=11492, e459=11492, n10901=11492, -- LorekeeperPolkelt
    e2809=10248, e454=10248, n10433=10248, -- MardukBlackpool
    e2810=7919, e456=7919, n10508=7919, -- RasFrostwhisper
    e2811=12073, e453=12073, n11622=12073, -- Rattlegore
    e2812=10433, e460=10433, n10507=10433, -- TheRavenian
    e2813=2606, e455=2606, n10432=2606, -- Vectus
    e478=10545, n10813=10545, n10812=10545, -- Balnazzar
    e479=10698, n10436=10698, -- BaronessAnastari
    e476=10458, n11032=10458, -- CommanderMalor
    e473=10482, n10558=10482, -- HearthsingerForresten
    e477=10544, n10811=10544, -- InstructorGalford
    e484=10729, n10440=10729, -- LordAuriusRivendare
    e482=10433, n10435=10433, -- MagistrateBarthilas
    e481=10546, n10438=10546, -- MalekithePallid
    e480=9793, n10437=9793, -- Narubenkan
    e1885=10669, n11143=10669, -- PostmasterMalown
    e483=12818, n10439=12818, -- RamsteintheGorger
    e472=10771, n10516=10771, -- TheUnforgiven
    e474=571, n10808=571, -- TimmytheCruel
    e475=10674, n10997=10674, -- WilleyHopebreaker
    e492=8053, e3583=8053, n8443=8053, -- AvatarofHakkar
    e486=7553, e3588=7553, n5721=7553, -- Dreamscythe
    e491=9584, e3585=9584, n5722=9584, -- Hazzas
    e488=6708, e3589=6708, n5710=6708, -- JammalantheProphet
    e490=7975, e3586=7975, n5719=7975, -- Morphaz
    e493=7806, e3584=7806, n5709=7806, -- ShadeofEranikus
    e487=6375, e3587=6375, n5720=6375, -- Weaver
    e551=10798, n7206=10798, -- AncientStoneKeeper
    e554=5988, n2748=5988, -- Archaedas
    e552=6059, n7291=6059, -- GalgannFirehammer
    e553=11165, n4854=11165, -- Grimlok
    e549=6089, n7228=6089, -- Ironaya
    e1887=5285, n7023=5285, -- ObsidianSentinel
    e547=5945, n6910=5945, -- Revelosh
    e548=5710, n6906=5710, n6907=5710, n6908=5710, -- TheLostDwarves
    n5912=1267, -- DeviateFaerieDragon
    e587=5126, n3653=5126, -- Kresh
    e585=4313, n3671=4313, -- LadyAnacondra
    e586=4213, n3669=4213, -- LordCobrahn
    e588=4214, n3670=4214, -- LordPythas
    e590=4215, n3673=4215, -- LordSerpentis
    e592=4088, n3654=4088, -- MutanustheDevourer
    e589=4203, n3674=4203, -- Skum
    e591=4256, n5775=4256, -- VerantheEverliving
    e595=7353, n8127=7353, -- Antusul
    e600=6439, n7267=6439, -- ChiefUkorzSandscalp
    e594=7271, n7273=7271, -- Gahzrilla
    e593=6685, n7795=6685, -- HydromancerVelrath
    e598=6690, e599=6690, n7796=6690, n7275=6690, -- Nekrum_Sezzziz
    e596=6696, n7272=6696, -- ThekatheMartyr
    e597=6434, n7271=6434, -- WitchDoctorZumrah
}
