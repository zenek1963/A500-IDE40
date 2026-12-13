# RetroZen A500 IDE40 · ALFA 1.0 E02

**Prototyp do testów / Prototype for testing** · Amiga 500 · DIP64 · PATA/IDE40 · XC9572XL

[Pełny projekt E02 / Full project ZIP](RetroZen_A500_IDE40_ALFA_1_0_E02_MASTER.zip) · [Źródła CPLD / CPLD sources](RetroZen_A500_IDE40_E02_XC9572XL.zip) · [Cztery warstwy PCB / Four PCB layers](Docs/RetroZen_A500_IDE40_E02_warstwy_PCB.pdf)

## Polski

Kontroler wchodzi w podstawkę MC68000. PiStorm B lub PiStorm X A500 wchodzi w dwie listwy DIP64 od góry, a taśmę IDE podłącza się z prawej strony. W rzucie z góry korpus IDE40 ma co najmniej 8,915 mm odstępu od obu sprawdzonych obrysów PiStorma.

**Potrzebna osoba z Xilinx ISE 14.7.** Prosimy o zbudowanie JED dla **XC9572XL-10VQG44C** i dołączenie wsadu oraz raportów fittera, pinów i czasów w komentarzu do zgłoszenia. Przy nieudanej próbie przydadzą się log i pierwszy błąd. [Instrukcja budowy JED](Firmware/ISE_PL_EN.md#polski) · [Oddaj wynik w zgłoszeniu #1](https://github.com/zenek1963/A500-IDE40/issues/1)

Płytka ma cztery warstwy. W KiCadzie 10.0.8 DRC, ERC, liczba niepołączonych połączeń i rozbieżności PCB–schemat wynoszą zero. W symulacji sprawdzono zapis i odczyt sektora 512 B, kolejność bajtów, identyfikację Gayle, IRQ, IORDY i reset. Dopasowanie do fizycznego CPLD, czasy po implementacji i próby w Amidze są otwarte. [Opis sprzętu i montażu](Docs/Projekt_E02_PL.md) · [Schemat](Docs/RetroZen_A500_IDE_E02_schemat.pdf) · [Wyniki kontroli E02](Verification/E02_checks.json)

## English

The controller plugs into the Amiga 500 MC68000 socket. A PiStorm B or PiStorm X A500 plugs into the two DIP64 strips above it. The IDE cable connects on the right, with at least 8.915 mm of plan-view clearance from the IDE header body to either checked PiStorm outline.

**Help wanted with Xilinx ISE 14.7.** Please build the JED for **XC9572XL-10VQG44C** and attach it with the fitter, fitted pin and timing reports to the issue. If fitting fails, the build log and first error are useful too. [JED build instructions](Firmware/ISE_PL_EN.md#english) · [Submit results on issue #1](https://github.com/zenek1963/A500-IDE40/issues/1)

Four-layer PCB. KiCad 10.0.8 reports zero DRC and ERC violations, unrouted connections and PCB-to-schematic differences. Simulation covered 512-byte sector transfers, byte lanes, Gayle ID, IRQ, IORDY and reset. Device fitting, post-fit timing and Amiga hardware tests are pending. [Schematic](Docs/RetroZen_A500_IDE_E02_schemat.pdf) · [Verification](Verification/E02_checks.json)

## 3D

Góra od strony PiStorma i spód od strony podstawki A500. Widoki przedstawiają adapter E02. Wysokość listew DIP64 jest poglądowa i zależy od wybranej części.

Top from the PiStorm side and underside facing the A500 CPU socket. The views show the E02 adapter. The DIP64 strip height is illustrative and depends on the selected part.

| Góra / Top | Spód / Underside |
| --- | --- |
| [![Góra / Top](Docs/3D/A500_IDE40_E02_top.png)](Docs/3D/A500_IDE40_E02_top.png) | [![Spód / Underside](Docs/3D/A500_IDE40_E02_bottom.png)](Docs/3D/A500_IDE40_E02_bottom.png) |

[Model złożenia / Assembly STEP](Docs/3D/A500_IDE40_E02_assembly.step)
