# Platine sur Roblox

Le jeu de carrière musicale Platine sur Roblox. Tu crées ton artiste, tu enregistres tes sons dans la cabine vocale, tu sors des singles, des EP et des albums, et tu vises le n°1 du **Bloxboard**, le classement officiel du jeu.

## Ouvrir le jeu dans Roblox Studio (le plus simple)

1. Télécharge `Platine.rbxlx`.
2. Double-clique dessus, ou dans Roblox Studio : **Fichier → Ouvrir depuis un fichier**.
3. Clique sur **Jouer** (F5) pour tester.

Pour la sauvegarde et le classement des joueurs :

4. **Fichier → Publier sur Roblox** (crée le jeu sur ton compte).
5. **Accueil → Paramètres du jeu → Sécurité** : active **Enable Studio Access to API Services**.

Sans ces deux étapes, le jeu fonctionne, mais rien n'est sauvegardé. L'écran « Joueurs » l'indique.

## L'interface

Une application façon smartphone, en verre dépoli avec un dégradé corail → rose → violet. Le décor 3D reste visible derrière, flouté. L'interface s'adapte à la taille de l'écran : PC, tablette ou téléphone.

Elle a cinq onglets, dans une barre flottante en bas :

- **Carrière** : ton profil (avatar Roblox, rang Artist 100, énergie), l'argent, les fans, les auditeurs mensuels et la hype, les actions rapides (concert, promo, bosser), ta dernière sortie avec sa note de la presse et sa certification, les streams par semaine et les fans par région. Le bouton **Semaine suivante** lance un écran de chargement animé, puis un **récap** : gains en streams, argent et fans, mouvements de tes titres, nouvelles certifications et actus.
- **Studio** : l'assistant « Nouveau son » en 4 étapes :
  1. Concept : titre, genre, thème, version clean ou explicite.
  2. Production : studio et producteur.
  3. Featuring.
  4. Récap, avec la jauge de potentiel.

  Ensuite, la **cabine vocale** plein écran (4 prises, touche Espace ou bouton A de la manette). L'onglet sert aussi à créer un EP ou un album et liste tes sons prêts, tes projets et tes sorties.
- **Appli** : un téléphone avec ses applis.
  - **Bloxboard** : le magazine des classements, en thème clair. Il contient le Hot 100, le Bloxboard 200 (albums), l'Artist 100, les classements par région, Streaming, Ventes, Radio, les bilans de fin d'année et les **Actus** (n°1, plus gros démarrages, plus fortes progressions, certifications). Chaque titre affiche son mouvement (▲ ▼ NEW RE), son pic et ses semaines au classement.
  - **Wavely** : ta page de streaming (auditeurs mensuels, titres populaires, discographie, Top 25 mondial).
  - **Critiques** : la note de la presse (sur 10) et une citation pour chaque sortie. Une bonne critique booste la hype.
  - **Discographie** : tes certifications Or, Platine et Diamant, et la progression vers la prochaine.
  - **Pulse** : le réseau social, avec les réactions des fans et des médias à tes sorties et à tes classements.
- **Business** : labels, tournées, merch et trophées.
- **Joueurs** : le podium et le classement des joueurs par nombre de fans.

Chaque fin d'année, la cérémonie des **Platine Awards** s'ouvre en plein écran.

## Certifications

| | Single (streams) | Album (ventes) |
|---|---|---|
| 💿 Or | 250 000 | 25 000 |
| 💿 Platine | 1 million | 100 000 |
| 💎 Diamant | 10 millions | 1 million |

Au-delà, les multiples sont comptés (« 3× Platine », « 2× Diamant »…).

## Côté serveur

- Toute la logique tourne sur le serveur Roblox. Un joueur ne peut pas tricher en modifiant l'interface.
- La sauvegarde utilise les DataStores de Roblox : ta partie te suit sur tous tes appareils. Elle est enregistrée toutes les minutes et quand tu quittes.
- Le classement « Joueurs » se met à jour toutes les 2 minutes. Les fans apparaissent aussi dans la liste des joueurs de Roblox (en haut à droite).
- Les noms d'artistes et les titres passent par le filtre de texte de Roblox, obligatoire pour du texte visible par les autres joueurs.
- Un décor 3D est construit au lancement : un studio en mousse acoustique, une scène, l'enseigne PLATINE et un vinyle géant qui tourne.

## Organisation des fichiers

| Fichier | Où il va dans Roblox | Rôle |
|---|---|---|
| `src/shared/Data.luau` | ReplicatedStorage › Platine › Data | Constantes, formules, seuils de certification |
| `src/server/Engine.luau` | ServerScriptService › Platine › Engine | Simulation : semaines, Bloxboard, certifications, critiques, actus, réseau social, labels, tournées, cérémonies |
| `src/server/Main.server.luau` | ServerScriptService › Platine › Main | Sauvegarde, classement, filtre de texte, actions |
| `src/server/World.server.luau` | ServerScriptService › Platine › World | Décor 3D |
| `src/client/PlatineUI/init.client.luau` | StarterPlayerScripts › PlatineUI (LocalScript) | Coque, navigation, réseau, animations |
| `src/client/PlatineUI/Theme.luau` | › PlatineUI › Theme | Couleurs, dégradés, polices |
| `src/client/PlatineUI/Kit.luau` | › PlatineUI › Kit | Composants : cartes en verre, boutons, pochettes, vinyles, graphiques |
| `src/client/PlatineUI/Pages.luau` | › PlatineUI › Pages | Création d'artiste, Carrière, Business, Joueurs |
| `src/client/PlatineUI/Studio.luau` | › PlatineUI › Studio | Studio, assistant, cabine vocale, projets |
| `src/client/PlatineUI/Apps.luau` | › PlatineUI › Apps | Téléphone : Bloxboard, Wavely, Critiques, Discographie, Pulse |
| `src/client/PlatineUI/Overlays.luau` | › PlatineUI › Overlays | Écran d'accueil, chargement de semaine, récap, Platine Awards |

Après une modification de `src/`, regénère le fichier de place :

```bash
python3 build_place.py
```

Si tu utilises [Rojo](https://rojo.space), `default.project.json` est prêt : lance `rojo serve` pour synchroniser avec Studio en direct.
