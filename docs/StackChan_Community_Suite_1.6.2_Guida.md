# StackChan Community Suite 1.6.2 — Guida e modifiche Prisma

Ultimo aggiornamento: 20 dicembre 2026

Questa guida raccoglie setup, configurazione, modalità AI, modifiche firmware e procedure di recupero per lo StackChan M5Stack CoreS3 con **StackChan Community Suite 1.6.2** e le patch applicate.

> **Nota**: il progetto deriva da [NicolasChicunque/StackChan](https://github.com/NicolasChicunque/StackChan) (licenza GPL-3.0) e dalle dipendenze upstream (XiaoZhi ESP32, esp-ml307, ESP-IDF). Non è un firmware ufficiale M5Stack. Le modifiche sono pubblicate nel repository [prismadigitale/stackchan-prisma-community-suite](https://github.com/prismadigitale/stackchan-prisma-community-suite).

---

## 1. File in questa cartella

| File | Descrizione |
|---|---|
| `stackchan-community-suite-1.6.2-merged.bin` | Immagine completa (bootloader + partizioni + app + assets) da flashare a `0x0`. **Cancella configurazione, Wi‑Fi, API key e NVS.** |
| `stackchan-community-suite-1.6.2-clean-app.bin` | Solo applicazione (`0x20000`). Aggiornamento senza perdere Wi‑Fi, API key e impostazioni NVS. |
| `stackchan-backup.json` | Export della configurazione Web Setup (senza segreti in chiaro). |
| `vecchie-build/` | Build intermedie usate durante il debug (non necessarie). |
| `logs/` | Log di boot di esempio. |


### Checksum SHA-256

```text
174b65f28e8617166f7593356a5da149ac3239b16deb8a12bae71b307cf85695  stackchan-community-suite-1.6.2-clean-app.bin
700c128dacb4fa3fe3b1e75f37084eebcb2da6d245420ac76cc3dcf370db9cdf  stackchan-community-suite-1.6.2-merged.bin
```

---

## 2. Hardware e architettura

- **Dispositivo**: M5Stack StackChan (CoreS3, ESP32-S3, 16 MB flash, 8 MB PSRAM, display 320×240, camera GC0308, servo, LED RGB, touch FT6336).
- **Base firmware**: Community Suite 1.6.2 (fork di StackChan/M5Stack con launcher, app, Web Setup e integrazione XiaoZhi).
- **App principali**:
  - **VOICE** (`app_voice`): Gemini Live API diretta via WebSocket (`BidiGenerateContent`), audio bidirezionale nativo; richiede una API key Gemini valida.
  - **AI.AGENT** (`app_ai_agent`): client XiaoZhi, utilizzabile con cloud di fabbrica (`xiaozhi.me` / `api.tenclass.net`) oppure con server self-hosted compatibile XiaoZhi.
  - **APP.CENTER**: store/OTA per firmware Community, Official o pacchetti `.bin` in `/sd/apps/`.
  - **SETUP**: configurazione dispositivo, Wi‑Fi/Web Setup, AI.AGENT, test hardware.
  - Altre app: MUSIC, ALARM, TV, SPEAKER, ecc.

### Modello / ID dispositivo

- MAC Wi‑Fi: `dc:b4:d9:77:0b:80` (esempio, può variare)
- UUID dispositivo usato da XiaoZhi: visibile nei log come `Client-Id` (es. `bdb958c2-142b-42e2-a6eb-66065f7238df`)
- Nome robot predefinito: `Scatolotto` (configurabile in Web Setup → Device)

---

## 3. Flash del firmware

### 3.1 Prerequisiti

- PC Linux con `esptool` (incluso in PlatformIO/ESP-IDF o installabile con `pip install esptool`).
- Cavo USB‑C dati collegato alla porta USB dello StackChan.
- Porta seriale tipicamente `/dev/ttyACM0` o `/dev/ttyACM1`.

Per entrare in **download mode**:
- scollegare/riavviare tenendo premuto il tasto di boot/RST secondo M5Stack, oppure
- usare `esptool --before default-reset` (se il dispositivo è già collegato in modalità normale);
- se il dispositivo resta in `DOWNLOAD(USB/UART0)`, premere una volta rapida **RST** per avviare il firmware.

### 3.2 Flash completo (immagine merged) — cancella NVS

```bash
esptool --chip esp32s3 -p /dev/ttyACM0 -b 460800 \
  --before default-reset --after hard-reset \
  write-flash --flash-mode dio --flash-size 16MB --flash-freq 80m \
  0x0 stackchan-community-suite-1.6.2-merged.bin
```

### 3.3 Aggiornamento solo app — conserva NVS/Wi‑Fi/API key

```bash
esptool --chip esp32s3 -p /dev/ttyACM0 -b 460800 \
  --before default-reset --after hard-reset \
  write-flash --flash-mode dio --flash-size 16MB --flash-freq 80m \
  0x20000 stackchan-community-suite-1.6.2-clean-app.bin
```

Dopo il flash, se il dispositivo non riparte, premere una volta rapida **RST** (non tenerlo premuto: si rientrerebbe in download mode).

### 3.4 Backup e ripristino NVS

```bash
# Backup NVS (0x9000, 16 KB)
esptool --chip esp32s3 -p /dev/ttyACM0 read-flash 0x9000 0x4000 nvs-backup.bin

# Ripristino
esptool --chip esp32s3 -p /dev/ttyACM0 write-flash 0x9000 nvs-backup.bin
```

> Non condividere backup NVS o file di configurazione contenenti API key.

### 3.5 Recupero firmware ufficiale M5Stack

In caso di problemi, il firmware ufficiale StackChan è disponibile in **M5Burner** come **StackChan-UserDemo**. In alternativa si può riflashare un'immagine merged ufficiale a `0x0`: cancella NVS e ripristina lo stato di fabbrica.

---

## 4. Primo avvio e Web Setup

### 4.1 Avvio

Al primo avvio dopo un flash merged si presenta la schermata **Welcome**:
- **Start**: configurazione guidata / Web Setup;
- **Use Offline**: avvia il launcher senza configurare la rete. Attenzione: imposta `offline_mode=true`; non sceglierlo se poi si vuole usare la rete senza riconfigurare.

Dopo la configurazione il robot si avvia sul **launcher** (griglia app, avatar, status bar).

### 4.2 Aprire Web Setup (riconfigurare Wi‑Fi, API key, AI.AGENT)

Dal launcher:
1. Apri **SETUP**.
2. Tocca **Wi‑Fi & Web Setup**.
3. Lo schermo mostra:
   - **modalità LAN** se la Wi‑Fi è già connessa: URL `http://<IP_ROBOT>/?t=<TOKEN>` e QR code;
   - **modalità SoftAP** se la Wi‑Fi non è connessa: hotspot del robot e QR per unirsi da telefono.

#### Modalità LAN (consigliata)

- Il PC/telefono deve essere sulla **stessa rete Wi‑Fi** del robot.
- Apri nel browser:
  ```text
  http://192.168.0.104/?t=TOKEN
  ```
  (l'IP può cambiare; usa quello mostrato sullo schermo).
- **Usa `http://`**, non `https://`: la porta 443 è chiusa. Se Chrome/Vivaldi forza HTTPS, disattiva “Usa sempre connessioni sicure” o autorizza il sito HTTP.
- Se apri l'URL senza token, il portale mostra “Authorize”: tocca il pulsante **Authorize** sullo schermo del robot entro pochi secondi e ricarica la pagina.
- Il token dura 10 minuti circa; se scade, riapri `SETUP → Wi‑Fi & Web Setup` e riscansiona il QR.
- Se l'IP non è noto: guarda lo schermo, oppure dalla rete cerca il MAC del robot (`ip neigh | grep dc:b4`, `nmap -sn 192.168.0.0/24`).

#### Modalità SoftAP (senza rete)

- Il robot crea un hotspot **aperto** (senza password) chiamato `<nome_robot>-<ultime_cifre_MAC>` (es. `Scatolotto-0B80`).
- Il PC senza scheda Wi‑Fi **non può collegarsi** all'hotspot: usa il telefono.
- Dal telefono: inquadra il QR (unisce automaticamente all'hotspot) oppure connettiti a mano, poi apri `http://192.168.4.1/`.
- Se il telefono avvisa “senza Internet”, scegli di mantenere la connessione.
- Compila Wi‑Fi (solo 2.4 GHz, WPA2), poi **Save & Connect**.
- Attendi `WI-FI VERIFIED!`; il robot passa sulla rete di casa. Tocca **Continue**.
- Evita il pulsante **Use Offline** in questa schermata: imposta `offline_mode=true` e al boot il launcher non inizializza la Wi‑Fi.

#### Come uscire da `offline_mode`

Nel Web Setup → **Wi‑Fi** seleziona la rete di casa e usa **Switch Wi‑Fi** (oppure inserisci SSID/password e salva): l'operazione azzera `offline_mode`.

### 4.3 Schede del Web Setup

| Scheda | Contenuto |
|---|---|
| **Device** | Nome robot, avatar, status bar, luminosità, volume, timezone. |
| **Wi‑Fi** | Reti salvate, scansione, `Switch Wi‑Fi`, `offline_mode`. |
| **Voice & AI** | Gemini API key, modello Live, voce, pitch, mic sensitivity, Google Search, personalità. |
| **AI.AGENT** | URL OTA personalizzato per XiaoZhi (novità Prisma): vuoto = cloud di fabbrica, URL = server self-hosted. |
| **TV / Music** | Impostazioni app multimediali. |
| **Backup & SD** | Export/import configurazione, reboot remoto. |
| **App Center / Apps** | Gestione app e sorgenti firmware. |

### 4.4 Impostazioni Voice & AI consigliate

- **Gemini API Key**: incolla la chiave (viene salvata in NVS e mostrata solo mascherata).
- **Model**: `gemini-3.8-live` (o altro modello **Live/native-audio** disponibile; non usare `gemini-2.5-flash-lite`/`gemini-2.5-flash` testuali: non funzionano con VOICE).
- **Google Search**: lascialo **disattivato** sul piano gratuito (vedi §5).
- **Pitch %**: 100 (le build Prisma correggono il drain del buffer; 99 non è più necessario).
- **Mic Sensitivity**: 75–85.
- **Personalità**: prompt breve (2–4 righe), es. “Rispondi in italiano, breve e colloquiale, massimo 2 frasi”.

---

## 5. VOICE (Gemini Live) — limiti e comportamento

VOICE usa la **Gemini Live API** (`BidiGenerateContent`) via WebSocket diretto: non c'è STT→LLM→TTS separato. Conseguenze:

- I modelli compatibili sono quelli **Live/native-audio** (`gemini-3.8-live`, `gemini-3.1-flash-live-preview`, `gemini-2.5-flash-native-audio-preview-12-2025`, ecc.).
- Il **piano gratuito** ha limiti bassi su richieste e sessioni concorrenti: errori **429 TooManyRequests** e **409 Conflict** visibili in Google AI Studio → Uso.
- **Google Search grounding** non è disponibile senza billing/quota dedicata: il tool `googleSearch` fa chiudere la sessione con errore quota (`1011 You exceeded your current quota`). Tenere **Google Search OFF**.
- Le richieste fallite consumano quota. Il firmware Prisma ora:
  - tenta Google Search una sola volta per boot e poi lo salta;
  - evita connessioni doppie;
  - non fa retry immediati distruttivi.
- Una sessione Live riuscita resta una sola richiesta per tutta la conversazione (non una per frase). Chiudere/riaprire VOICE o andare in SLEEP crea una nuova richiesta.
- Il limite giornaliero si resetta a mezzanotte Pacific (~09:00 Italia). Per uso intensivo: abilitare billing (Tier 1) o usare pipeline a turni (vedi §6/§8).
- **Non** applicare a VOICE i suggerimenti per `gemini-2.5-flash-lite`/“push-to-talk”/“history”: sono per architetture a turni, non per la Live API.

### Perché con `stackchan-server-ai` non c'erano gli stessi limiti

`stackchan-server-ai` (Docker) usa normalmente una pipeline a turni STT→LLM→TTS con chiamate testuali (`generateContent`): i limiti gratuiti dei modelli Flash/Lite sono molto più alti e non ci sono sessioni Live/concorrenza. Il rovescio è la dipendenza da un server sempre acceso.

---

## 6. AI.AGENT (XiaoZhi) — cloud di fabbrica e server locale

AI.AGENT è l'app XiaoZhi dentro Community Suite. Grazie alle patch Prisma supporta entrambe le modalità dalla scheda **AI.AGENT** del Web Setup.

### 6.1 Cloud di fabbrica (`xiaozhi.me`)

1. In `SETUP → Wi‑Fi & Web Setup → AI.AGENT` lascia vuoto il campo URL oppure premi **Use Factory Cloud** → **Save AI.AGENT**.
2. Chiudi il Web Setup e apri **AI.AGENT**.
3. Al primo avvio il robot mostra a schermo e pronuncia un **codice a 6 cifre** (es. `123456`) con messaggio `xiaozhi.me`. La grafica può mostrare il fumetto della versione durante il caricamento.
4. Su [xiaozhi.me](https://xiaozhi.me):
   - accedi (GitHub/Google/telefono);
   - aggiungi un dispositivo **Open Source**;
   - inserisci il codice a 6 cifre;
   - scegli il modello (Qwen real-time incluso; DeepSeek disponibile dopo login GitHub).
5. Riavvia il robot (RST breve) se non lo fa da solo.
6. Da quel momento AI.AGENT funziona su qualunque rete Wi‑Fi, senza PC.

Note:
- Il cloud di fabbrica può rispondere lentamente o chiudere la prima WebSocket: nei log si vedono timeout handshake o `WS disconnected` immediati dopo `listen start`. Basta riprovare.
- Il codice di attivazione dipende da Device-Id/Client-Id; non riutilizzare codici di altre sessioni.
- L'app non ha un tool di ricerca web nel firmware: eventuali funzioni di ricerca dipendono da cosa offre l'agente configurato su xiaozhi.me (o dal server self-hosted). Il firmware espone solo i tool MCP locali (stato dispositivo, volume, luminosità, tema, foto, testa, LED, promemoria).
- La wake word è **disattivata** nella build Prisma per evitare saturazione CPU: si usa **tap-to-talk**.

### 6.2 Server locale Docker (`stackchan-server-ai`)

Setup attuale sul PC (esempio):

- PC: `192.168.0.122`
- Docker: container `stackchan-server-stackchan-1`
- OTA/WebSocket: `http://192.168.0.122:12800/xiaozhi/ota/` → `ws://192.168.0.122:12800/xiaozhi/ws`
- Web UI server: `http://127.0.0.1:8099/`
- Token UI: `docker exec stackchan-server-stackchan-1 cat /data/settings-token`

Configurazione robot:
1. `SETUP → Wi‑Fi & Web Setup → AI.AGENT`.
2. Inserisci:
   ```text
   http://192.168.0.122:12800/xiaozhi/ota/
   ```
   e salva.
3. Chiudi il setup e apri **AI.AGENT** con PC/Docker accesi e robot sulla stessa LAN.
4. Se cambi rete/IP del PC, aggiorna l'URL nella scheda AI.AGENT. Per usarlo da reti diverse serve un server raggiungibile (VPS/Raspberry/NAS con IP pubblico o VPN/tunnel), non un IP LAN.

Attenzione alla configurazione del server locale:
- Attualmente è configurato con provider `gemini` (`gemini-2.5-flash-native-audio-latest`) e `gemini_enable_search=true` sulla stessa API key: condivide i limiti della Live API e il problema Google Search/billing. Disattiva la ricerca lato server o passa a una pipeline a turni (`gemini-2.5-flash-lite`/OpenRouter + STT/TTS) per quote più ampie.
- Il server deve restare acceso e raggiungibile dal robot; se lo spegni AI.AGENT non risponde.

### 6.3 Tap-to-talk e LED

- **Tocco schermo** in stato Idle → Connecting → Listening.
- **Tocco schermo** in Listening → chiusura sessione e ritorno a Idle (correzione Prisma).
- Il LED verde si accende solo quando la sessione è in **Listening**, dopo handshake WebSocket (1–5 s con cloud di fabbrica; <1 s in LAN con server locale).
- La luce verde breve (<1 s) indica che il server ha chiuso la connessione subito dopo l'apertura: riprovare.
- Wake word disattivata nelle build Prisma: “Scatolotto” non attiva l'ascolto.

---

## 7. Modifiche firmware Prisma rispetto a Community Suite 1.6.2

### 7.1 Modifiche a `firmware/main` (app Community)

- **`apps/app_voice/app_voice.cpp/.h`**
  - prebuffer audio 200 ms prima del playback;
  - drain corretto del buffer residuo (niente tagli a fine frase / con Pitch 100%);
  - VAD: pausa fine turno 2,2 s, massimo 20 s;
  - `esp_wifi_set_ps(WIFI_PS_NONE)` all'apertura VOICE (ripristino a chiusura);
  - cache `_search_failed`: Google Search non viene ritentato a ogni connessione dopo il primo errore quota.
- **`hal/hal_network.cpp`**
  - `esp_wifi_set_ps(WIFI_PS_NONE)` dopo la connessione Wi‑Fi (risolve latenza/loss da modem sleep).
- **`hal/config/config_registry.cpp` + `hal/web_setup/setup_portal.html`**
  - nuova sezione/scheda **AI.AGENT** con `ota_url` (NVS namespace `wifi`, chiave `ota_url`); vuoto = `CONFIG_OTA_URL` di fabbrica.
- **`hal/board/stackchan.cc`**
  - guadagno microfono ES7210 portato da 60 dB (saturo) a 27 dB.

### 7.2 Patch XiaoZhi (`firmware/patches/xiaozhi-esp32.patch`)

- **`boards/common/wifi_board.cc`**: se la Wi‑Fi è già connessa dal launcher, `WifiBoard` riusa la connessione e non aspetta 60 s andando in config mode.
- **`ota.cc` / `ota.h` / `application.cc` / `application.h`**: ripristinata visualizzazione e lettura del **codice di attivazione a 6 cifre** (prima il fork lo scartava e tentava il binding StackChan World); limite di round di attivazione aumentato.
- **`audio/audio_service.cc`**: stack dei task audio (`audio_input` 6 KB, `audio_output` 4 KB, `opus_codec` 24 KB) spostati in **PSRAM**; `opus_codec` pinnato al core 1.
- **`audio/engines/afe_audio_engine.cc`**: `audio_afe` pinnato al core 1; WakeNet/MultiNet disattivati (tap-to-talk), resta VAD WebRTC. Riduce CPU e RAM e risolve i `task_wdt` che tagliavano la voce.
- **`boards/m5stack/core-s3/cores3_audio_codec.cc`**: buffer I2S con **8 descrittori DMA (80 ms)** invece di 6.
- **`application.cc`**: preferenza **WebSocket** rispetto a MQTT/UDP quando il server lo offre; `PushPacketToDecodeQueue(packet, true)` per fare backpressure; tocco in Listening chiude la sessione e imposta `Idle` (prima restava bloccato in Listening).
- **`boards/common/esp_video.cc`, `i2c_device`, `wifi_board`**: fix ereditati dalla patch Community Suite.

### 7.3 Patch `esp-ml307` (`firmware/patches/78__esp-ml307.patch`)

- **`src/esp/esp_udp.cc`**: task `udp_receive` creato con stack in **PSRAM** (`xTaskCreateWithCaps`, 4096 byte) e priorità 6; evita `Failed to create receive task` per SRAM interna esaurita.
- **`src/web_socket.cc`**: log del codice/ragione dei frame di chiusura WebSocket.

### 7.4 Configurazione di build (`firmware/sdkconfig.defaults`)

- `CONFIG_SPIRAM_ALLOW_STACK_EXTERNAL_MEMORY=y` (stack task in PSRAM)
- `CONFIG_LWIP_UDP_RECVMBOX_SIZE=32` (coda UDP)
- `CONFIG_MBEDTLS_SSL_IN_CONTENT_LEN=8192` (TLS in SRAM ridotta; evita OOM `esp-aes` durante OTA)
- `CONFIG_MBEDTLS_SSL_OUT_CONTENT_LEN=4096`
- `CONFIG_MBEDTLS_HARDWARE_AES=y`

### 7.5 Effetto delle ottimizzazioni sulle app

- **Globali** (valgono anche per VOICE): Wi‑Fi power save off, DMA I2S 80 ms, guadagno mic 27 dB, buffer TLS 8 KB.
- **Solo AI.AGENT**: stack PSRAM dei task XiaoZhi, pinning core 1, WakeNet/AEC off, WebSocket/UDP/queue, fix attivazione e Wi‑Fi reuse.
- **Solo VOICE**: prebuffer/drain/VAD/Google Search cache descritti in §7.1.

---

## 8. Compilare da sorgente (reproducibile)

Requisiti: Linux, ESP-IDF **v6.1** (target `esp32s3`), Python 3, git, component manager ESP-IDF.

```bash
git clone https://github.com/prismadigitale/stackchan-prisma-community-suite.git
cd stackchan-prisma-community-suite/firmware

# 1. Scarica dipendenze e applica la patch XiaoZhi
python3 fetch_repos.py

# 2. Esporta ESP-IDF v6.1
source /path/to/esp-idf/export.sh

# 3. Scarica i managed components (senza compilare)
idf.py set-target esp32s3

# 4. Applica la patch al componente 78/esp-ml307
patch -d managed_components/78__esp-ml307 -p1 < patches/78__esp-ml307.patch

# 5. Configura e compila
rm -f sdkconfig sdkconfig.old
idf.py set-target esp32s3
idf.py build

# 6. Genera immagine merged
idf.py merge-bin -o stackchan-community-suite-merged.bin
```

In alternativa: `source /path/to/esp-idf/export.sh && ./scripts/build_prisma.sh`.

Output:
- `firmware/build/stack-chan.bin` (app, flash a `0x20000`)
- `firmware/build/stackchan-community-suite-merged.bin` (merged, flash a `0x0`)

> La patch `patches/xiaozhi-esp32.patch` è cumulativa: contiene sia le modifiche originali Community Suite sia quelle Prisma. La patch `78__esp-ml307.patch` va applicata dopo il download dei managed components.

---

## 9. Troubleshooting rapido

| Sintomo | Causa / soluzione |
|---|---|
| `192.168.4.1` non esiste | Con Community Suite 1.5.0 non c'è Web Setup autonomo; serve 1.6.2. In 1.6.2 SoftAP esiste solo se la Wi‑Fi non è connessa. |
| Pagina Web Setup non si apre da PC | Il PC senza Wi‑Fi non può entrare in SoftAP: usa il telefono e `http://192.168.4.1/`. In LAN usa `http://IP/?t=TOKEN`, non HTTPS. |
| “Authorize” / token | Tocca Authorize sullo schermo del robot o inserisci il token nell'URL entro 10 min. |
| `offline_mode` / launcher offline | Impostato da Use Offline. Web Setup → Wi‑Fi → Switch Wi‑Fi o reinserisci la rete. |
| VOICE mostra OFFLINE dopo aver parlato | 429/409 quota Gemini, oppure Google Search abilitato. Disattiva Search, attendi reset quota/verifica AI Studio → Limite di frequenza. |
| VOICE non capisce o taglia | Verifica quota; assicurati Pitch 100/Mic 75–85; la build include buffer/PS/PSRAM fix. |
| AI.AGENT resta sul fumetto versione | OTA/TLS lento o server irraggiungibile; riavvia. Nella build Prisma la Wi‑Fi già connessa viene riusata se `ota_url` è corretto. |
| AI.AGENT non mostra codice 6 cifre | Assicurati di usare la build Prisma (patch attivazione), scheda AI.AGENT vuota/Factory (non URL locale). |
| AI.AGENT non si attiva col tocco | Tap-to-talk: un tocco in Idle apre la sessione; attendi LED verde (1–5 s cloud, <1 s LAN). Un secondo tocco chiude. |
| AI.AGENT voce tagliata | Verifica log: `esp-aes Failed to allocate memory` o `task_wdt` indicano RAM/CPU; la build Prisma include stack in PSRAM, DMA 80 ms, WakeNet/AFE off. Se restano rari tagli con cloud di fabbrica, provare server locale o rete migliore. |
| Server locale non raggiungibile | PC/Docker accesi, stesso IP in scheda AI.AGENT, firewall, IP cambiato dopo DHCP. |
| Reboot in download mode | Premere RST una volta rapidamente. |
| Tornare al firmware M5Stack | M5Burner → StackChan-UserDemo, oppure immagine merged ufficiale (cancella NVS). |

---

## 10. Sicurezza e segreti

- La **Gemini API key** è salvata in NVS ed è visibile solo mascherata nel Web Setup; non è inclusa nel backup `stackchan-backup.json`.
- Non pubblicare file NVS, log completi o screenshot con API key/token.
- Il Web Setup SoftAP è **aperto**: usalo in ambiente fidato e chiudilo dopo la configurazione (pagina timeout 10 minuti).
- Il server locale/Web UI va protetto (token in `/data/settings-token`); non esporre porte 8099/12800 su Internet senza autenticazione/tunnel.

---

## 11. Riferimenti comandi utili

```bash
# Porta seriale e reset/status
ls -l /dev/ttyACM*
esptool --chip esp32s3 -p /dev/ttyACM0 chip-id
esptool --chip esp32s3 -p /dev/ttyACM0 --after hard-reset chip-id

# Flash merged / app
esptool --chip esp32s3 -p /dev/ttyACM0 -b 460800 write-flash \
  --flash-mode dio --flash-size 16MB --flash-freq 80m 0x0 stackchan-community-suite-1.6.2-merged.bin
esptool --chip esp32s3 -p /dev/ttyACM0 -b 460800 write-flash \
  --flash-mode dio --flash-size 16MB --flash-freq 80m 0x20000 stackchan-community-suite-1.6.2-clean-app.bin

# Monitor seriale (115200)
idf.py -p /dev/ttyACM0 monitor

# Server locale Docker
docker ps --format '{{.Names}} {{.Ports}}'
docker logs --tail 50 stackchan-server-stackchan-1
docker exec stackchan-server-stackchan-1 cat /data/settings-token
curl -i http://192.168.0.122:12800/xiaozhi/ota/

# Verifica portale Web Setup da LAN (deve rispondere 200)
curl -i "http://192.168.0.104/?t=TOKEN"
```

---

## 12. Changelog

- **20/12/2026 — build Prisma 1.6.2**
  - Fix Web Setup/AI.AGENT: riuso Wi‑Fi già connessa, codice attivazione 6 cifre, scheda OTA URL.
  - Fix voce AI.AGENT: stack PSRAM, pinning core 1, DMA 80 ms, WakeNet/AEC off tap-to-talk, WebSocket preferito, decode queue wait, UDP PSRAM/priorità/mailbox, mic gain 27 dB, TLS 8 KB/AES hardware.
  - Fix VOICE: prebuffer 200 ms, drain, VAD, Wi‑Fi PS off, cache Google Search fallito.
  - Fix touch: tocco in Listening chiude sessione e torna Idle.
  - Pulizia log diagnostici; immagini pulite app + merged.
