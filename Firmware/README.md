# Logika IDE40 E02 dla XC9572XL

Układ U1 to XC9572XL-10VQG44C. Plik Verilog zawiera sterowanie cyklem PIO. Dane 16-bitowe przechodzą przez U2 i U3. Z tego powodu symulacja obejmuje też obie połówki magistrali na złączu IDE40.

## Budowa JED w ISE 14.7

1. Skopiuj cały katalog Firmware do katalogu roboczego z prawem zapisu. W ISE Project Navigator otwórz **A500_IDE40_E02.xise**. Sprawdź **XC9500XL → XC9572XL → VQ44 → -10** i moduł główny **a500_ide**.
2. Uruchom **Synthesize – XST**, **Implement Design → Fit**, a następnie **Generate Programming File**. Na Linuksie można zamiast tego załadować środowisko ISE (settings64.sh z własnej instalacji) i uruchomić `xtclsh build_ise.tcl`. Skrypt buduje w katalogu **Firmware/build_ise/**. Przy następnym przebiegu przenieś poprzedni wynik do osobnego katalogu.
3. Porównaj przypisania wszystkich 34 portów z **XC9572XL_VQ44_E02_pinout.csv** i UCF. Sprawdź raport zasobów, zastosowanie zegara P43, reset, oba dwustopniowe synchronizatory oraz raport czasowy dla okresu 138 ns. Zwróć uwagę na asynchroniczne zwalnianie cyklu i tor adres → /OVR. Okres zegara sam nie określa opóźnień względem magistrali zewnętrznej.
4. Zachowaj **a500_ide.jed** razem z raportem fittera, przypisaniem pinów, raportem czasowym i logiem implementacji. Przed programowaniem przez J4 porównaj wykryty układ oraz napięcie odniesienia 3,3 V z projektem. Przebieg producenta i JED wymagają sprawdzenia na instalacji ISE 14.7 z obsługą XC9500XL.

## Rejestry i magistrala

| Adres przykładowy | Dostęp i funkcja |
| --- | --- |
| $DA2000 | Port danych ATA, słowo 16-bitowe. |
| $DA2006 … $DA201E | Rejestry task-file od 1 do 7 w odstępach co 4 bajty, górna połówka magistrali CPU. |
| $DA301A | Alternate Status przy odczycie, Device Control przy zapisie. |
| $DA8000 | Poziom zsynchronizowanego ATA INTRQ w bicie 7 górnego bajtu. |
| $DA9000 | Zatrzaśnięte żądanie IRQ. Zapis z bitem 7 równym 0 kasuje je po zwolnieniu INTRQ przez dysk. |
| $DAA000 | Maska przerwania w bicie 7. Po resecie przerwanie jest wyłączone. |
| $DAB000 | Odczyt zera. |
| $DE1000 | Identyfikacja szeregowa D0h na bicie 7, od najbardziej znaczącego bitu. Zapis rozpoczyna odczyt od początku. |

A12 przełącza bloki ATA, A13 daje odbicie stron $DA0/$DA2 i $DA1/$DA3. Na IDE40 linie DA0–DA2 pochodzą z CPU A2–A4. Dekoder CPLD nie rozróżnia A11–A5 ani A3–A2 przy dostępie do rejestrów lokalnych, więc istnieją dodatkowe adresy lustrzane. W tych rejestrach wybierane są A4=0 i A1=0. Oprogramowanie powinno posługiwać się adresami kanonicznymi. Dostęp wyłącznie dolnym bajtem w wybranym oknie otrzymuje potwierdzenie, a bufory i stroby ATA pozostają zwolnione.

Zegar CLK7 steruje sekwencją PIO. IORDY może wydłużyć strob. Podczas odczytu /DIOR i bufory pozostają aktywne do zwolnienia cyklu przez host. Przy zapisie dane pozostają na wyjściu po narastającym zboczu /DIOW. U5 realizuje wyjścia typu otwarty dren dla /OVR, /DTACK i /INT2. /OVR jest dekodowane już z adresu przed /AS i pozostaje aktywne, dopóki wybrany adres jest na magistrali. Ta implementacja obejmuje IDE i identyfikację Gayle. Funkcje PCMCIA wykraczają poza zakres.

## Symulacja i pierwsza próba

Do powtórzenia testu wystarczają Icarus Verilog i Bash. Polecenie `bash sim/run.sh` uruchamia trzy kombinacje okresu i fazy magistrali. Test zapisuje i odczytuje 256 słów, sprawdza zamianę bajtów, działanie IORDY, IRQ, ID, reset oraz niedekodowane obszary. Model czasu symulatora pomija rzeczywiste opóźnienia układów, taśmy i zboczy.

Do pierwszej próby użyj MC68000, Kickstart 3.1 v40.063 i pojedynczej karty CF ustawionej jako Master. Przy wyłączonym zasilaniu sprawdź orientację DIP64, zworkę Master, przewód pinu 1 IDE oraz przewody /OVR i /INT2 z J3. Zacznij od identyfikacji i odczytu. Do testu zapisu użyj zapasowej karty z kopią obrazu. Zarejestruj /AS, /UDS, /DTACK i /OVR względem CLK7 oraz /DIOR, /DIOW, IORDY i ważność danych na J2. Sprawdź czas podtrzymania adresu DA po strobach, brak podwójnego potwierdzenia przez Gary i zwolnienie IRQ. Potem powtórz dostęp do fizycznej magistrali i obsługę IRQ osobno z PiStorm B i X A500 w używanej konfiguracji oprogramowania.

Źródła odniesienia dla dekodera i magistrali obejmują schemat Amigi 600 Rev.1.5 oraz implementację rejestrów Gayle w WinUAE. [Schemat A600](https://www.amigawiki.org/dnl/schematics/A600_R1.5.pdf) · [WinUAE, gayle.cpp](https://github.com/tonioni/WinUAE/blob/master/gayle.cpp)
