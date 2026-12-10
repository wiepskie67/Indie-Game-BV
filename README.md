# CRUMBAGEDDON: Last Lunch

**An arena-survival roguelike developed by Indie Game BV**

![Engine](https://img.shields.io/badge/Engine-Godot-478CBF?logo=godotengine&logoColor=white)
![Language](https://img.shields.io/badge/Language-GDScript-478CBF)
![Platform](https://img.shields.io/badge/Platform-Web%20%26%20PC-orange)
![Project](https://img.shields.io/badge/Project-SE%202-purple)

### [PLAY CRUMBAGEDDON](https://wiepskie67.github.io/Indie-Game-BV/crumbageddon-web/)

---

## 01 | Over het project

Crumbageddon: Last Lunch is een arena-survival roguelike ontwikkeld in Godot met GDScript, geïnspireerd door games zoals Brotato.

De speler bevindt zich in een arena waarin steeds nieuwe vijanden verschijnen. Door vijanden te verslaan, grondstoffen te verzamelen en wapens te verbeteren, probeert de speler steeds moeilijkere waves te overleven.

Het doel van het project is een toegankelijke, uitdagende en herspeelbare indiegame te ontwikkelen die uiteindelijk als commercieel product kan worden aangeboden.

![Crumbageddon gameplay](https://github.com/user-attachments/assets/bd265b5e-df82-40b0-898c-916ae7b21333)

## 02 | Gameplay

De belangrijkste functionaliteiten van Crumbageddon zijn:

- Opeenvolgende waves met oplopende moeilijkheid.
- Dynamische generatie van vijanden.
- Verschillende wapens en vijandtypes.
- Normale waves, swarm-waves en boss-waves.
- Een upgradesysteem voor wapens en spelerstatistieken.
- Permanente schade-upgrades.
- Een grondstoffeneconomie met scrap.
- Visuele en auditieve feedback tijdens gevechten.
- Ondersteuning voor toetsenbord, muis en aanraakbesturing.

![Upgrade system](https://github.com/user-attachments/assets/d1a9e277-ffcf-4226-bdfd-3fc9ef5b7dfb)

## 03 | Het spel spelen

De webversie is rechtstreeks toegankelijk via GitHub Pages. Er is geen installatie nodig om deze versie te openen.

**[Start de webdemo](https://wiepskie67.github.io/Indie-Game-BV/crumbageddon-web/)**

### Besturing

| Besturing | Actie |
|---|---|
| W / A / S / D | Bewegen |
| Pijltjestoetsen | Alternatieve bewegingsbesturing |
| Rechtermuisknop | Handmatig richten |
| Linkermuisknop | Menu's en upgrades selecteren |
| Spatie | Dash tijdens gameplay |
| Escape | Pauzeren |
| Enter | Starten of doorgaan in ondersteunde menu's |
| Touchscreen | Bewegen en richten via touchbesturing |

### Spelverloop

1. Kies een beschikbaar startwapen.
2. Start een nieuwe run.
3. Overleef waves en versla vijanden.
4. Verzamel grondstoffen en verbeter je uitrusting.
5. Pas je strategie aan bij bijzondere waves.
6. Probeer de eindoverwinning te behalen.

---

## 04 | Klantvraag en doelgroep

### Doelgroep

Onze doelgroep bestaat uit spelers die geïnteresseerd zijn in onafhankelijke games, roguelikes, survivalgames en actiongames.

Itch.io is het beoogde distributieplatform waarmee wij deze doelgroep willen bereiken.

### Klantprobleem

Arena-survivalgames kunnen voorspelbaar worden wanneer iedere speelronde dezelfde structuur, vijanden en moeilijkheid heeft.

Dit kan ervoor zorgen dat spelers minder gemotiveerd zijn om opnieuw te spelen.

### Onze oplossing

Crumbageddon combineert variabele wavegeneratie, verschillende vijandtypes, bijzondere waves en upgrades om meer variatie tussen speelrondes te creëren.

De gekozen functie voor SE 2 is de **Dynamic Wave Director**.

### Beoogde klantwaarde

| Eigenschap | Voordeel voor de speler |
|---|---|
| Variabele waves | Meer afwisseling tijdens het spelen |
| Oplopende moeilijkheid | Een steeds grotere uitdaging |
| Verschillende wapens | Mogelijkheid om eigen strategieën te ontwikkelen |
| Upgrades | Meer controle over de ontwikkeling van het personage |
| Webversie | Lage toegangsdrempel |
| Speciale waarschuwingen | Duidelijkere communicatie tijdens gameplay |

De daadwerkelijke klantwaarde wordt verder onderzocht met gebruikersproeven en feedback.

---

## 05 | Backendfunctionaliteit — Dynamic Wave Director

De Dynamic Wave Director is verantwoordelijk voor het samenstellen van opeenvolgende waves.

Het systeem gebruikt lokale programmaregels en willekeurige generatie. Tijdens het spelen is geen externe AI-service nodig.

### Invoer

- Huidig wave-nummer.
- Beschikbare vijandtypes.
- Willekeurig gegenereerde waarden.
- Het aantal verschenen en actieve vijanden.
- Vastgelegde spelregels en moeilijkheidsgrenzen.

### Verwerking

Het spelmodel bepaalt op basis van het wave-nummer hoeveel vijanden gegenereerd moeten worden, welk type wave actief is en hoe snel vijanden verschijnen.

De belangrijkste onderdelen zijn:

- `_begin_wave()` — voorbereiden van een nieuwe wave.
- `_roll_enemy_kind()` — selecteren van vijandtypes.
- `_spawn_enemy()` — genereren van vijanden.
- `advance_wave()` — verwerken van de voortgang naar een volgende wave.

### Uitvoer

| Variabele | Functie |
|---|---|
| `wave_target` | Doelaantal vijanden |
| `wave_directive` | Richtlijn of titel van de wave |
| `spawn_interval` | Tijd tussen spawnmomenten |
| `wave_burst` | Aantal vijanden per spawnmoment |

De gegenereerde informatie wordt gebruikt door het spelmodel en weergegeven in de gebruikersinterface.

### Voorbeeld van een programmaregel

`var base_target := mini(185, 5 + wave * 2)`

Deze regel berekent het basisaantal vijanden en begrenst dit op maximaal 185.

| Wave | Berekening | Basisaantal |
|---:|---|---:|
| 1 | 5 + 1 × 2 | 7 |
| 4 | 5 + 4 × 2 | 13 |
| 6 | 5 + 6 × 2 | 17 |
| 10 | 5 + 10 × 2 | 25 |

Aanvullende programmaregels bepalen vervolgens het uiteindelijke aantal vijanden.

### Uitzonderingssituaties

Iedere vijfde wave gebruikt bijzondere boss-logica.

Swarm-waves worden afzonderlijk bepaald en mogen niet tegelijkertijd als boss-wave behandeld worden.

Wave 10 bevat daarnaast speciale logica voor een vertraagde boss-spawn.

---

## 06 | Technische architectuur

Crumbageddon is opgebouwd uit afzonderlijke onderdelen voor spelregels, spelstatus en presentatie.

| Bestand | Verantwoordelijkheid |
|---|---|
| `game_root.gd` | Gebruikersinterface, besturing, weergave en aanroepen van spellogica |
| `run_model.gd` | Spelstatus, gevechten, upgrades en wavegeneratie |
| `game_rules.gd` | Vaste spelregels, eigenschappen en constanten |
| `project.godot` | Configuratie van het Godot-project |

### Gebruikte technologieën

- **Godot Engine** — ontwikkeling en uitvoering.
- **GDScript** — programmering van de spelregels.
- **Git** — versiebeheer.
- **GitHub** — samenwerking en documentatie.
- **GitHub Pages** — publicatie van de webdemo.

### Ontwerpkeuze

Door de spelregels te scheiden van de visuele presentatie ontstaat een duidelijkere en beter onderhoudbare architectuur.

Hierdoor kunnen veranderingen aan de moeilijkheid, vijanden en upgrades afzonderlijk worden ontwikkeld zonder de volledige gebruikersinterface opnieuw te bouwen.

---

## 07 | Ontwikkeling en verbetering

### Eerste versie

De eerste versie bevatte een werkende wave-overgang, vijandgeneratie en weergave van de actuele wave-richtlijn.

[Bekijk de eerste vastgelegde codeversie](https://github.com/wiepskie67/Indie-Game-BV/commit/b7d4844b9eb69fa4606affaa488d6a1fcb0b7025)

### Verbeterde versie

De huidige versie bevat uitgebreidere communicatie rondom bijzondere waves.

Bij swarm-waves en boss-waves worden speciale waarschuwingen weergegeven, waaronder:

- HORDE INCOMING!
- BOSS INCOMING!

De vertraagde boss-spawn van wave 10 wordt afzonderlijk behandeld, zodat de waarschuwing op het juiste moment verschijnt.

Deze verbetering heeft als doel de gameplay begrijpelijker te maken en spelers beter voor te bereiden op bijzondere uitdagingen.

[Bekijk de technische verbetering en het bijbehorende bewijs](https://github.com/wiepskie67/Indie-Game-BV/issues/12#issuecomment-7412409245)

## 08 | Kwaliteitscontrole en tests

De werking van de gekozen functie wordt gecontroleerd aan de hand van gewone situaties en uitzonderingssituaties.

| Test | Situatie | Verwachte uitvoer |
|---|---|---|
| T01 | Normale wave 4 | Reguliere vijandgeneratie |
| T02 | Boss-wave 5 | Boss-waarschuwing |
| T03 | Swarm-wave 6 | Horde-waarschuwing |
| T04 | Begin wave 10 | Geen onmiddellijke boss-waarschuwing |
| T05 | Wave 10 na 12 seconden simulatietijd | Boss verschijnt met waarschuwing |
| T06 | Speler overlijdt | Game-overmodus |

Deze tabel beschrijft de verwachte resultaten. De daadwerkelijke testresultaten en hertests worden vastgelegd door Kwaliteit in de bijbehorende hoofdissues.

- [Eerste tests](https://github.com/wiepskie67/Indie-Game-BV/issues/11)
- [Verbetering en hertests](https://github.com/wiepskie67/Indie-Game-BV/issues/12)

---

## 09 | Verdienmodel

Het beoogde verdienmodel van Indie Game BV is de verkoop van Crumbageddon via itch.io.

| Onderdeel | Uitwerking |
|---|---|
| Product | Crumbageddon: Last Lunch |
| Verdienmodel | Eenmalige aankoop |
| Voorgestelde verkoopprijs | €1,49 |
| Distributieplatform | Itch.io |
| Demonstratie | Webversie via GitHub Pages |
| Doelgroep | Liefhebbers van indie- en roguelike-games |

De verkoopprijs is een voorstel. Daadwerkelijke betalingsbereidheid en verkoopresultaten zijn nog niet vastgesteld.

---

## 10 | Development team

| Teamlid | Rol | Verantwoordelijkheid |
|---|---|---|
| [wiepskie67](https://github.com/wiepskie67) | Manager | Planning, integratie en samenwerking |
| [kuba-op-de-app](https://github.com/kuba-op-de-app) | Product | Functieontwerp, ontwikkeling en verbetering |
| [Nick45321](https://github.com/Nick45321) | Kwaliteit | Testplan, tests en kwaliteitscontrole |
| [micha411](https://github.com/micha411) | Marketing | Klantonderzoek, gebruikersproeven en klantwaarde |

## 11 | SE 2 — Projectdocumentatie

Alle belangrijke ontwerpkeuzes, rolbijdragen, ontwikkelingen en bewijsstukken worden vastgelegd in de volgende hoofdissues.

| Fase | Hoofdissue | Verantwoordelijke |
|---|---|---|
| D | [Klantvraag en ontwerp](https://github.com/wiepskie67/Indie-Game-BV/issues/10) | Marketing |
| E | [Bouw en eerste tests](https://github.com/wiepskie67/Indie-Game-BV/issues/11) | Manager |
| I | [Verbetering en hertests](https://github.com/wiepskie67/Indie-Game-BV/issues/12) | Product |
| M | [Uitleg en samenwerking](https://github.com/wiepskie67/Indie-Game-BV/issues/13) | Kwaliteit |

### Technisch bewijs — Product

| Onderdeel | Bewijs |
|---|---|
| B — Functieontwerp | [Ontwerpdocumentatie](https://github.com/wiepskie67/Indie-Game-BV/issues/10#issuecomment-7515546276) |
| F — Eerste versie | [Implementatie](https://github.com/wiepskie67/Indie-Game-BV/issues/11#issuecomment-7515947616) |
| I — Verbetering | [Technische verbetering](https://github.com/wiepskie67/Indie-Game-BV/issues/12#issuecomment-7412409245) |
| N — Regel uitleggen | [Technische uitleg](https://github.com/wiepskie67/Indie-Game-BV/issues/13#issuecomment-7592579078) |

## 12 | Broncode en demonstratie

- [GitHub-repository](https://github.com/wiepskie67/Indie-Game-BV)
- [Gamecode](https://github.com/wiepskie67/Indie-Game-BV/blob/main/game_root.gd)
- [Projectbestand en bewijsstukken](https://github.com/wiepskie67/Indie-Game-BV/issues/12)
- [Speelbare webdemo](https://wiepskie67.github.io/Indie-Game-BV/crumbageddon-web/)

## 13 | Toekomstige ontwikkeling

Mogelijke uitbreidingen van Crumbageddon zijn:

- Wavegeneratie gebaseerd op de gezondheid en speelstijl van de speler.
- Uitgebreidere automatische tests.
- Verdere balansverbeteringen.
- Meer variatie in wapens en vijanden.
- Verdere optimalisatie voor mobiele apparaten.
- Publicatie en verkoop via itch.io.

---

**CRUMBAGEDDON: Last Lunch**

Developed by Indie Game BV · Godot & GDScript · 2026

*Survive the waves. Upgrade your arsenal. Fight for your last lunch.*

[PLAY NOW](https://wiepskie67.github.io/Indie-Game-BV/crumbageddon-web/) | [SOURCE CODE](https://github.com/wiepskie67/Indie-Game-BV) | [PROJECT ISSUES](https://github.com/wiepskie67/Indie-Game-BV/issues)
