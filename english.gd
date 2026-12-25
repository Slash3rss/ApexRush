# English version of every text. The keys are the Polish texts from the code and the catalogue.
extends Translation

const TEXTS={
 # Tracks and craft
 "Przełęcz Helios":"Helios Pass","Dolina Echa":"Echo Valley","Szczyt Zenit":"Zenith Peak",
 "Kanion Solis":"Solis Canyon","Czerwony Szlak":"Red Trail","Wrota Burzy":"Storm Gate",
 "Zatoka Nami":"Nami Bay","Neonowy Port":"Neon Harbor","Finał Nova":"Nova Finale",
 "Alpy • południe":"Alps • noon","Pustynia • zmierzch":"Desert • dusk","Metropolia • północ":"Metropolis • midnight",
 "Uniwersalny":"All-rounder","Sprinter":"Sprinter","Techniczny":"Technical","Zwinny":"Agile","Długodystansowy":"Endurance",
 "Zrównoważony":"Balanced","Szturmowy":"Assault","Mistrzowski":"Champion",
 "Plazma":"Plasma","Magma":"Magma","Pulsar":"Pulsar","Zorza":"Aurora","Rubin":"Ruby","Korona":"Crown",
 # Modes
 "Wyścig":"Race","Próba czasowa":"Time trial","Pogoń za czasem":"Beat the clock","Eliminacja":"Elimination",
 # Loading
 "URUCHAMIANIE":"STARTING","WCZYTYWANIE TRASY":"LOADING TRACK","PRZYGOTOWANIE STARTU":"PREPARING THE START","PRZYGOTOWANIE MENU":"PREPARING THE MENU",
 "PRZYGOTOWANIE OBRAZU":"PREPARING THE PICTURE","USTAWIANIE ŚCIGACZY":"LINING UP THE CRAFT","GOTOWE":"READY",
 "MISTRZOSTWA ŚCIGACZY":"ANTI-GRAVITY CHAMPIONSHIP","TOR  %02d    /    %s":"TRACK  %02d    /    %s","%.2f KM":"%.2f KM",",":".",
 "Nie udało się wczytać gry.":"The game could not be loaded.","Nie udało się wczytać trasy.":"The track could not be loaded.",
 "SPRÓBUJ PONOWNIE":"TRY AGAIN","WRÓĆ DO MENU":"BACK TO THE MENU",
 # Home, map and challenges
 "»    START WYŚCIGU":"»    START RACE","START WYŚCIGU   »":"START RACE   »","PRÓBA CZASOWA":"TIME TRIAL","WYZWANIA":"CHALLENGES","MAPA KARIERY":"CAREER MAP",
 "GARAŻ":"GARAGE","SKLEP":"SHOP","USTAWIENIA":"SETTINGS","NAJLEPSZE OKRĄŻENIE":"BEST LAP","KR":"CR",
 "%.2f km    /    %d pól":"%.2f km    /    %d boost pads",
 "Co 15 sekund odpada ostatni pilot.":"Every 15 seconds the last pilot is out.","Złote bramki wydłużają czas jazdy.":"Golden gates give you more time.",
 "PODIUM    /    2. MIEJSCE    /    1. MIEJSCE":"PODIUM    /    2ND PLACE    /    1ST PLACE",
 "4 BRAMKI    /    10 BRAMEK    /    20 BRAMEK":"4 GATES    /    10 GATES    /    20 GATES",
 # Shop and garage
 "PRZECIĄGNIJ, ABY OBRÓCIĆ":"DRAG TO ROTATE","PRĘDKOŚĆ":"SPEED","DOPALACZ":"BOOST","PRZYSPIESZENIE":"ACCELERATION","PRZYCZEPNOŚĆ":"GRIP","OSZCZĘDNOŚĆ ENERGII":"ENERGY SAVING",
 "TWÓJ":"YOUR","MASZ GO W GARAŻU":"IT IS IN YOUR GARAGE","DO GARAŻU    »":"TO THE GARAGE    »","Kredyty zdobywasz w wyścigach i wyzwaniach.":"Earn credits in races and challenges.",
 "KUP":"BUY","BRAKUJE":"SHORT BY","LAKIER":"PAINT","TUNING    /    WOLNE PUNKTY   %d":"TUNING    /    FREE POINTS   %d",
 "Silnik":"Engine","Przyczepność":"Grip","Kondensator":"Capacitor","NAPĘD":"DRIVE","ZAPISZ I WRÓĆ":"SAVE AND GO BACK","Zdobądź medal w wyzwaniach":"Win a medal in the challenges",
 # Settings
 "STEROWANIE":"CONTROLS","DŹWIĘK":"SOUND","GRAFIKA":"GRAPHICS","WRÓĆ":"BACK",
 "EKRAN":"DISPLAY","TRYB WYŚWIETLANIA":"DISPLAY MODE","OKNO":"WINDOW","PEŁNY EKRAN":"FULL SCREEN","ROZDZIELCZOŚĆ":"RESOLUTION",
 "ROZMIAR INTERFEJSU":"INTERFACE SIZE","MAŁY":"SMALL","ŚREDNI":"MEDIUM","DUŻY":"LARGE",
 "ROZDZIELCZOŚĆ 3D":"3D RESOLUTION","CIENIE":"SHADOWS","WYGŁADZANIE KRAWĘDZI":"EDGE SMOOTHING","POŚWIATA ŚWIATEŁ":"LIGHT GLOW","LIMIT FPS":"FPS LIMIT","LICZNIK FPS":"FPS COUNTER",
 "WYŁ.":"OFF","WŁ.":"ON","NISKIE":"LOW","WYSOKIE":"HIGH","BRAK":"NONE",
 "Opuść krawędź telefonu po stronie, w którą chcesz skręcić.":"Lower the edge of the phone on the side you want to turn to.",
 "Gaz automatyczny    •    Hamuj   /   »  Dopalacz   /   CAM  Kamera   /   II  Pauza":"Automatic throttle    •    Brake   /   »  Boost   /   CAM  Camera   /   II  Pause",
 "A / D   Skręt     •     S   Hamulec     •     Spacja   Dopalacz     •     C   Kamera":"A / D   Steer     •     S   Brake     •     Space   Boost     •     C   Camera",
 "Enter   Start     •     Esc   Pauza lub powrót":"Enter   Start     •     Esc   Pause or back",
 "PRZECHYŁ":"TILT","ODWRÓĆ KIERUNEK":"REVERSE DIRECTION","L":"L","P":"R","USTAW ŚRODEK":"SET CENTER",
 "CZUŁOŚĆ":"SENSITIVITY","NISKA":"LOW","ŚREDNIA":"MEDIUM","WYSOKA":"HIGH",
 "PROSTO":"STRAIGHT","LEWO":"LEFT","PRAWO":"RIGHT","BRAK SYGNAŁU":"NO SIGNAL","STRZAŁKI":"ARROWS",
 "MUZYKA":"MUSIC","SILNIK I EFEKTY":"ENGINE AND EFFECTS",
 "Kierunek odwrócony. Sprawdź ruch punktu na pasku.":"Direction reversed. Watch the dot on the bar.","Środek ustawiony. Sprawdź ruch punktu na pasku.":"Center set. Watch the dot on the bar.",
 "Brak sygnału czujnika. Strzałki pozostają dostępne.":"No sensor signal. The arrows stay available.","Unieś telefon jak podczas jazdy i spróbuj ponownie.":"Hold the phone up as in a race and try again.",
 # Race
 "HAMUJ":"BRAKE","POZYCJA   %d / %d":"POSITION   %d / %d","OKRĄŻENIE   %d / %d":"LAP   %d / %d","BRAMKI   %d":"GATES   %d","SERIA   %d":"STREAK   %d","RUNDA   %d / 5":"ROUND   %d / 5",
 "TUNEL   •   ŁADOWANIE":"SLIPSTREAM   •   CHARGING","BRAMKA    %d m":"GATE    %d m","IDEALNIE":"PERFECT","ZA WCZEŚNIE":"TOO EARLY","DOPALACZ   •   START":"BOOST   •   START",
 "POLE PRZYSPIESZENIA":"BOOST PAD","+%.1f S   •   SERIA %d":"+%.1f S   •   STREAK %d","POMINIĘTA BRAMKA":"GATE MISSED","RYWAL ODPADA":"RIVAL OUT","OKRĄŻENIE %d / 3":"LAP %d / 3",
 "PAUZA":"PAUSED","WZNÓW":"RESUME","OD NOWA":"RESTART","MENU GŁÓWNE":"MAIN MENU",
 # Finish
 "1. MIEJSCE":"1ST PLACE","2. MIEJSCE":"2ND PLACE","3. MIEJSCE":"3RD PLACE","4. MIEJSCE":"4TH PLACE","5. MIEJSCE":"5TH PLACE","6. MIEJSCE":"6TH PLACE",
 "NOWY TOR":"NEW TRACK","NA MECIE":"FINISHED","NOWY REKORD":"NEW RECORD","REKORD":"RECORD","%d PKT":"%d PTS",
 "PRĘDKOŚĆ MAKS.   %d KM/H     /     KOLIZJE   %d":"TOP SPEED   %d KM/H     /     CRASHES   %d","+ %s     /     RAZEM   %s":"+ %s     /     TOTAL   %s","JESZCZE RAZ":"RACE AGAIN",
 # Online: the connection and the account
 "GRA ONLINE":"PLAY ONLINE","Wyścig online":"Online race","Łączenie z serwerem…":"Connecting to the server…","Brak połączenia z serwerem. Próbuję ponownie…":"No connection to the server. Trying again…",
 "Twoje konto działa teraz na innym urządzeniu.":"Your account is now in use on another device.","Zaktualizuj grę, aby grać online.":"Update the game to play online.",
 "Za dużo prób. Spróbuj ponownie później.":"Too many attempts. Try again later.","POŁĄCZ TUTAJ":"CONNECT HERE",
 "TWÓJ NICK":"YOUR NICK","TWÓJ KOD":"YOUR CODE","KOPIUJ":"COPY","Skopiowano.":"Copied.",
 "POŁĄCZ Z DISCORDEM":"CONNECT DISCORD","DISCORD POŁĄCZONY":"DISCORD CONNECTED","Discord zachowa konto po zmianie telefonu.":"Discord keeps your account when you change phones.",
 # Friends
 "ZNAJOMI":"FRIENDS","KOD ZNAJOMEGO":"FRIEND'S CODE","DODAJ ZNAJOMEGO":"ADD A FRIEND","Brak znajomych. Dodaj kogoś kodem pilota.":"No friends yet. Add someone by pilot code.",
 "ONLINE":"ONLINE","OFFLINE":"OFFLINE","W POKOJU":"IN A ROOM","W WYŚCIGU":"RACING","CZEKA":"WAITING","ZAPRASZA":"INVITES YOU",
 "PRZYJMIJ":"ACCEPT","ZAPROŚ":"INVITE","USUŃ?":"REMOVE?","%s zaprasza do wyścigu":"%s invites you to a race","ODRZUĆ":"DECLINE",
 # Rooms and races with friends
 "POKÓJ":"ROOM","KOD POKOJU":"ROOM CODE","NP. AB7K":"E.G. AB7K","DOŁĄCZ":"JOIN","ZAŁÓŻ POKÓJ":"CREATE A ROOM","WYJDŹ Z POKOJU":"LEAVE THE ROOM","START WYŚCIGU":"START RACE",
 "Od 2 do 6 pilotów. Każdy jedzie swoim ścigaczem.":"2 to 6 pilots, each in their own craft.","Załóż pokój i zaproś znajomych z listy albo podaj im kod.":"Create a room, then invite friends or share its code.",
 "Zaproś znajomego z listy albo podaj mu kod pokoju.":"Invite a friend from the list or give them the room code.","%s wybiera trasę i rozpoczyna wyścig.":"%s picks the track and starts the race.",
 "Wyścig trwa. Poczekaj na jego koniec.":"The race is on. Wait for it to end.","GOSPODARZ":"HOST","BRAK POŁĄCZENIA":"NO CONNECTION","NA TRASIE":"ON THE TRACK",
 "CZEKAMY NA POZOSTAŁYCH":"WAITING FOR THE OTHERS","WYJDŹ Z WYŚCIGU":"LEAVE THE RACE","Wyścig trwa dalej.":"The race goes on.","NIE UKOŃCZONO":"NOT FINISHED","DO POKOJU    »":"TO THE ROOM    »",
 # Answers of the server
 "Nick ma od 2 do 18 liter lub cyfr.":"A nick has 2 to 18 letters or digits.","To Twój własny kod.":"This is your own code.","Nie ma pilota o tym kodzie.":"No pilot has this code.",
 "Ten pilot jest już na liście.":"This pilot is already on your list.","Zaproszenie czeka na odpowiedź.":"The invitation is waiting for an answer.","Lista znajomych jest pełna.":"The list of friends is full.",
 "Zaproszenie wysłane.":"Invitation sent.","Ten pilot jest teraz niedostępny.":"This pilot is not available now.","Pokój jest pełny.":"The room is full.","Nie ma takiego pokoju.":"There is no such room.",
 "W tym pokoju trwa wyścig. Spróbuj za chwilę.":"This room is racing. Try again in a moment.","Logowanie Discordem jest wyłączone.":"Connecting Discord is turned off."
}

func _init():
 locale="en"
 for text in TEXTS:add_message(text,TEXTS[text])
