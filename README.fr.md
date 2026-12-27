[English](README.md) · **Français**

<img src="logo/icon.png" width="160" alt="Un murloc à lunettes rondes qui cherche du butin">

# Murloot

Murloot vous dit où trouver un objet dans World of Warcraft: Forever. Tapez son nom en français ou en anglais : vous voyez le meilleur monstre, la chance et tous les autres monstres qui le donnent.

## Installation

Téléchargez `Murloot-*.zip` depuis les [versions sur GitHub](../../releases). Jeu fermé, extrayez les deux dossiers, `Murloot` et `Murloot_Data`, dans `Interface/AddOns`. Lancez ensuite Forever.

## Utilisation

Cliquez sur le murloc de la mini-carte ou tapez `/murloot`. Vous pouvez ajouter un nom, comme dans `/murloot étoffe de lin`, ou un lien d'objet.

Les majuscules et les accents ne comptent pas, et les deux langues marchent quelle que soit celle de votre jeu.

Cliquez sur un objet pour voir sa fiche et ses monstres, le plus sûr d'abord, avec leur niveau et leur zone. Les cases **Élite**, **Rare** et **Donjon** cachent les monstres que vous ne voulez pas affronter. Murloot retient votre choix pour tous vos personnages.

Vous pouvez aussi choisir une touche : ouvrez les **Options** du jeu, puis **Raccourcis clavier**, puis **Murloot**. Appuyez dessus quand la souris est sur un objet, et Murloot s'ouvre sur cet objet.

**Lien Wowhead** vous donne l'adresse de l'objet, à copier avec Ctrl+C.

## Ce que veut dire la chance

Des joueurs ont relevé leur butin sur WoW Forever. La chance est le nombre de fois où l'objet est tombé, divisé par le nombre de corps fouillés. Elle est plus basse pour les monstres qui ne laissent souvent rien à fouiller. Passez la souris sur une chance pour voir les deux nombres. Un butin mondial, que beaucoup de monstres donnent, est compté par monstre tué.

Un `?` après une chance veut dire qu'il y a peu de données, ou que certains de ces joueurs ne pouvaient peut-être pas obtenir l'objet. Un `?` seul veut dire qu'aucun butin n'est relevé : la chance est inconnue. Murloot montre alors d'où l'objet peut venir : les monstres qui peuvent le donner, un marchand, une quête, un coffre, une plante ou un filon, la pêche ou un autre objet. Une partie de ces informations est plus ancienne, et le texte sous la souris le dit. Un objet qui a une chance peut aussi venir d'ailleurs, par exemple une plante que certains monstres portent : un encadré sur sa page le dit.

Certains objets affichent « Aucun butin connu ». Beaucoup viennent de l'artisanat, de la pêche ou du dépeçage, et Murloot n'a pas de données pour eux.

## Données et remerciements

| Source | Ce qu'elle apporte | Licence |
| --- | --- | --- |
| [Forever Drop Tables](https://github.com/valcheffnet/DropTables) | La plupart des chances, et la liste des objets de quête | CC BY-SA 4.0 |
| [Efficient Games](https://efficient.games), [EG Link](https://github.com/JIVESCORP/eg-link-output-wowf) | Les chances des objets de quête et d'autres, des sources, le rang des monstres | CC BY 4.0 |
| [QuestieDB](https://github.com/Questie/QuestieDB) | Les noms, les niveaux, les zones, et les sources que personne n'a encore relevées | GPL-3.0 |

Murloot modifie ces données : il réunit les sources, additionne les relevés et garde une forme courte. Forever Drop Tables contient lui-même des données d'[Everloot](https://everloot.app) et de [Blackthornes Farmer](https://github.com/Blackthornes/Blackthornes_Farmer). Les mentions sont dans `Murloot_Data/LICENSE-DATA` et en tête des fichiers de données, dans le ZIP. Merci à toutes les personnes qui relèvent leur butin.

Le code de Murloot est sous licence [GPL-3.0](LICENSE).

## Construire le ZIP vous-même

Il faut Node.js 24 et Python 3.

```
npm ci
python tools/drops.py
python tests/run_tests.py
python tools/package.py v0.1.0-rc.1
```

`tools/drops.py` télécharge les derniers relevés. Le ZIP va dans `dist/`.

## Vos retours

Signalez un problème ou une idée dans les [issues GitHub](https://github.com/bedhev-spec/Murloot/issues).
