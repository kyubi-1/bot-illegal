# Platine sur Roblox

Le jeu de carrière musicale Platine, porté sur Roblox. On y retrouve tout ce qu'il y avait sur le site : studio et mini-jeu de la cabine vocale, singles, EP et albums, Hot 100, Top 200 albums, charts par région, labels, tournées, merch, cérémonie des Platines d'Or et classement des joueurs.

## Ouvrir le jeu dans Roblox Studio (le plus simple)

1. Télécharge `Platine.rbxlx`.
2. Double-clique dessus, ou dans Roblox Studio : **Fichier → Ouvrir depuis un fichier**.
3. Clique sur **Jouer** (F5) pour tester.

Pour la sauvegarde et le classement :

4. **Fichier → Publier sur Roblox** (crée le jeu sur ton compte).
5. **Accueil → Paramètres du jeu → Sécurité** : active **Enable Studio Access to API Services**.

Sans ces deux étapes, le jeu fonctionne, mais rien n'est sauvegardé. L'écran « Joueurs » l'indique.

## Ce qui a changé par rapport au site

- Toute la logique tourne sur le serveur Roblox. Un joueur ne peut pas tricher en modifiant l'interface.
- La sauvegarde utilise les DataStores de Roblox : ta partie te suit sur tous tes appareils. Elle est enregistrée toutes les minutes et quand tu quittes.
- Le classement « Joueurs » est trié par nombre de fans et se met à jour toutes les 2 minutes. Les fans apparaissent aussi dans la liste des joueurs de Roblox (en haut à droite).
- Les noms d'artistes, titres de sons et titres d'albums passent par le filtre de texte de Roblox, obligatoire pour du texte visible par les autres joueurs.
- Un décor 3D est construit au lancement : un studio en mousse acoustique, une scène, l'enseigne PLATINE et un vinyle géant qui tourne.
- Dans la cabine vocale, tu peux appuyer sur **Espace** (ou sur la touche A d'une manette) à la place du bouton REC.
- Les parties du site ne sont pas transférées : chacun recommence une carrière sur Roblox.

## Organisation des fichiers

| Fichier | Où il va dans Roblox | Rôle |
|---|---|---|
| `src/shared/Data.luau` | ReplicatedStorage › Platine › Data | Constantes et formules communes |
| `src/server/Engine.luau` | ServerScriptService › Platine › Engine | Simulation : semaines, charts, labels, tournées, cérémonies |
| `src/server/Main.server.luau` | ServerScriptService › Platine › Main | Sauvegarde, classement, filtre de texte, actions |
| `src/server/World.server.luau` | ServerScriptService › Platine › World | Décor 3D |
| `src/client/PlatineUI.client.luau` | StarterPlayer › StarterPlayerScripts › PlatineUI | Interface : 5 onglets, mini-jeu, fenêtres |

Après une modification de `src/`, regénère le fichier de place :

```bash
python3 build_place.py
```

Si tu utilises [Rojo](https://rojo.space), `default.project.json` est prêt : `rojo serve` pour synchroniser avec Studio en direct.
