# RetroZen A500 IDE40 · ALFA 1.0 · E02

Adapter IDE40 wchodzi w podstawkę DIP64 Amigi 500. PiStorm B lub PiStorm X A500 wchodzi od góry w adapter. Kątowe IDE40 jest po prawej stronie, poza obrysem obu nakładek, a GPIO znajduje się po lewej na PiStormie.

W E02 ukończono trasowanie wszystkich 190 połączeń z E01 oraz przygotowano kontroler PIO dla XC9572XL. W KiCadzie 10.0.8 wyniki DRC, ERC i porównania PCB ze schematem są zerowe. Prototyp czeka na fitting Xilinx, analizę czasową i uruchomienie sprzętowe.

| Plik lub katalog | Zawartość |
| --- | --- |
| KiCad/RetroZen_A500_IDE.kicad_pro | Edytowalna płytka i schemat z lokalnymi bibliotekami. |
| Docs | Schemat E02, cztery warstwy PCB i przymiarka obrysu ze złączami z E01 w skali 1:1. Przy rozmieszczaniu elementów korzystaj z płytki E02. |
| Firmware | Źródło Verilog, UCF, pełna tabela wyprowadzeń VQ44, projekt i skrypt dla ISE 14.7, instrukcja testera oraz testbench. |
| Verification | Bieżące raporty ERC i DRC, kontrola padów, wyniki symulacji oraz dane o geometrii podstawki i nakładek. |

## Przymiarka i montaż

Wydrukuj PDF z przymiarką na A4 poziomo w skali 100%. Obie podziałki muszą mieć 50 mm. Przy wyłączonej Amidze i odłączonym zasilaniu porównaj cztery skrajne piny podstawki z rysunkiem. Na drugiej stronie znajdują się osobne rzuty PiStorm Rev.B i PiStorm X A500 ALFA Rev.1.2 z GPIO po lewej. Projekt nakładek dopasowano po wszystkich stykach DIP64. Całe J2, wraz z padami i strefą montażową, znajduje się po prawej stronie obu górnych płytek. Zapas między obudową J2 a płytką górną wynosi odpowiednio 9,037 i 8,915 mm. Wymiary odnoszą się do przyjętego footprintu KiCada oraz obrysów PCB.

Przyłóż swój wtyk IDC z odgiętką, sprawdź sąsiedztwo ROM-u na Rev.5 lub Rev.6A, odstępy po obu stronach kanapki, klawiaturę oraz ekran metalowy. Wymiary z rysunku opisują płaszczyznę XY. Warunki pasowania w osi Z zależą od użytych listew, elementów na spodzie górnej karty, Raspberry Pi i obudowy.

J1 tworzą dwie precyzyjne, przelotowe listwy 1 × 32 z gniazdami od góry i okrągłymi końcówkami od spodu. Każdy styk przechodzi mechanicznie z jednej strony na drugą. SMD wykorzystują otwartą przestrzeń pomiędzy listwami. Przed zakupem listew sprawdź średnicę części lutowanej, średnicę trzpienia pasującego do oryginalnej podstawki Amigi, długość trzpienia po lutowaniu i prześwit pod procesorem lub modułem. Pełny korpus podstawki wymaga osobnego sprawdzenia kolizji z SMD.

| Element | Parametry i rola |
| --- | --- |
| J1 | Geometria wszystkich padów z J1 PiStorm X A500 ALFA Rev.1.2. Raster 2,54 mm, rzędy 22,86 mm, otwory Ø1,40 mm, pady 2,40 × 1,70 mm. Pin 1 prostokątny. |
| J2 | Kątowy wtyk męski IDE40 ze ścianką, 2 × 20, raster 2,54 mm. Klucz w pozycji 20. Zastosuj wersję z usuniętym stykiem 20 albo usuń styk przed montażem. Przewód nr 1 przy oznaczeniu pinu 1. |
| Czoło J2 | 3,78 mm poza prawą krawędzią laminatu adaptera. W PDF przewidziano roboczo dalsze 17 mm na wtyk. Porównaj z własnym egzemplarzem. |
| J3 | Pin 1 = /OVR, pin 2 = GND, pin 3 = /INT2. A500: /OVR → Gary U5.29, /INT2 → CIA-A U7.21. Gary U5.26 jest linią zegarową CDAC. |
| J4 | JTAG: 1 VREF 3,3 V, 2 GND, 3 TCK, 4 TMS, 5 TDI, 6 TDO. |
| J5 | Osobne wyjście dla adaptera CF, JST-PH 2,00 mm. Pin 1 = +5 V za F1, pin 2 = GND. Zasilaj adapter CF z jednego źródła. Złącze J5 przewidziano dla adaptera CF 5 V. Dysk 3,5 cala wymaga osobnego zasilania napędu. |

## Schemat i logika

Otwórz projekt w katalogu KiCad. U1 to XC9572XL-10VQG44C, zasilany napięciem 3,3 V. U2 i U3 to bufory danych 74VHCT245 zasilane napięciem 5 V. Połączenia krzyżują bajty zgodnie z interfejsem A600. DD0–7 dysku trafiają na D8–15 procesora, a DD8–15 na D0–7. Bufory mają oddzielne sygnały zezwolenia. U4 wystawia bajt stanu z programowalnym bitem 7. U5 ma wyjścia typu otwarty dren dla /OVR, /INT2 i /DTACK. Na schemacie krzyżyk na J1 oznacza brak lokalnego odgałęzienia.

Zweryfikowano 34 porty Verilog względem UCF oraz komplet 44 wyprowadzeń U1 względem fizycznych padów. Instrukcja budowy JED i prób z MC68000 oraz PiStorm znajduje się w Firmware/README.md. Logika przeszła test funkcjonalny i syntezę ogólną. Do potwierdzenia działania docelowego CPLD potrzebne są fitting i raport opóźnień z ISE 14.7.

## Płytka E02

Cztery warstwy, nominalnie 1,6 mm. Warstwy F.Cu i B.Cu przenoszą większość sygnałów. In1.Cu zawiera pole GND i jedno lokalne połączenie +5 V od J1.49. In2.Cu zawiera pola +5 V i +3,3 V oraz część sygnałów. Płytka ma 210 zwykłych przelotek przelotowych. Kontrola środków przelotek względem padów znalazła zero przelotek w padach. Trasy mają kierunki poziome, pionowe i 45°. Kondensatory C1–C3 i C7 przesunięto bliżej odpowiednich wyprowadzeń zasilania.

Wszystkie 302 pady sprawdzono w projekcie. Dla każdej sieci wielopadowej sprawdzono połączenie każdego padu z pozostałymi. Porównanie z E01 obejmuje wszystkie pady i otwory J1–J5, pozycje, kształty oraz przypisania sieci. Weryfikacja XY na podstawie rysunków daje ponad 8,9 mm między J2 a prawą krawędzią każdej z dwóch nakładek. Prześwit pionowy wymaga przymiarki zastosowanych listew i górnego modułu.

## Weryfikacja logiki

Trzy przebiegi symulacji, każdy po 4530 kontroli. Każdy obejmuje zapis i odczyt 512 B, dwa bajty magistrali, rejestry i ID Gayle, IORDY, IRQ, reset oraz zwolnienie magistrali. Jedna dodatkowa symulacja po syntezie ogólnej również przeszła 4530 kontroli. Implementacja w fizycznej Amidze i oddzielne testy obu PiStormów pozostają do wykonania.

## Źródła

- Motorola, MC68000, rozdział 10, DIP64. https://www.bitsavers.org/components/motorola/68000/68000/MC68000_16-Bit_Microprocessor_Apr83.pdf
- Commodore, Amiga 500 Service Manual, wyprowadzenia 5719 Gary. https://amiga.net.au/files/Tech_Amiga/Commodore_Amiga500_Service_Kursus_%28da%29.pdf
- Amiga 500 Rev.6, schemat Gary U5. https://amigawiki.org/dnl/schematics/A500_R6.pdf
- Amiga 600 Rev.1.5, arkusz Memory Expansion and the IDE Drive, CN16. https://www.amigawiki.org/dnl/schematics/A600_R1.5.pdf
- Xilinx DS057, XC9572XL, wyprowadzenia VQ44, str. 7. https://www.mouser.com/datasheet/2/744/ds057-2525599.pdf
- Mika Leinonen, IDE68K, informacje o ROM-ach, /INT2 i /OVR. https://www.mklboards.fi/ide/ide68k.html
- Claude Schwarz, mechanika PiStorm Rev.B, źródłowy PcbDoc w PiStormRevB_ascii.zip. https://github.com/captain-amygdala/pistorm
- Nexperia, 74LVC3G07, 74VHCT244 i 74VHCT245. https://assets.nexperia.com/documents/data-sheet/74LVC3G07.pdf · https://assets.nexperia.com/documents/data-sheet/74VHC_VHCT244.pdf · https://assets.nexperia.com/documents/data-sheet/74VHC_VHCT245.pdf
- Footprint J2 zaadaptowano z biblioteki KiCad Connector_IDC, złącze IDC-Header_2x20_P2.54mm_Horizontal. Zmiany obejmują klucz w pozycji 20 i przycięcie nadruku przy krawędzi. https://www.kicad.org/libraries/license/
