# GNOME-ääni: Genelec, SteelSeries ja vinyylisoitin

PC → USB → Arctis Pro Wireless → langattomat kuulokkeet tai LINE OUT →
Genelec 6010A L/R. Kaiuttimet käyttävät samaa Game-lähtöä. Tukiasema hoitaa
fyysisen vaihdon. Valitse PC, Flat, DTS pois ja ChatMix keskelle.

Pidä Genelecien LEVEL aluksi pienenä ja samana. Nosta varovasti niin, että
GNOMEn 70–80 % vastaa kovinta normaalia kuuntelua. Aloita Bass Tilt OFF
(seinän lähellä kokeile −2 dB). Kokeile pöytäkorjausta, jos laite tarjoaa
sen. Tarkista kytkimet takapaneelista.

## Käyttöönotto

Moduuli on käytössä [linux-koneella](../../linux/README.md). NixOS tuo
`../modules/desktop-audio`-hakemiston ja Home Manager tuo saman hakemiston
`home.nix`-tiedoston. Tarkista muilla koneilla laitenimet ja portit ensin.

`default.nix` tuo PipeWire- ja WirePlumber-perusasetukset tiedostosta
`../sound.nix` ja asettaa 48 kHz:n näytteenottotaajuuden, laitenimet ja
prioriteetit. Puskurit ja suspend ovat oletuksilla. `pulseaudio` tuo pactl:n;
palvelin on PipeWire. Mukana ovat myös alsa-utils, qpwgraph, pavucontrol ja jq.
`home.nix` hallitsee pwvucontrolia, EasyEffectsiä, GNOMEn dconf-asetuksia
ja käyttäjän komentoja. Näissä flake-kohteissa ei ole nimeä `joonas-linux`.

Aktivoi vain hyväksynnän jälkeen repositorion juuresta:

```sh
sudo nixos-rebuild switch --flake .#linux --impure
home-manager switch --flake .#joonas@linux
```

Kirjaudu uudelleen ja aja kerran `arctis-setup`. Se valitsee kortin
Chat Output + Game Output + Chat Input -profiilin ja asettaa Game- ja
mikrofonioletukset muuttamatta voimakkuutta. WirePlumberin vanhat tallennetut
valinnat ohittavat prioriteetit. Tarkista `wpctl status`. Valitse Discordiin
SteelSeries Chat ja SteelSeries Microphone, peleille Game. Käytä GNOMEn
liukusäädintä ja medianäppäimiä; yli 100 % on poistettu GNOMEsta.

Avaa GNOMEn sovellushausta `pwvucontrol`. Valitse lähtölaitteista
oletusulostulo ja säädä toistonäkymässä käynnissä olevien sovellusten
voimakkuuksia. Genelecit ja kuulokkeet jakavat Game-lähdön.

| Super + Alt + | Toiminto |
|---|---|
| 1 | Genelec – Reference, käynnistysprofiili, tyhjä efektiketju |
| 2 | Genelec – Music, parametrinen EQ, kaikki vahvistukset 0 dB |
| 3 | Genelec – Gaming, stereo ilman lisäefektejä |
| 4 | Arctis Pro Wireless, oma tasainen parametrinen EQ |
| V | Vinyylin kuuntelu päälle/pois |

Tukiaseman HID-laitteet (1038:1290 ja 1038:1294) ovat vain rootin
luettavissa. Luotettavaa virtatilaa ei voitu todentaa, joten valitse EQ
käsin. Tarkista `easyeffects -a output`. Tallenna omat säädöt uudella
nimellä; hallitut JSON-tiedostot ovat vain luettavia. Jätä korostuksille
tilaa laskemalla tulovahvistusta, tarvittaessa lisää limiter viimeiseksi.
Älä siirrä huonekorjausta kuulokkeille.

## Vinyyli

Soitin → Yamaha AX-640 PHONO → REC OUT (valitse PHONO tallennuslähteeksi)
→ RCA–3,5 mm stereo → emolevyn LINE IN. Yamaha tekee RIAA-korjauksen.
Älä käytä mikrofonituloa tai kytke PC:n lähtöä takaisin tähän reittiin.
Valitse pavucontrolin tulolaitteista ALC892:n **Line In**. Sama äänilähde
palvelee myös mikrofoniliitäntöjä: pelkkä laitteen nimi ei varmista porttia.

```sh
vinyl on
vinyl volume 50
vinyl status
vinyl off
vinyl toggle
```

`vinyl.sh` käyttää yhtä käyttäjän systemd-palvelua ja
pw-loopbackia (stereo, 50 ms:n pyyntö). Se ei käynnisty kirjautuessa.
Ääni menee suoraan Gameen muiden sovellusten rinnalle. `volume` säätää
vain käynnissä olevaa vinyylivirtaa (0–100). Portin on oltava kytketty ja
aktiivinen. Valvonta reagoi porttimuutoksiin jälkikäteen: sammuta kuuntelu
ennen kaapelin irrotusta tai tulon vaihdosta.

## Testit ja vianmääritys

- PipeWire 1.6.6, WirePlumber 0.5.14, EasyEffects 8.2.4. Diagnostiikassa
  Game oli 16-bit/48 kHz stereo. Chat ja mikrofoni olivat pois käytöstä
  Game-only-profiilissa. Oletukset olivat HDMI ja Razer Kiyo Pro.
- `git diff --check`, `nix flake check` sekä NixOS- ja Home Manager -koonnit
  käyttäjänä onnistuivat. Erillisessä PipeWire-istunnossa EasyEffects latasi
  kaikki neljä profiilia komentoriviltä. `vinyl status` palautti off ja
  `vinyl on` esti etumikrofonin kuuntelun LINE INin ollessa irti.
- NixOS ja Home Manager aktivoitiin. `arctis-setup` onnistui: Game oli
  oletuslähtö (38 %), Chat erillinen (33 %) ja SteelSeries Microphone
  oletustulo. Reference latautui, GNOMEn viisi pikanäppäintä näkyivät
  asetuksissa ja `vinyl status` palautti off.
- Testaa pienellä voimakkuudella GNOMEn vasen/oikea,
  medianäppäimet sekä kuulokkeet päällä että pois, Discordin mikrofoni,
  ChatMix ja pelit. Tarkista qpwgraphilla Chat-reitti ja `pw-top`-komennolla
  kasvavat ERR-laskurit. Kuuntelulaatua ja tukiaseman vaihtoa ei ole testattu.
- Kokeile pikanäppäimet, vinyylin molemmat kanavat ja oma voimakkuus,
  samanaikainen PC-ääni ja uudelleenkäynnistyksen jälkeen oletukset sekä
  `vinyl status`. Nämä testit vaativat aktivoidun istunnon ja kytketyn soittimen.
- USB-katkoksen jälkeen: `vinyl off`, kytke tukiasema, `arctis-setup`,
  varmista Line In ja aja `vinyl on`. Katso tarvittaessa
  `journalctl --user -u vinyl -u easyeffects -b` ja `pactl list cards`.
