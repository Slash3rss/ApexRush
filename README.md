# APEX RUSH • AeroGP 2027

Natywna gra wyścigowa 3D w Godot 4.8. Gra działa lokalnie i zapisuje karierę na urządzeniu w `user://pilot.bin`. Zawiera dziewięć tras, trzy ścigacze, garaż z tuningiem, mapę kariery, próby czasowe z duchem rekordu, eliminację i pogoń za czasem.

## Uruchomienie

Otwórz `project.godot` w Godot 4.8 i po imporcie zasobów naciśnij F5. Do uruchomienia gry z terminala oraz automatycznego testu wyścigów służą poniższe polecenia.

```sh
godot --headless --import
godot --path .
godot --headless -- --check-game
```

## Sterowanie

| Funkcja | Na telefonie | Na klawiaturze |
|---|---|---|
| Skręt | Strzałki lub przechył | A i D albo strzałki |
| Hamulec | Hamuj | S lub strzałka w dół |
| Dopalacz | » | Spacja |
| Kamera | CAM | C |
| Pauza | II | Esc lub P |

Ścigacz przyspiesza sam. Aby uzyskać idealny start, wciśnij dopalacz w ostatnim ułamku sekundy odliczania, kiedy napis zmieni kolor na zielony.

Na iPhonie otwórz **Sterowanie**, włącz **Przechył** i wybierz **Ustaw środek**, gdy trzymasz telefon w wygodnej pozycji. Po uzyskaniu sygnału czujnika strzałki znikają. Sterowanie można też zmienić w pauzie.

## iOS

W GitHub Actions wybierz **Build iPhone IPA → Run workflow**. Zadanie importuje zasoby, eksportuje projekt Xcode i kompiluje wersję arm64 na macOS. W archiwum **ApexRush-iPhone** znajduje się plik **ApexRush-unsigned.ipa** do samodzielnego podpisania. Wartość złożona z zer w ustawieniu zespołu służy wyłącznie do wygenerowania projektu Xcode. Workflow wyłącza podpisywanie.

Ta wersja zawiera tryby solo. Zapis jest oddzielny od wersji przeglądarkowej. Oryginalne zasoby tras i pojazdów pochodzą z projektu APEX RUSH. Grafiki otoczenia powstały w ImageGen, a efekty dźwiękowe w Sound.

Gra korzysta z [Godot Engine](https://godotengine.org/license/).
