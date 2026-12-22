# Elevator Sim

**Un edificio vuoto, un ascensore, tutti i suoi segreti.**

Simulatore in prima persona di un ascensore a fune con sala macchina. L'impianto elettrico e la meccanica sono calcolati davvero: ogni filo, contatto, fune e vite può essere misurato, regolato, tagliato, rotto e riparato, e l'ascensore si comporta di conseguenza.

*First-person traction lift simulator for Windows, made with Godot: every wire, contact, rope and bolt can be measured, adjusted, sabotaged and repaired. The game is in Italian.*

![Atrio del piano terra con la cabina aperta](docs/img/atrio.jpg)

| | |
|---|---|
| ![Sala macchina](docs/img/sala-macchina.jpg) | ![Quadro di manovra con la scheda del componente](docs/img/quadro.jpg) |
| ![Tetto della cabina e funi](docs/img/tetto-cabina.jpg) | ![L'edificio visto da fuori](docs/img/edificio.jpg) |

> [!WARNING]
> È un gioco. Non usare nulla di quanto vedi qui su un ascensore vero: escludere le sicurezze può uccidere.

## Indice

- [Caratteristiche](#caratteristiche)
- [Scaricare e giocare](#scaricare-e-giocare)
- [Comandi](#comandi)
- [Da dove cominciare](#da-dove-cominciare)
- [Cose da provare](#cose-da-provare)
- [Codici di errore](#codici-di-errore)
- [Compilare dai sorgenti](#compilare-dai-sorgenti)
- [Struttura del progetto](#struttura-del-progetto)
- [Prove automatiche](#prove-automatiche)
- [Rigenerare modelli, suoni e luce](#rigenerare-modelli-suoni-e-luce)
- [Limiti noti](#limiti-noti)
- [Licenza e crediti](#licenza-e-crediti)

## Caratteristiche

- **Un livello completo:** edificio a 6 fermate (T–5), scale fino al tetto, vano corsa, fossa e sala macchina, tutto percorribile a piedi.
- **332 componenti** selezionabili: motore, riduttore, freno, funi, inverter, scheda, contattori, fusibili, porte, pulsantiere, finecorsa, paracadute e altro.
- **Rete elettrica simulata:** 400 V trifase, 110 V per la catena delle sicurezze, 24 V per i comandi. Tensioni e correnti si misurano con il multimetro, i ponticelli funzionano, i cortocircuiti fanno scattare le protezioni o bruciano i componenti.
- **71 fili interni al quadro**, più quelli dell'impianto, da tagliare, scollegare e riparare uno per uno.
- **Meccanica reale:** aderenza delle funi, contrappeso, inerzia, temperature di motore, freno e riduttore, usura, limitatore di velocità e paracadute.
- **Scheda di manovra** che vede l'impianto solo attraverso i propri ingressi: si può ingannare, proprio come una vera.
- **9 attrezzi:** mani, cacciavite, chiave inglese, tronchese, multimetro, ponticelli, chiave triangolare, ricambi, oliatore.
- **Salvataggio** dell'impianto, con tutti i guasti e le modifiche.

## Scaricare e giocare

1. Apri la pagina **Releases** del repository e scarica lo zip per Windows.
2. Estrailo e avvia `ElevatorSim.exe`. Non serve installare nulla.
3. Al primo avvio Windows può mostrare un avviso di SmartScreen, perché il file non è firmato. Se l'hai scaricato da qui, scegli **Ulteriori informazioni → Esegui comunque**.

**Requisiti:** Windows a 64 bit, una scheda grafica compatibile con Vulkan (consigliata una dedicata) e circa 500 MB di spazio. Il gioco è stato provato su Windows 11; i requisiti minimi non sono stati misurati.

**Se va a scatti**, apri *Opzioni* e riduci nell'ordine: qualità grafica, luce indiretta e riflessi, risoluzione 3D.

Salvataggio e opzioni si trovano in `%APPDATA%\Godot\app_userdata\Elevator Sim`.

## Comandi

| Tasto | Azione |
|---|---|
| `W` `A` `S` `D`, mouse | Muoversi e guardare |
| `Maiusc` / `Ctrl` / `Spazio` | Correre / abbassarsi / saltare |
| Clic sinistro o `E` | Azione principale dell'attrezzo (da tenere premuto per pulsanti e volantino) |
| Clic destro o `Q` | Seconda azione |
| `1`–`9` o rotella | Cambiare attrezzo |
| `F` | Scheda del componente: misure, regolazioni e interventi |
| `Tab` | Diagnostica dell'impianto |
| `T` | Torcia |
| `H` | Nascondere l'interfaccia |
| `F1` | Elenco dei comandi |
| `F5` / `F9` | Salvare / ricaricare |
| `Esc` | Pausa |

## Da dove cominciare

1. Chiama l'ascensore dal piano terra e fai una corsa normale.
2. Sali a piedi fino in cima alle scale ed entra in **sala macchina**.
3. Apri il **quadro**, guarda un componente e premi `F` per vedere che cosa puoi farci.
4. Tieni aperta la diagnostica con `Tab` mentre provi: mostra velocità, temperature, tensione della catena e stato del paracadute.

Se hai combinato un disastro, *Esc → Ripristina tutto l'impianto* ripara ogni cosa, ma annulla anche le tue modifiche.

## Cose da provare

<details>
<summary><b>Portare l'ascensore da 1 a 2,5 m/s</b></summary>

| Componente | Regolazione | Valore |
|---|---|---|
| Limitatore di velocità | Intervento elettrico | 3,5 m/s |
| Limitatore di velocità | Intervento meccanico | 4,0 m/s |
| Inverter | Frequenza massima | 130 Hz |
| Scheda di manovra | Velocità nominale VKN | 2,5 m/s |
| Zavorra in cabina | Pesi da 100 kg | 3 |

Regola per primo il limitatore, altrimenti scatta e ferma tutto con E01. I pesi servono perché ad alta frequenza il motore perde coppia: con la cabina vuota, in discesa, non riesce a sollevare il contrappeso.
</details>

<details>
<summary><b>Viaggiare con una porta di piano aperta</b></summary>

Nel quadro, metti un ponticello fra i morsetti **K12** e **K18**: la scheda crede che tutte le porte di piano siano chiuse. Le porte della cabina, invece, vengono controllate anche in un altro modo.
</details>

<details>
<summary><b>Tagliare le funi</b></summary>

Tagliandole tutte e cinque, il paracadute blocca la cabina sulle guide. Per una caduta vera bisogna prima metterlo fuori uso: smonta entrambi i cunei, taglia la fune del limitatore oppure rompi il leveraggio.
</details>

<details>
<summary><b>Rimettere in servizio l'ascensore dopo un intervento del paracadute</b></summary>

1. Se le funi sono tagliate, sostituiscile.
2. In sala macchina apri il freno con la leva e gira il volantino verso l'alto finché i cunei si liberano, poi richiudi il freno.
3. Riarma il limitatore, quindi il suo contatto **KBV**.
4. Sul tetto della cabina riarma il contatto **KF**.
</details>

<details>
<summary><b>Altre idee</b></summary>

- Invertire due fasi del motore.
- Svuotare l'olio del riduttore e continuare a viaggiare.
- Spostare di qualche centimetro un magnete di piano.
- Collegare il motore direttamente alla rete, senza inverter.
- Svitare i bulloni del basamento dell'argano.
</details>

## Codici di errore

| Codice | Significato |
|---|---|
| E01 | Catena delle sicurezze aperta in marcia |
| E02 | Freno non aperto |
| E03 | Motore surriscaldato |
| E04 | Guasto dell'inverter |
| E05 | La porta non si chiude |
| E06 | Zona di piano non rilevata |
| E07 | Contattore non conforme |
| E08 | Velocità anomala o encoder guasto |
| E09 | Tempo di corsa superato |
| E10 | La porta non si apre |
| E11 | Catena delle sicurezze aperta a cabina ferma |
| E12 | Sovraccarico |

Con **E11**, i LED sulla scheda indicano dove cercare. Conta il primo spento:

| Primo LED spento | Dove guardare |
|---|---|
| KNE | Pulsanti di STOP, limitatore, paracadute, finecorsa, fusibile da 110 V |
| KV | Porte di piano e relative serrature |
| KTC | Porte della cabina |

Il pulsante RESET cancella l'errore dalla scheda, ma i contatti di sicurezza scattati vanno riarmati a mano.

## Compilare dai sorgenti

Serve [Godot 4.8](https://godotengine.org/download/archive/) (versione standard, senza .NET).

**Avviare il progetto**

1. Clona il repository.
2. In Godot scegli *Importa* e seleziona `project.godot`. La prima importazione delle texture richiede qualche minuto.
3. Premi `F5`.

**Creare l'eseguibile**

1. In Godot apri *Editor → Manage Export Templates* (gestione dei modelli di esportazione) e installa quelli della versione 4.8.
2. Dalla cartella del progetto:

```bash
mkdir build
godot --headless --path . --export-release "Windows Desktop" build/ElevatorSim.exe
```

Il risultato è un unico file di circa 500 MB. La cartella `build/` è esclusa da Git.

## Struttura del progetto

```text
sim/            simulazione, indipendente dalla grafica
  net.gd        rete elettrica
  sim.gd        componenti, meccanica, temperature, guasti, salvataggio
  board.gd      logica della scheda di manovra
  part.gd       singolo componente
game/           gioco: livello, giocatore, interfaccia, menu, suoni, materiali
assets/         modelli, texture, suoni, luce indiretta precalcolata
tools/          script che generano modelli (Blender) e suoni (Python)
tests/          prove automatiche
docs/           immagini di questa pagina
```

## Prove automatiche

Gli script sono in Bash; su Windows si possono usare con Git Bash. Se Godot non è nel `PATH`, indicane il percorso con la variabile `GODOT`.

```bash
export GODOT="/percorso/di/godot"

bash tests/check.sh              # tutti gli script si compilano?
bash tests/run_tests.sh          # 32 scenari di simulazione, senza grafica
bash tests/playtest.sh           # partite simulate: corsa, scale, porte, manomissioni, caduta...
bash tests/playtest.sh leak      # la memoria resta stabile?

EXE="$PWD/build/ElevatorSim.exe" bash tests/playtest.sh   # le stesse prove sull'eseguibile
```

## Rigenerare modelli, suoni e luce

Non serve per giocare né per compilare: i file sono già inclusi.

```bash
# modelli 3D (Blender 4.5): building, car, doors, machine, panel, props, shaft
blender --background --factory-startup -P tools/blender/building.py

# suoni (Python con numpy)
python tools/make_sounds.py

# luce indiretta, da ricalcolare se cambia l'edificio (richiede la scheda grafica)
godot --path . -- --bake 256
```

## Limiti noti

- Solo Windows a 64 bit e solo in italiano.
- Un solo livello e un solo impianto.
- L'eseguibile non è firmato digitalmente.

Per segnalare un problema apri una *Issue* indicando che cosa stavi facendo, l'eventuale codice di errore e la tua scheda grafica.

## Licenza e crediti

Codice, modelli e suoni sono distribuiti con [licenza MIT](LICENSE).

- **Texture:** [ambientCG](https://ambientcg.com), CC0.
- **Cielo:** [Poly Haven](https://polyhaven.com), CC0, di Greg Zaal e Jarod Guest.
- **Motore:** [Godot Engine](https://godotengine.org), licenza MIT.

L'elenco completo, con le licenze dei componenti di Godot, è in [THIRD_PARTY_NOTICES.txt](THIRD_PARTY_NOTICES.txt).

"Shipler" è un marchio di fantasia. Il progetto non è affiliato ad alcun costruttore di ascensori.
