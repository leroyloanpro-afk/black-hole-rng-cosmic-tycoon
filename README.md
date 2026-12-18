# Black Hole RNG: Cosmic Tycoon

Projet Roblox Studio (`Place1.rbxl`) — jeu Tycoon / RNG galactique avec 15 Dimensions, 45 Tiers + 15 Singularités Apex, mutations, forge, expéditions, quêtes et interface Glossy Candy.

## Structure du projet

- **`src/ReplicatedStorage/CosmicConfig/`** : Configurations (trous noirs, mutations, dimensions, quêtes, monétisation, localisation FR/EN, mapping d'assets `TrellisAssetMap.luau`).
- **`src/ServerScriptService/CosmicEngine/`** : Logique serveur (`CosmicGameServer.luau`, `CosmicSecurity.luau`, `CosmicRemotes.luau`, `CosmicWildRiftsServer.luau`).
- **`src/StarterPlayerScripts/CosmicClient/`** : Interface et effets client (`DrawerUIController.luau`, `CaseOpeningService.luau`, `ShopUIBuilder.luau`, `ClientDropReceiver.luau`, `CosmicUIJuice.luau`, etc.).
- **`src/ReplicatedFirst/`** : Écran de chargement (`CosmicLoadingScreen.luau`).
- **`tools/`** : Scripts de synchronisation et de vérification (`test_sync_rbxl.luau`, `verify_syntax.luau`, `test_prelaunch_6_axes.luau`, `verify_economy.py`).
- **`Place1.rbxl`** : Place Roblox Studio prête à ouvrir et lancer.

## Commandes utiles

```bash
# Synchroniser src/ et la map 3D dans Place1.rbxl
lune run tools/test_sync_rbxl.luau

# Vérifier la syntaxe Luau
lune run tools/verify_syntax.luau

# Lancer les contrôles pré-lancement (6 axes)
lune run tools/test_prelaunch_6_axes.luau

# Vérifier l'équilibre économique
python tools/verify_economy.py
```
