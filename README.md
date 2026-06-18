# theMealApp 🍲

**theMealApp** to prosta i nowoczesna aplikacja mobilna napisana w frameworku **Flutter**, służąca do przeglądania przepisów kulinarnych (ze szczególnym uwzględnieniem dań z owoców morza). Aplikacja pobiera dane z zewnętrznego API, zapisuje je lokalnie i pozwala użytkownikowi na zarządzanie listą ulubionych potraw.

---
## Funkcje aplikacji

* **Przeglądanie przepisów:** Dynamiczna lista dań pobierana z zewnętrznego serwisu (ApiService).
* **Szczegóły przepisu:** Ekran szczegółowy wyświetlający zdjęcie potrawy oraz dokładną instrukcję przygotowania.
* **System Ulubionych:** Możliwość dodawania dań do ulubionych za pomocą ikonki gwiazdki (na liście głównej oraz w szczegółach) lub szybkiego usuwania za pomocą gestu przesunięcia (**Swipe to Delete**).
* **Filtrowanie:** Szybkie przełączanie widoku między wszystkimi przepisami a tylko ulubionymi za pomocą zakładek `ChoiceChip`.
* **Pamięć podręczna (Cache):** Dzięki lokalnej bazie, raz pobrane przepisy są dostępne natychmiast po uruchomieniu aplikacji.
* **Ręczne odświeżanie:** Przycisk na pasku aplikacji pozwalający na wymuszenie ponownego pobrania świeżych danych z API.
* **Czyszczenie bazy:** Ekran ustawień z opcją całkowitego zresetowania lokalnej bazy danych (po wcześniejszym potwierdzeniu).
* **Profil Autora:** Dedykowany ekran z informacjami o twórcy projektu.

---

##  Użyte technologie i biblioteki

* **Flutter & Dart** – silnik aplikacji i język programowania.
* **Material 3** – nowoczesny i estetyczny wygląd interfejsu (kolor przewodni: Teal).
* **Hive (`hive_ce_flutter`)** – lekka i bardzo szybka lokalna baza danych typu klucz-wartość, działająca bezproblemowo na urządzeniach mobilnych.
* **Firebase Core & Firebase Analytics** – integracja z platformą Google w celu rejestrowania zdarzeń (np. wejście w przepis, dodanie do ulubionych, odświeżenie danych).

---

## Architektura kodu

Kod został podzielony na intuicyjne ekrany oraz komponenty logiczne:
* `HomeScreen` – główny pulpit z listą dań, filtrami i nawigacją.
* `MealDetailScreen` – szczegółowy podgląd wybranego przepisu z instrukcją krok po kroku.
* `SettingsScreen` – zarządzanie pamięcią aplikacji i bazą danych.
* `ProfileScreen` – wizytówka autora projektu.

> 💡 **Informacja o analityce:** Każda kluczowa akcja użytkownika (taka jak polubienie dania czy wejście w szczegóły) wysyła odpowiednie zdarzenie do panelu Firebase Analytics, co pozwala na badanie zachowań użytkownika w aplikacji.

---

## Autor

* **Maciej Węglarz**
