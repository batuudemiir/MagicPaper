// Short browser samples. The app's full stories are composed by the on-device Story Engine.
const storyWorlds = {
  adventure: {
    label: "Maceraya çıkalım",
    title: "Köprünün öte yanı",
    pages: [
      [
        "forest",
        "{hero} eğilip patikadaki mavi kurdeleyi kaldırdı. “Bu bizim değil,” dedi {friend}. İlerideki daldan bir kurdele daha sarkıyordu. İkisi, kurdeleleri izlemeye karar verdi.",
      ],
      [
        "bridge",
        "Yol, tahta bir köprüde bitti. Son kurdele korkuluğa dolanmıştı. {hero} yukarı baktı. “Bir uçurtma!” {friend} ipi tuttu, {hero} da düğümü usulca çözdü.",
      ],
      [
        "old_orchard",
        "Öte kıyıda küçük bir kız bekliyordu. Uçurtmasını görünce iki eliyle birden el salladı. Biraz sonra üçü çimenlere uzanmıştı. Mavi kurdele, şimdi göğün ortasında kıvrılıyordu.",
      ],
    ],
  },
  learning: {
    label: "Yeni şeyler öğrenelim",
    title: "Kıyıdaki küçük soru",
    pages: [
      [
        "coral_sea",
        "{hero} kumun üstünde ince, kıvrımlı bir iz gördü. “Bunu dalga mı çizdi?” diye sordu {friend}. Birlikte çömeldiler. İz, suyun değmediği yerde de devam ediyordu.",
      ],
      [
        "underwater_reef",
        "İzin ucunda küçük bir kabuk duruyordu. {hero} sessizce bekledi. Kabuğun altından iki minik kıskaç çıktı. “Yürüyor!” diye fısıldadı {friend}. Küçük bir keşiş yengeci, evini sırtında taşıyordu.",
      ],
      [
        "island",
        "Yengeç gölgeli bir kayanın altına girince {hero} kuma parmağıyla bir çizgi çizdi. Yanına küçücük bir kabuk resmi ekledi. Bir sonraki dalga resmi sildi. Ama artık ikisi de bu izi tanıyordu.",
      ],
    ],
  },
  bedtime: {
    label: "Uyku öncesi",
    title: "Ayın küçük penceresi",
    pages: [
      [
        "night_garden",
        "Bahçede akşam olmuştu. {hero} ile {friend} bankın üstünde yan yana oturdular. Yaprakların arasından ayın yalnızca ince bir dilimi görünüyordu. “Sanki gökyüzünde küçük bir pencere,” dedi {hero}.",
      ],
      [
        "moon_shore",
        "Eve dönerken gölün kıyısında durdular. Su, ayın ışığını usul usul sallıyordu. {friend} gözlerini yumdu. İkisi de bir süre yalnızca suyun kıyıya dokunuşunu dinledi.",
      ],
      [
        "moon_window_room",
        "{hero} yorganı çenesine kadar çekti. Perdenin aralığında aynı ince ay vardı. “İyi geceler, küçük pencere.” Yan odadan {friend} usulca karşılık verdi. Ev sessizleşti.",
      ],
    ],
  },
};
