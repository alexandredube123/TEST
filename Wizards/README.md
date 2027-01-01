# Wizards : code du jeu Roblox

RPG de sorciers, Angleterre 1981. Personnages R6.

| Fichier | Rôle |
|---|---|
| ReplicatedStorage/WZ/Config | tous les réglages : animations, attaques, sorts (Spells, Slots), parade, parkour, vitesses, fumée |
| ReplicatedStorage/WZ/Corps | calcule la pose du corps chaque image : marche, course, sauts, transitions |
| ReplicatedStorage/WZ/Parkour | glissade, saut de glissade, vault, escalade, course au mur, esquive, vol en fumée |
| ReplicatedStorage/WZ/Fumee | effet de fumée (client) |
| ReplicatedStorage/WZ/Looks | apparence : yeux, cheveux, tenues, couleurs, et comment les poser sur le personnage |
| ReplicatedStorage/WZ/Art | numéros et tailles des images de l'interface |
| ReplicatedStorage/WZ/Hud | vie, mana et cases de sorts |
| ReplicatedStorage/WZ/Grimoire | interface du grimoire ouvert (touche H) |
| ReplicatedStorage/WZ/Duel | écran du clash de sorts, souris qui tire les fils |
| ServerScriptService/Boutique | le marchand de The Wanders |
| StarterPlayer/StarterPlayerScripts/WandMenu | choisir sa baguette |
| ReplicatedStorage/WZ/SpellFX | effets des sorts |
| ReplicatedStorage/WZ/Decor | rayons vers les murs, rebords et obstacles |
| ReplicatedStorage/WZ/Son | sons et poussière |
| ServerScriptService/CombatServer | serveur : tirs, sorts, désarmement, parade, mana, dégâts, baguette |
| ServerScriptService/LookServer | serveur : les 3 personnages, leur famille, leur prénom, leur apparence et la sauvegarde |
| ReplicatedStorage/WZ/Families | familles, chances, bonus et prénoms |
| StarterPlayer/StarterPlayerScripts/SlotMenu | écran de départ : choisir ou créer un personnage |
| StarterPlayer/StarterPlayerScripts/CombatClient | touches et combat côté joueur |
| StarterPlayer/StarterPlayerScripts/Portes | porte de The Wanders, réverbères la nuit |
| StarterPlayer/StarterPlayerScripts/CameraMurs | la caméra ne traverse pas les murs du quartier |
| ServerScriptService/Outils/ConstruireEglise | pose le terrain, les murs et l'église (dans le jeu : ServerStorage.EgliseKit) |
| ServerScriptService/Outils/Construire | refait le quartier dans Studio (dans le jeu : ServerStorage.QuartierKit) |
| StarterPlayer/StarterPlayerScripts/LookMenu | menu d'apparence (touche M) |
| ReplicatedStorage/WZ/Folie | santé mentale : couleur de la magie, coins de l'écran |
| ReplicatedStorage/WZ/Cape | tissu des capes, capuche, masque et cheveux |
| ReplicatedStorage/WZ/Coupe | toutes les morts : corps mou, corps tranché par Secarer, visée des cadavres |
| ReplicatedStorage/WZ/Sang | plaies qui coulent, gouttes, flaques |
| ReplicatedStorage/WZ/Barre | ordre des huit sorts, lu par tout le monde |
| ReplicatedStorage/WZ/Capuche | place de la capuche baissée |
| ServerScriptService/Passants | les passants du quartier |
| ReplicatedStorage/WZ/Balai | le balai vu par tous (le vol est dans Parkour) |
| ReplicatedStorage/WZ/Banc, ServerScriptService/BancServer | s'asseoir |
| ReplicatedStorage/WZ/Panneau, ServerScriptService/AdminServer | panneau d'essai (U) |

Le module Clips (animations compactées en texte) n'est pas copié ici : il est trop gros et illisible. Trottoirs (points des trottoirs, sous Passants) non plus : il est calculé dans Studio.
