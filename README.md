# COBALT CUP

Natywna gra wyścigowa 3D w Godot 4.8 po polsku i angielsku. Zawiera dziewięć tras, osiem ścigaczy, sklep, garaż z tuningiem, mapę kariery, próby czasowe z duchem rekordu, eliminację, pogoń za czasem i wyścigi online ze znajomymi. Kariera działa bez internetu i zapisuje się na urządzeniu w `user://pilot.bin`.

## Uruchomienie

Otwórz `project.godot` w Godot 4.8 i po imporcie zasobów naciśnij F5. Do uruchomienia gry z terminala oraz automatycznych testów służą poniższe polecenia.

```sh
godot --headless --import
godot --path .
godot --headless -s tests/check.gd
godot --headless -s tests/online.gd -- --server=wss://cobalt-cup.ssrv.it/play
```

Pierwszy test sprawdza przechył, sklep, dźwięk, ustawienia, obie wersje językowe i pełny wyścig na każdej trasie. Drugi prowadzi dwóch graczy od założenia konta do mety. Bez adresu uruchamia własny serwer z katalogu `server` obok projektu, którego nie ma w tym repozytorium. Z dopiskiem `--screens` i bez `--headless` oba testy zapisują zrzuty ekranów do katalogu `preview` obok projektu.

## Sterowanie

| Funkcja | Na telefonie | Na klawiaturze |
|---|---|---|
| Skręt | Strzałki lub przechył | A i D albo strzałki |
| Hamulec | Hamuj | S lub strzałka w dół |
| Dopalacz | » | Spacja |
| Kamera | CAM | C |
| Pauza | II | Esc lub P |

Ścigacz przyspiesza sam. Aby uzyskać idealny start, wciśnij dopalacz w ostatnim ułamku sekundy odliczania, kiedy napis zmieni kolor na zielony.

Na komputerze **Ustawienia → Ekran** zmieniają rozdzielczość i rozmiar interfejsu.

Na iPhonie otwórz **Ustawienia → Sterowanie** i włącz **Przechył**. Opuść lewą krawędź telefonu, aby skręcić w lewo, a prawą, aby skręcić w prawo. Punkt na pasku pokazuje kierunek i siłę skrętu. Poziomo trzymany telefon oznacza jazdę prosto, a **Ustaw środek** zapamiętuje inne ułożenie. Jeśli punkt porusza się w złą stronę, wybierz **Odwróć kierunek**. Po uzyskaniu sygnału czujnika strzałki znikają.

## Sklep i kredyty

Trzy pierwsze ścigacze są darmowe. Na start dostajesz 2500 KR, czyli dokładnie tyle, ile kosztuje Kestrel 31.

| Ścigacz | Cena | Charakter |
|---|---|---|
| Kestrel 31 | 2500 KR | Zwinny |
| Nomad 45 | 4500 KR | Długodystansowy |
| Halo 58 | 7000 KR | Zrównoważony |
| Trident 66 | 10 000 KR | Szturmowy |
| Omega 99 | 15 000 KR | Mistrzowski |

Na pierwszej trasie wyścig daje od 1200 KR za wygraną do 200 KR za ostatnie miejsce, eliminacja do 950 KR, a próba czasowa 300 KR. Pogoń za czasem daje 100 KR i po 50 KR za bramkę. Każda kolejna trasa podnosi nagrody o 10% podstawy.

## Gra online

Wybierz **Gra online** w menu. Gra założy Ci konto z nickiem i sześcioznakowym kodem pilota. Konto działa do usunięcia gry, a po połączeniu z Discordem odzyskasz je także na nowym telefonie.

| Co chcesz zrobić | Jak |
|---|---|
| Dodać znajomego | Wpisz jego kod i naciśnij **Dodaj znajomego**. Znajomy potwierdza przyciskiem **Przyjmij** |
| Zaprosić do wyścigu | Załóż pokój i naciśnij **Zaproś** przy nicku albo podaj kod pokoju |
| Wybrać trasę i ruszyć | Robi to gospodarz, czyli pilot, który założył pokój |

Ściga się od 2 do 6 pilotów, każdy swoim ścigaczem, na dowolnej z dziewięciu tras. Ścigacze nie zderzają się ze sobą, ale jazda tuż za rywalem ładuje energię. Pauza nie zatrzymuje zegara. Gdy pierwszy pilot minie metę, reszta ma minutę na dojechanie. Po zerwanym połączeniu gra sama wraca do wyścigu, jeśli zdąży w półtorej minuty. Nagrody są takie jak w zwykłym wyścigu, ale bez gwiazdek kariery.

## Ustawienia

Ustawienia otworzysz z menu i z pauzy. Zmiany działają od razu. Język zmienisz w prawym górnym rogu.

| Zakładka | Opcje |
|---|---|
| Sterowanie | Przechył, odwrócenie kierunku, środek i czułość |
| Dźwięk | Osobna głośność muzyki oraz silnika i efektów |
| Grafika | Rozdzielczość 3D, cienie, wygładzanie krawędzi, poświata, limit i licznik FPS |

Jeśli telefon się grzeje albo gra zwalnia, zmniejsz rozdzielczość 3D, a potem wyłącz cienie. Na telefonie domyślna rozdzielczość to 85%. Gdy wyścig ma mniej niż 27 klatek na sekundę, gra sama ją zmniejsza, najwyżej do 50%, dopóki nie wybierzesz jej ręcznie.

## Windows

```sh
godot --headless --export-release Windows build/CobaltCup.exe
```

Powstaje jeden plik EXE z całą grą, który działa bez instalacji. Eksport wymaga szablonów Godot 4.8 dla Windows. Plik nie jest podpisany, więc przy pierwszym uruchomieniu Windows pokaże ostrzeżenie: wybierz **Więcej informacji → Uruchom mimo to**. Zapis gry leży w `%APPDATA%/Godot/app_userdata/COBALT CUP`.

## Android

```sh
godot --headless --export-release Android build/CobaltCup.apk
```

Powstaje APK dla telefonów 64-bitowych z Androidem 7 lub nowszym i Vulkanem. Eksport wymaga szablonu Godot 4.8 dla Androida, Android SDK i JDK. Klucz do podpisu podaj w zmiennych `GODOT_ANDROID_KEYSTORE_RELEASE_PATH`, `GODOT_ANDROID_KEYSTORE_RELEASE_USER` i `GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD`. Aktualizacja zachowuje zapis gry tylko wtedy, gdy podpisze ją ten sam klucz.

## iOS

W GitHub Actions wybierz **Build iPhone IPA → Run workflow**. Zadanie importuje zasoby, eksportuje projekt Xcode i kompiluje wersję arm64 na macOS. W archiwum **CobaltCup-iPhone** znajduje się plik **CobaltCup-unsigned.ipa** do samodzielnego podpisania. Wartość złożona z zer w ustawieniu zespołu służy wyłącznie do wygenerowania projektu Xcode. Workflow wyłącza podpisywanie.

Zapis jest oddzielny od wersji przeglądarkowej. Oryginalne zasoby tras i pojazdów pochodzą z projektu APEX RUSH, bo tak wcześniej nazywała się gra. Z tego samego powodu identyfikator aplikacji to `com.slash3rss.apexrush`: dzięki niemu nowa wersja zachowuje zapis. Grafiki otoczenia powstały w ImageGen, a efekty dźwiękowe w Sound. Muzykę do menu i wyścigu generuje skrypt `music.mjs` z projektu głównego.

Gra korzysta z [Godot Engine](https://godotengine.org/license/).
