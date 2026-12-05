# Design court — IA par poste (retour playtest étape 1)

Date : 2026-12-05
Statut : brouillon, en attente de validation
Origine : `2026-12-05-baolim-pokotany-design.md` §9 (retour playtest).

Légende : **[toi]** = décidé par l'auteur. **[proposition]** = choix de Claude, à corriger.

## Pourquoi

L'IA défend mal et se place mal, surtout les coéquipiers. Les postes existent dans le code mais ne servent qu'au placement de départ. L'anti-objectif « un match où l'on subit l'IA sans sentir que son perso compte » est touché. Le prototype n'est pas « fun » tant que ce n'est pas réglé, donc on le fait avant l'étape 2. **[proposition, acceptée par l'auteur]**

## Décisions

- Chaque poste a son comportement (défenseur, milieu, attaquant). **[toi : d'accord avec la proposition]**
- Formation par défaut : **2-2-1** (2 défenseurs, 2 milieux, 1 attaquant). **[toi]**
- La formation ne doit pas être figée : elle devient une donnée (liste de postes + positions), pas du code. **[toi]** Pour l'instant : 2-2-1 pour les deux équipes, et un deuxième modèle (2-1-2) existe seulement pour prouver que ça marche. Le choix de formation dans un menu viendra plus tard. **[proposition]**
- Ton perso occupe le poste d'attaquant (la pointe du 2-2-1), mais reste libre d'aller où il veut. **[proposition]**

## Comportement visé [proposition, acceptée]

**Quand l'adversaire a le ballon (défense)**
- Un seul joueur presse le porteur : le plus proche **dont la zone contient le ballon** (sinon le plus proche tout court). Un deuxième couvre entre le porteur et notre but.
- **Défenseurs** : ne passent jamais la ligne médiane. Chacun marque l'adversaire le plus avancé de son côté, en se plaçant entre lui et notre but. Sans adversaire dans sa zone : garde sa ligne.
- **Milieux** : se placent entre le ballon et notre but, côté gauche / côté droit, pour couper les passes vers l'axe.
- **Attaquant** : juste après la perte du ballon (≈ 3 s), presse le porteur s'il est proche ; ensuite reste près de la médiane pour être une solution de contre-attaque.
- Tout le bloc recule ensemble : la ligne des défenseurs suit le ballon mais reste devant notre but.

**Quand on a le ballon (attaque)**
- **Défenseurs** : remontent jusqu'à leur limite (pas au-delà de la médiane), restent écartés, offrent une passe en retrait.
- **Milieux** : cherchent un point proche du porteur (6–10 m) avec une **ligne de passe libre** (aucun adversaire près de la trajectoire), plutôt vers l'avant.
- **Attaquant (IA)** : reste haut, cherche l'espace le plus loin des défenseurs adverses dans le dernier tiers.
- **Quand c'est toi qui as le ballon** : au moins 2 coéquipiers vont vers un point où la ligne de passe vers toi est libre.

**Ballon libre** : le plus proche de chaque équipe y va, les autres tiennent leur position de bloc.

## Approches considérées

| Approche | Principe | Pour | Contre |
|---|---|---|---|
| **A. Règles par poste + points candidats notés** | Chaque poste calcule sa cible avec des règles simples ; pour se démarquer, on note quelques points candidats (ligne de passe libre, distance aux adversaires) | Lisible, réglable, testable en logique pure, rapide | Moins « émergent » qu'une IA par score complète |
| B. IA par score partout | Chaque joueur note des dizaines de positions à chaque décision | Flexible | Difficile à régler et à comprendre, plus coûteux |
| C. Arbres de comportement | Une machine à états / un arbre par poste | Structure claire pour beaucoup d'états | Trop lourd pour 3 postes et 2 phases |

**Choisi : A. [proposition]** Raison : ça couvre tout le comportement visé, reste en logique pure testable (comme le reste du projet), et prépare 7v7 / 9v9 (on ajoute des postes et des formations, pas un nouveau système).

## Comment on saura que c'est mieux

- Tests en logique pure : un défenseur ne dépasse jamais la médiane ; deux défenseurs ne marquent pas le même adversaire ; un point de démarquage choisi a une ligne de passe libre ; la formation 2-1-2 donne bien 2/1/2 postes.
- Test de match automatique (IA contre IA) : en défense, les défenseurs restent dans leur camp ; quand l'humain a le ballon, au moins 2 coéquipiers ont une ligne de passe libre après ~1,5 s ; le match ne régresse pas (pas de pluie de buts à l'engagement).
- Critère final : l'auteur rejoue et juge que ses coéquipiers et la défense sont crédibles pour un match de quartier.

## Hors périmètre

Choix de formation dans le menu, gardiens (7v7), consignes tactiques, fautes. Le reste du retour (contrôles, caméra, terrain à lignes, « premier à X ») sera traité quand l'auteur le donnera.

## Laissé au constructeur

Distances exactes, fréquence de décision, notation des points candidats, découpage du code.

## Retour playtest n°2 (2026-12-05, après l'IA par poste)

Retour de l'auteur, mot pour mot :

> « Non c'est comme une match d'enfant tout le monde n'occupe pas leur role respective, tout le monde va sur le ballon et il n y pas beaucoup d'appel de bale »

Mesures (IA contre IA, 2 × 60 s, graines 42 et 7) :
- Joueurs à moins de 5 m du ballon : 3,3–3,7 (ancienne IA : 3,3–3,4). Aucun progrès.
- Le ballon change d'équipe toutes les ~0,45 s : 94–127 pertes par match (40–67 tacles réussis), 13–18 buts.
- En défense, 2,9–3,4 des 4 joueurs IA de l'équipe ont un ordre qui les envoie à moins de 5 m du ballon (presseur + couvreur à 3 m + contre-pressing de l'attaquant presque toujours actif + milieux qui marquent les soutiens du porteur). En attaque : 0,5.
- 43–46 % des joueurs en mouvement courent droit vers le ballon.
- Le porteur IA dribble vers le but et ne passe que sous pression (< 2,5 m) et vers l'avant (cône 40°) : les démarquages ne sont presque jamais servis.
- Essais isolés : couvreur à 6 m → ordres près du ballon en défense 2,9 → 1,9 ; sans contre-pressing ou milieux marquant seulement dans notre tiers → effet faible ; passe précoce du porteur → +30 % de passes, −20 % de pertes, mêlée inchangée.

## Révision 2 — défense en zone et porteur qui sert les appels (validée par l'auteur : « Oui, vas-y »)

**Défense (l'adversaire a le ballon)** **[proposition, acceptée]**
- Un seul joueur presse le porteur, et **lui seul tacle**.
- Un couvreur reste **à 6 m** entre le porteur et notre but (au lieu de 3 m).
- Les autres tiennent leur couloir et leur ligne. Les défenseurs marquent toujours les attaquants qui entrent dans notre camp ; les milieux ne suivent un adversaire que dans notre tiers.
- **Plus de contre-pressing** : l'attaquant reste devant pour la contre-attaque.

**Porteur IA** **[proposition, acceptée]**
- Il passe à un coéquipier démarqué (ligne libre, pas marqué de près) dès qu'un adversaire approche à moins de 5 m, y compris en latéral ou en retrait.
- Sans pression, il passe aussi si un coéquipier libre est nettement plus avancé (passe en profondeur).
- Il te sert quand tu demandes (E) ou quand tu es démarqué avec une ligne libre.

**Comment on saura** (IA contre IA, 2 × 60 s) : en moyenne au plus **2,2** joueurs à moins de 5 m du ballon (aujourd'hui 3,3–3,7) ; une équipe garde le ballon au moins **2 s** en moyenne (aujourd'hui ~1,1 s) ; au plus **30 %** des joueurs en mouvement courent droit vers le ballon (aujourd'hui 43–46 %). Puis l'auteur rejoue.

## Retour playtest n°3 (2026-12-05, après la révision 2)

Retour de l'auteur : « C'est mieux ».

Mesures au moment du playtest (IA contre IA, graine 42, 2 × 60 s) : 2,87 joueurs à < 5 m du ballon (cible a priori 2,2), possession 1,46 s (cible 2 s), 38 % des joueurs en mouvement courant vers le ballon (cible 30 %). Les cibles a priori n'étaient pas atteintes ; l'auteur a jugé le résultat meilleur en jouant. Les seuils du smoke deviennent des garde-fous calés entre l'état validé et l'ancienne mêlée (près du ballon ≤ 3,3 ; possession ≥ 1,2 s ; course vers le ballon ≤ 42 %). Vérifié : l'ancienne version échoue (3,96).

Bug trouvé et corrigé pendant la révision : boucle tacle → tir dans le corps du défenseur collé → reprise, qui pouvait figer le jeu 20 s.

Pistes si l'auteur veut aller plus loin : postes plus ancrés dans leur zone (plus de largeur et de profondeur), possession plus longue.

## Retour playtest n°3 bis — tacle dans le dos (2026-12-05)

Retour de l'auteur : « le defenseur et derrier mois et il arrive a me prendre le ballon », « Beaucoup de fois ».

Cause : le tacle ne regardait que la distance (1,5 m) et réussissait une fois sur deux, même dans le dos du porteur ; le presseur visait le ballon et finissait collé derrière le porteur.

Correctif **[proposition]** :
- Un tacle venant de plus de 120° du regard du porteur (dans son dos) est impossible : rien ne se passe, ni recharge ni étourdissement. Vaut pour l'IA et pour toi.
- Le presseur se place à 1 m du porteur côté de notre but, pour tacler de face.

Mesures (IA contre IA, graine 42) : près du ballon 3,20 ; possession 3,64 s (avant : 1,46 s) ; course vers le ballon 34 %.

**Plus tard [toi]** : un défenseur pourra prendre le ballon par derrière, mais seulement avec un vrai tacle (geste du pied visible). À faire quand les joueurs auront des jambes et des animations ; d'ici là, le tacle par derrière reste interdit.
