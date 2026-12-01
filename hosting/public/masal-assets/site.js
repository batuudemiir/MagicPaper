"use strict";
const select = (query, scope = document) => scope.querySelector(query);
const dialog = select("#reader");
const panel = select("#panel");
const menu = select(".menu");
const navigation = select("#nav");
const motionButton = select("#motion");
const motionPreference = matchMedia("(prefers-reduced-motion: reduce)");
let pausedByVisitor = false;
let book;
let pageNumber = 0;

function icon(name) {
  return '<svg aria-hidden="true"><use href="#' + name + '"/></svg>';
}
function make(tag, className, text) {
  const node = document.createElement(tag);
  if (className) node.className = className;
  if (text !== undefined) node.textContent = text;
  return node;
}
function action(text, className, callback) {
  const button = make("button", className, text);
  button.addEventListener("click", callback);
  return button;
}
function art(file, alt = "") {
  const img = new Image();
  img.src = storyArt[file];
  img.alt = alt;
  return img;
}
function setMenu(open) {
  navigation.classList.toggle("open", open);
  menu.setAttribute("aria-expanded", String(open));
  menu.setAttribute("aria-label", open ? "Menüyü kapat" : "Menüyü aç");
  menu.innerHTML = icon(open ? "close" : "menu");
}
menu.addEventListener("click", () =>
  setMenu(!navigation.classList.contains("open")),
);
navigation.addEventListener("click", () => setMenu(false));
document.addEventListener("keydown", (event) => {
  if (event.key === "Escape" && navigation.classList.contains("open")) {
    setMenu(false);
    menu.focus();
  }
});
function applyMotion() {
  const reduced = motionPreference.matches;
  const paused = reduced || pausedByVisitor;
  document.documentElement.classList.toggle("paused", paused);
  motionButton.disabled = reduced;
  motionButton.setAttribute("aria-pressed", String(paused));
  const label = reduced
    ? "Sistem ayarınıza göre hareket azaltıldı"
    : paused
      ? "Animasyonları oynat"
      : "Animasyonları duraklat";
  motionButton.setAttribute("aria-label", label);
  motionButton.title = label;
  motionButton.innerHTML = icon(paused ? "play" : "soundoff");
}
motionButton.addEventListener("click", () => {
  pausedByVisitor = !pausedByVisitor;
  applyMotion();
});
motionPreference.addEventListener("change", applyMotion);
applyMotion();
const fireflies = select(".fireflies");
for (let index = 0; index < 24; index++) {
  const dot = make("i");
  dot.style.setProperty("--x", ((index * 37) % 99) + "%");
  dot.style.setProperty("--y", ((index * 23) % 92) + "%");
  dot.style.setProperty("--t", 5 + (index % 5) + "s");
  dot.style.setProperty("--d", -index * 0.7 + "s");
  fireflies.append(dot);
}

function show(content) {
  panel.replaceChildren(content);
  if (!dialog.open) dialog.showModal();
  dialog.scrollTop = 0;
  const heading = select("#dialog-title", panel);
  heading.tabIndex = -1;
  heading.focus({ preventScroll: true });
}
function heading(text) {
  const el = make("h2", "", text);
  el.id = "dialog-title";
  return el;
}
function start(mode = "adventure") {
  setMenu(false);
  const section = make("section", "setup");
  section.append(
    make("p", "kicker", "Üç sayfalık örnek masal"),
    heading("Masalında kimler olsun?"),
  );
  const form = make("form");
  form.innerHTML =
    '<label>Masal dünyan<select name="world"></select></label><label>Kahramanın takma adı<input name="hero" placeholder="Deniz" maxlength="24" autocomplete="off"></label><label>Masal arkadaşın<select name="friend"><option>Tilki Kıpır</option><option>Tavşan Yonca</option><option>Baykuş Bilge</option></select></label><button class="btn purple" type="submit">Masalımı aç</button>';
  for (const [key, world] of Object.entries(storyWorlds))
    form.elements.world.add(new Option(world.label, key));
  form.elements.world.value = mode;
  form.addEventListener("submit", (event) => {
    event.preventDefault();
    const world = storyWorlds[form.elements.world.value];
    const names = {
      hero: form.elements.hero.value.trim() || "Deniz",
      friend: form.elements.friend.value,
    };
    openBook({
      title: world.title,
      label: world.label,
      pages: world.pages.map(([art, text]) => ({
        art,
        text: text.replace(/\{(hero|friend)\}/g, (_, key) => names[key]),
      })),
    });
  });
  section.append(form);
  show(section);
}
function openBook(nextBook, firstPage = 0) {
  book = nextBook;
  pageNumber = firstPage;
  renderPage();
}
function renderPage() {
  if (book.id) saveBookmark(book, pageNumber);
  const page = book.pages[pageNumber];
  const section = make("article", "page");
  const title = heading(book.title);
  const position = "Sayfa " + (pageNumber + 1) + " / " + book.pages.length;
  title.setAttribute("aria-label", book.title + ", " + position);
  const picture = art(page.art);
  picture.className = "page-img";
  section.append(
    make("p", "kicker", book.label + " · " + position),
    title,
    picture,
    make("p", "story-text", page.text),
  );
  let touchStart;
  picture.addEventListener(
    "touchstart",
    (event) => {
      const touch = event.touches[0];
      touchStart =
        event.touches.length === 1 ? [touch.clientX, touch.clientY] : undefined;
    },
    { passive: true },
  );
  picture.addEventListener(
    "touchend",
    (event) => {
      if (!touchStart || event.touches.length) return;
      const touch = event.changedTouches[0];
      const dx = touch.clientX - touchStart[0];
      const dy = touch.clientY - touchStart[1];
      touchStart = undefined;
      if (Math.abs(dx) < 55 || Math.abs(dx) < Math.abs(dy) * 1.5) return;
      const next = pageNumber + (dx < 0 ? 1 : -1);
      if (next >= 0 && next < book.pages.length) {
        pageNumber = next;
        renderPage();
      }
    },
    { passive: true },
  );
  const controls = make("div", "turns");
  const previous = action("Önceki sayfa", "btn secondary", () => {
    pageNumber--;
    renderPage();
  });
  previous.disabled = pageNumber === 0;
  const isLast = pageNumber === book.pages.length - 1;
  controls.append(
    previous,
    action(isLast ? "Masalı bitir" : "Sayfayı çevir", "btn purple", () => {
      if (isLast) finishBook();
      else {
        pageNumber++;
        renderPage();
      }
    }),
  );
  section.append(controls);
  show(section);
}
function finishBook() {
  if (book.id) saveBookmark(book, 0);
  const section = make("section", "ending");
  section.append(
    art("ragi-wave"),
    heading("Gökten üç elma düştü…"),
    make(
      "p",
      "",
      "“" + book.title + "” burada bitti. En çok hangi sayfasını sevdin?",
    ),
  );
  section.append(
    action("Tekrar oku", "btn secondary", () => openBook(book)),
    action("Kitaplığa dön", "btn purple", () => {
      dialog.close();
      location.hash = "kitaplik";
      select("#shelf button").focus({ preventScroll: true });
      select("#kitaplik").scrollIntoView();
    }),
  );
  show(section);
}
select("#exit").addEventListener("click", () => dialog.close());
dialog.addEventListener("close", () => {
  panel.replaceChildren();
  book = undefined;
});
dialog.addEventListener("click", (event) => {
  if (event.target !== dialog) return;
  const r = dialog.getBoundingClientRect();
  if (
    event.clientX < r.left ||
    event.clientX > r.right ||
    event.clientY < r.top ||
    event.clientY > r.bottom
  )
    dialog.close();
});
document
  .querySelectorAll("[data-start]")
  .forEach((button) => button.addEventListener("click", () => start()));
document
  .querySelectorAll("[data-mode]")
  .forEach((button) =>
    button.addEventListener("click", () => start(button.dataset.mode)),
  );
const bookmarks = new Map();
const shelfLabels = new Map();

function savedPage(original) {
  let page = bookmarks.get(original.id);
  if (page === undefined) {
    try {
      page = Number(localStorage.getItem("magicpaper.web.page." + original.id));
    } catch {
      return 0;
    }
  }
  return Number.isInteger(page) && page >= 0 && page < original.pages.length
    ? page
    : 0;
}
function shelfLabel(original, page) {
  const details = original.age + " yaş · " + original.minutes + " dk";
  return page ? details + " · " + (page + 1) + ". sayfadan devam" : details;
}
function saveBookmark(original, page) {
  bookmarks.set(original.id, page);
  try {
    const key = "magicpaper.web.page." + original.id;
    if (page) localStorage.setItem(key, String(page));
    else localStorage.removeItem(key);
  } catch {
    /* This tab still remembers the place if the browser blocks storage. */
  }
  shelfLabels.get(original.id).textContent = shelfLabel(original, page);
}
for (const original of originals) {
  const tile = action("", "book-card", () =>
    openBook(
      { ...original, label: "MagicPaper Originals" },
      savedPage(original),
    ),
  );
  const cover = make("span", "cover-wrap");
  const image = art(original.id + "-cover");
  image.loading = "lazy";
  cover.append(image);
  const label = make("span", "meta", shelfLabel(original, savedPage(original)));
  shelfLabels.set(original.id, label);
  tile.append(cover, make("strong", "", original.title), label);
  select("#shelf").append(tile);
}

const discoveryScenes = {
  clock: {
    id: "saatin-icindeki-ninni",
    page: 2,
    excerpt:
      "İki kardeş kulaklarını dikti. Arkalarında küçük pirinç çarklar yavaş yavaş dönüyordu.",
    word: "çarklar",
    definition:
      "Çark, dönerken başka bir parçayı da hareket ettirebilen dişli bir tekerlektir.",
    alt: "Minik ile Mısra eski saatin dişli çarklarını dinliyor.",
    prompt:
      "Gözlerinizi kapatıp odadaki en hafif sesi dinleyin. O sesi yalnızca ağzınızla nasıl taklit edersiniz?",
  },
  snow: {
    id: "kirmizi-atkidaki-kar-tanesi",
    page: 2,
    excerpt:
      "Tozkar patisine yakından baktı. Ama kar tanesi gitmişti. Yerinde küçük bir su damlası vardı.",
    word: "damlası",
    definition:
      "Damla, suyun veya başka bir sıvının tek başına duran küçücük parçasıdır.",
    alt: "Tozkar, patisine konan kar tanesinin yerinde bir su damlası görüyor.",
    prompt:
      "Bir buz parçasını tabağa koyun. Çocuğunuza sorun: “Biraz beklersek tabakta ne göreceğiz?” Sonra birlikte bakın.",
  },
  light: {
    id: "kar-tepesindeki-yesil-isik",
    page: 3,
    excerpt:
      "Trenin sarı lambası dönemece vardı. Tık. Kar Tepesi'nde yeşil ışık yandı.",
    word: "dönemece",
    definition: "Dönemeç, bir yolun kıvrılıp yön değiştirdiği yerdir.",
    alt: "Minik trenin lambasını ve tepedeki yeşil ışığı izliyor.",
    prompt:
      "Bir kaşığı pencereye doğru tutun. Çocuğunuz kaşığı yavaşça çevirdiğinde üzerindeki aydınlık yer nasıl değişiyor?",
  },
};
let activeScene;
const sceneButtons = document.querySelectorAll("[data-discovery]");
function enterScene(key) {
  activeScene = discoveryScenes[key];
  const original = originals.find((item) => item.id === activeScene.id);
  const page = original.pages[activeScene.page - 1];
  const sceneArt = select("#discovery-image");
  sceneArt.src = storyArt[page.art];
  sceneArt.alt = activeScene.alt;
  select("#sample-credit").textContent =
    original.title + " · Sayfa " + activeScene.page;
  const note = select("#word-detail");
  note.hidden = true;
  note.textContent = activeScene.definition;
  const word = action(activeScene.word, "word", () => {
    note.hidden = !note.hidden;
    word.setAttribute("aria-expanded", String(!note.hidden));
  });
  word.setAttribute("aria-expanded", "false");
  word.setAttribute("aria-controls", "word-detail");
  const [before, after] = activeScene.excerpt.split(activeScene.word);
  select("#sample-excerpt").replaceChildren(before, word, after);
  select("#sample-prompt").textContent = activeScene.prompt;
  sceneButtons.forEach((b) =>
    b.setAttribute("aria-pressed", String(b.dataset.discovery === key)),
  );
}
function animateChange(element) {
  if (document.documentElement.classList.contains("paused") || !element.animate)
    return;
  element.animate(
    [
      { opacity: 0.55, transform: "translateY(4px)" },
      { opacity: 1, transform: "none" },
    ],
    { duration: 240, easing: "ease-out" },
  );
}
for (const button of sceneButtons)
  button.addEventListener("click", () => {
    if (button.getAttribute("aria-pressed") === "true") return;
    enterScene(button.dataset.discovery);
    animateChange(select("#spread"));
  });
enterScene("clock");
select("#sample-book").addEventListener("click", () => {
  const original = originals.find((item) => item.id === activeScene.id);
  openBook(
    { ...original, label: "MagicPaper Originals" },
    activeScene.page - 1,
  );
});

const steps = {
  tales: ["Masallar", "Masallar ekranında kitap kapakları ve masal rafları."],
  library: [
    "Kitaplık",
    "Kitaplık ekranında okumaya devam alanı ve kişisel kitap rafı.",
  ],
  home: ["Ana sayfa", "Ana sayfada İrem’in okuduğu kitaba devam etme düğmesi."],
};
const stepButtons = document.querySelectorAll("[data-step]");
for (const button of stepButtons)
  button.addEventListener("click", () => {
    const key = button.dataset.step;
    if (button.getAttribute("aria-pressed") === "true") return;
    const image = select("#screen-image");
    image.src = storyArt["screen-" + key];
    image.alt = steps[key][1];
    select("#screen-caption").textContent = "MagicPaper’da " + steps[key][0];
    stepButtons.forEach((item) =>
      item.setAttribute("aria-pressed", String(item === button)),
    );
    animateChange(image);
  });
const heroArt = select(".hero-art");
if (matchMedia("(hover: hover) and (pointer: fine)").matches) {
  heroArt.addEventListener("pointermove", (event) => {
    if (document.documentElement.classList.contains("paused")) return;
    const r = heroArt.getBoundingClientRect();
    heroArt.style.setProperty(
      "--x",
      ((event.clientX - r.left) / r.width) * 6 - 3 + "px",
    );
    heroArt.style.setProperty(
      "--y",
      ((event.clientY - r.top) / r.height) * 6 - 3 + "px",
    );
  });
  heroArt.addEventListener("pointerleave", () => {
    heroArt.style.removeProperty("--x");
    heroArt.style.removeProperty("--y");
  });
}
if ("IntersectionObserver" in window) {
  const observer = new IntersectionObserver(
    (entries) => {
      for (const entry of entries) {
        if (!entry.isIntersecting) continue;
        entry.target.classList.add("appeared");
        observer.unobserve(entry.target);
      }
    },
    { threshold: 0.1 },
  );
  document
    .querySelectorAll(
      ".sectionhead,.spread,.screen-stage,.personal-grid,.book-card,.download-grid",
    )
    .forEach((node) => observer.observe(node));
}
