# Design — Jeu de carrière foot à Antananarivo (titre provisoire : « Baolim-pokotany »)

Date : 2026-12-05
Statut : brouillon, en attente de validation

Légende : **[toi]** = décidé par l'auteur du jeu. **[proposition]** = choix de Claude, à corriger si besoin.

---

## 1. Intention

Un jeune homme né dans un quartier modeste d'Antananarivo veut changer sa vie en devenant footballeur professionnel. Il grimpe les échelons un par un, en commençant par les matchs de quartier (Baolim-pokotany), en s'entraînant, en gagnant de l'argent avec des petits boulots / quêtes, et en s'équipant. **[toi]**

**Pourquoi ce jeu :** l'auteur veut jouer à ce genre de jeu, qui n'existe pas avec cet ancrage malgache. À terme : publication sur Steam et diffusion à Madagascar, où il pense qu'il y aura un vrai public. **[toi]**

**Ce qui le rend unique :** l'ambiance de Tana et du foot de quartier malgache. C'est l'identité du jeu ; toute décision qui l'affaiblit est mauvaise.

## 2. Vision complète (long terme)

- Jeu 3D, style anime / cel-shading (aplats de couleur, contours). Pas de réalisme AAA. **[toi]**
- Match : le joueur contrôle **directement** son perso sur le terrain. **[toi]** Il ne contrôle que lui ; coéquipiers et adversaires sont des IA. **[proposition]**
- Sensation de match : **arcade** (ballon qui reste au pied, passes et tirs assistés, rythme rapide). Les stats du perso doivent quand même compter, sinon l'entraînement ne sert à rien. **[toi pour arcade ; proposition pour le poids des stats]**
- Caméra de match : 3e personne, derrière le perso (pas vue télé). **[proposition]**
- Contrôles : **clavier + souris** en priorité. Manette plus tard. **[toi]**
- Formats du Baolim-pokotany réel : 5v5, 7v7, parfois 9v9. **[toi]** Ensuite 11v11 → niveaux régionaux / nationaux → pro. **[proposition]**

**Règles du Baolim-pokotany (réelles) [toi] :**
- Gardiens : pas en 5v5, oui en 7v7.
- Buts : en 5v5, petites cages = la moitié d'une cage de 7v7.
- Durée : un match officiel = 2 mi-temps de 15 minutes. Les matchs de **mission** se jouent au choix : au temps, ou premier à X buts.
- Bords : dépend du terrain. Terrain avec mur/clôture → le ballon rebondit. Terrain avec ligne → le ballon sort.
- Hors match : petit quartier 3D explorable (maison, terrain, épicerie, lieu d'entraînement), qui s'agrandit avec la carrière (autres quartiers, autres villes). **[toi]**
- Entraînement = mini-jeux qui font monter des stats (vitesse, tir, passe, dribble, endurance). **[proposition]**
- Quêtes secondaires → argent → achat de matériel (chaussures, ballon…) qui donne un petit bonus. **[toi pour quêtes/argent/matériel ; proposition pour le bonus]**
- Langue : français au départ. Textes passés par le système de traduction de Godot pour ajouter le malgache plus tard sans réécriture. **[toi pour le français ; proposition pour la traduction]**
- Clubs, ligues, joueurs **fictifs**, inspirés du foot malgache (pas de vrais noms : droits). **[proposition]**
- Cible matérielle : PC modestes d'abord (Steam). Android possible plus tard. **[proposition]**

## 3. Objectifs, non-objectifs, anti-objectifs

**Objectifs**
- Un match de foot où contrôler son perso est **fun** et réactif.
- Une boucle de carrière : jouer → gagner argent/réputation → s'entraîner/s'équiper → monter d'échelon.
- Une ambiance qui sent Tana.

**Non-objectifs (pour l'instant)**
- Multijoueur.
- Graphismes réalistes.
- Licences officielles (clubs, joueurs réels).
- Gestion d'équipe façon manager (tactiques poussées, transferts).
- Doublage audio.

**Anti-objectifs (échec même si « ça marche »)**
- Un jeu de foot générique où on pourrait remplacer Tana par n'importe quelle ville.
- Un match où l'on subit l'IA sans sentir que son perso compte.
- Un projet trop gros qui n'arrive jamais à une version jouable.

## 4. Contraintes

- Outils installés : **Godot 4.7.2**, **Blender 5.3**, abonnement **Tripo** (modèles 3D), **Claude Code**.
- Développement solo (l'auteur + Claude).
- Doit tourner sur PC modeste.
- Animations : Tripo ne fournit pas d'animations. Pipeline prévu : Tripo (modèle) → Blender (nettoyage, réduction polygones) → Mixamo (rig + animations de base, gratuit) → Blender (ajustements) → export `.glb` → Godot. **[proposition]**
- Son / musique : pas couvert par les outils actuels. Sources libres de droits, plus tard.

## 5. Approches considérées

| Approche | Principe | Pour | Contre |
|---|---|---|---|
| **A. Match d'abord** | Prototype 5v5 en formes simples jusqu'à ce que ce soit fun, puis quartier, puis systèmes, puis vrais modèles | Attaque le plus gros risque (le foot) en premier | Quelques semaines où ça ne « ressemble » pas au jeu final |
| B. Quartier d'abord | Quartier, PNJ, quêtes, argent d'abord ; match ensuite | Résultats visibles vite, Tripo utilisé tôt | Risque de découvrir tard que le cœur du jeu ne marche pas |
| C. Tout en même temps | Mini-version de chaque partie dès le début | Boucle complète tôt | Tout reste moyen longtemps, effort dispersé |

**Choisi : A. [toi]** Raison : le match est ce que le joueur fera le plus et c'est la partie la plus difficile techniquement. Le reste (quartier, argent, quêtes) est connu et peu risqué.

## 6. Feuille de route

1. **Étape 1 — Prototype de match (ce document la détaille).**
2. Étape 2 — Stats du perso branchées sur le match + un mini-jeu d'entraînement.
3. Étape 3 — Quartier 3D en formes simples (4 lieux), déplacement, transition quartier ↔ match.
4. Étape 4 — Argent, une quête, une boutique, un objet.
   → Fin de l'étape 4 = **première version jouable complète** (toute la boucle, petite).
5. Étape 5 — Style visuel : shader cel-shading, premiers modèles Tripo, animations Mixamo.
6. Étape 6+ — Échelons suivants (7v7 avec gardiens, 9v9, puis 11v11), missions avec leurs propres règles de match, manette, histoire, plus de quartiers, menus, sauvegarde, sons.

Chaque étape se termine par une session où l'auteur joue et donne son avis avant de passer à la suivante.

## 7. Étape 1 — Prototype de match 5v5 (détail)

**But :** savoir si contrôler son perso dans un match de quartier est fun. Rien d'autre.

**Visuel :** formes simples uniquement. Terrain plat couleur terre, lignes blanches, petites cages, joueurs en capsules (deux couleurs d'équipe, le perso du joueur bien distinct), ballon sphère. Pas de modèles Tripo à cette étape.

**Format :**
- 5 contre 5, **sans gardien** (5 joueurs de champ par équipe). **[toi]**
- Petites cages = moitié d'une cage de 7v7, environ 2,5 m × 1 m (valeur réglable). **[toi pour le principe ; proposition pour la mesure]**
- Terrain environ 40 m × 20 m (taille d'un terrain de quartier, réglable). **[proposition]**
- Deux modes de fin de match, au choix avant le match **[toi]** :
  - **Au temps** : 2 mi-temps. Officiel = 15 min chacune. Pour tester, durée réglable (défaut court, ex. 3 min) et temps de jeu éventuellement accéléré. **[proposition pour le réglage]**
  - **Premier à X buts** (X réglable).
- Deux types de terrain, au choix avant le match **[toi]** :
  - **Terrain à murs** : le ballon rebondit sur les bords, jamais de sortie.
  - **Terrain à lignes** : le ballon sort → remise en jeu simplifiée (automatique, au joueur le plus proche de l'équipe qui n'a pas touché en dernier ; derrière le but : relance depuis la ligne). **[proposition pour la remise en jeu]**
- Pas de fautes, pas de cartons, pas de hors-jeu. **[proposition]**
- But : retour au centre, engagement par l'équipe qui a encaissé.

**Sensation : arcade [toi].** Ballon qui reste au pied du porteur, passes et tirs assistés vers la cible visée, rythme rapide. Les stats (vitesse, tir, passe, dribble, endurance) modifient vraiment le résultat. **[proposition]**

**Contrôles clavier + souris [toi pour l'entrée ; proposition pour le détail] :**
- Clavier (ZQSD/WASD) : déplacement relatif à la caméra. Maj : sprint (jauge d'endurance qui se recharge).
- Souris : oriente la caméra et la visée.
- Avec le ballon : clic gauche = passe vers le coéquipier le plus proche de la direction visée (cible surlignée) ; clic droit maintenu = tir dosé vers où on vise ; une touche pour un dribble / crochet court.
- Sans le ballon : une touche pour demander la passe, une touche pour tacle debout simple.
- Support manette prévu plus tard (les actions passent par l'InputMap de Godot pour pouvoir l'ajouter sans tout refaire).

**Caméra [proposition] :** 3e personne derrière le perso, pilotée à la souris. Une touche bascule vers une vue plus haute et plus large ; on garde celle que l'auteur préfère après test. Aides de lisibilité : marqueur sur les coéquipiers hors écran, indicateur de direction du but.

**Ton perso [proposition] :** au début, niveau d'un bon joueur de quartier, pas supérieur aux autres (marge pour l'entraînement). Attaquant / milieu offensif, libre de bouger. Les coéquipiers IA lui passent le ballon assez souvent pour qu'il sente qu'il compte.

**IA [proposition] :**
- Coéquipiers et adversaires : se placer selon une position de base, aller au ballon quand ils sont les plus proches, passer, tirer quand ils sont près du but, revenir défendre.
- Les coéquipiers répondent aux demandes de passe du joueur.
- Pas de gardien en 5v5 ; le code est prévu pour en ajouter un en 7v7 (étape ultérieure).
- Niveau visé : crédible pour un match de quartier, pas parfait.

**Écran avant match :** choix du mode de fin (temps / premier à X) et du type de terrain (murs / lignes).

**Interface :** score, chrono ou objectif de buts, jauge d'endurance, écran de fin (score + bouton rejouer).

**Préparé pour la suite (sans le développer) :** les valeurs du perso (vitesse, puissance de tir, précision de passe, dribble, endurance) sont des paramètres regroupés, pour que l'étape 2 puisse les faire varier avec l'entraînement.

**Critère de réussite :** l'auteur joue plusieurs matchs à la suite et a envie d'en relancer un. Les contrôles répondent sans latence perçue. Les retours de l'auteur sont notés et traités avant l'étape 2.

## 8. Laissé au constructeur

- Organisation des dossiers et des scènes Godot.
- Physique du ballon (rebonds, frottement sur terre), réglages fins.
- Détails de l'IA tant qu'elle remplit les comportements listés.
- Mapping exact des touches.
- Tests automatisés là où ils ont du sens (règles du match, score, chrono).

## 9. Retours playtest — étape 1 (2026-12-05)

Retour de l'auteur, mot pour mot :

> « Le retour que je vois c'est l'IA défensif. L'IA est quand même très mauvais surtout ceux de mon équipe et le positionnement. Est-ce que tu sais qu'il y a des défenseurs des milieux et des attaquants ? »

Constat technique (Claude) : les 5 rôles existent dans le code (2 défenseurs, 1 milieu, 2 attaquants), mais ils ne servent qu'à fixer une position de départ. En jeu, tous les joueurs se comportent pareil : le plus proche court au ballon, un deuxième se place devant le porteur adverse, et les autres retournent à leur point de base décalé vers le ballon. Personne ne marque d'adversaire, les défenseurs n'ont pas de limite de montée, les attaquants ne cherchent pas d'espace, et les coéquipiers de l'humain ne se démarquent pas pour lui offrir une passe.

Pas encore testé ou pas encore commenté : contrôles, caméra, mode « premier à X », terrain à lignes.
