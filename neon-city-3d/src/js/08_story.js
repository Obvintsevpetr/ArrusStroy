// ============================================================
// STORY / MISSIONS
// ============================================================
const story = { m: 0, s: 0, marker: null, obj: '', count: 0, targets: [], car: null, done: false };
const npc = {};
function setObj(text, mk) { story.obj = text; story.marker = mk || null; }
function save() { try { localStorage.setItem('nc3d2', JSON.stringify({ m: story.m, money: player.money, rod: player.rod, fish: fishCaught, kills, weapons: player.weapons, armor: player.armor, bag: player.bag, mods: player.mods })); } catch (e) { } }
function load() { try { return JSON.parse(localStorage.getItem('nc3d2') || 'null'); } catch (e) { return null; } }
function near(p, r = 2.6) { return p && !player.car && d2(player.x, player.z, p.x, p.z) < r; }
const MISSIONS = [
  { title: 'Новый город', start() {
      dialog([['Макс', 'Неон-Сити... Лёха писал, что здесь можно подняться. А потом пропал. Месяц ни звонка.'], ['Макс', 'Последнее, что он сказал: «Работаю в клубе «Неон» у Виктора». Значит, начну оттуда.'], ['Подсказка', 'Фиолетовая линия на мини-карте — маршрут к цели. Карта целиком — клавиша M или кнопка 🗺.']]);
      setObj('Найди Виктора в клубе «Неон»', { x: npc.viktor.x - 1.5, z: npc.viktor.z });
    }, update() {
      if (near(npc.viktor)) {
        dialog([['Виктор', 'Новое лицо... Ты брат Лёхи? Похож. Такой же упрямый взгляд.'], ['Макс', 'Где он?'], ['Виктор', 'Хотел бы я знать. Твой брат исчез и оставил мне долг — пять штук.'], ['Виктор', 'Отработаешь — помогу найти. На пляже стоит красный спорткар «Призрак». Его хозяин мне задолжал.'], ['Виктор', 'Пригони тачку в мой гараж на юго-западе. И аккуратно — без царапин.']], () => complete());
        return 'wait';
      }
    } },
  { title: 'Призрак', start() {
      story.car = newCar(282, 196, -Math.PI / 2, null, 0xc01010, 'sport'); story.car.mission = true;
      setObj('Угони красный спорткар «Призрак» на пляже', { x: 282, z: 196 });
    }, update() {
      const c = story.car;
      if (c.wreck) { fail('«Призрак» уничтожен!'); return; }
      if (player.car === c) {
        if (story.s == 0) { story.s = 1; toast('Отлично! Теперь в гараж Виктора — следуй по линии GPS'); }
        setObj('Пригони «Призрак» в гараж Виктора', GARAGE);
        if (d2(c.x, c.z, GARAGE.x, GARAGE.z) < 6 && Math.abs(c.v) < 4) { exitCar(); c.mission = false; c.locked = true; player.money += 500; complete('+$500'); phoneLater([['📱 Виктор', 'Неплохо водишь. «Призрак» в целости — уважаю.'], ['📱 Виктор', 'Следующее дело простое. Мой шеф-повар хочет свежей рыбы к ужину. Сходи на пирс к старику Михалычу — он даст удочку.']]); }
      } else if (story.s == 1) setObj('Вернись в «Призрак»', { x: c.x, z: c.z });
    } },
  { title: 'Рыбный день', start() { setObj('Поговори с Михалычем на пирсе', { x: npc.mihalych.x - 1.5, z: npc.mihalych.z + 1 }); story.s = 0; story.count = 0; },
    update() {
      if (story.s == 0 && near(npc.mihalych)) {
        dialog([['Михалыч', 'О, молодой! От Виктора? Рыбки ему надо... Держи удочку, у меня запасная.'], ['Михалыч', 'Встань у края пирса лицом к воде и жми F — достанешь удочку, ещё раз F — закинешь.'], ['Михалыч', 'Как поплавок уйдёт под воду и загорится «!» — подсекай, F! Да быстро!'], ['Макс', 'Понял, отец.']], () => { player.rod = true; story.s = 1; story.count = fishCaught; });
        return 'wait';
      }
      if (story.s == 1) { const n = fishCaught - story.count; setObj(`Налови рыбы для Виктора (${Math.min(3, n)}/3)`, PIER_END); if (n >= 3) { story.s = 2; toast('Хватит! Отнеси улов Михалычу'); } }
      if (story.s == 2) {
        setObj('Вернись к Михалычу', { x: npc.mihalych.x - 1.5, z: npc.mihalych.z + 1 });
        if (near(npc.mihalych)) {
          dialog([['Михалыч', 'Ай, хороша рыба! Слушай, сынок... ты ведь брат Алексея?'], ['Макс', 'Ты знал Лёху?!'], ['Михалыч', 'Рыбачили тут вместе. Месяц назад видел — его в зелёный фургон затолкали. Банда «Зелёных», из центрального парка.'], ['Михалыч', 'У них стволы. Загляни сперва в оружейный «Калибр» на Портовой — там и броню продают.']], () => { player.money += 200; complete('+$200 за улов'); });
          return 'wait';
        }
      }
    } },
  { title: 'Зелёные', start() {
      story.targets = [];
      for (let i = 0; i < 6; i++) { const a = i / 6 * Math.PI * 2; const p = newPed(PARK_C.x + Math.cos(a) * 11, PARK_C.z + Math.sin(a) * 11, { gang: true, armed: i % 3 == 0 ? 'rifle' : 'pistol', look: { female: false, shirt: 0x1f8a3a, pants: 0x222222, hairStyle: pick(['buzz', 'cap', 'bald']), capCol: 0x1f8a3a, longSleeve: true }, keep: true, state: 'guard', hp: 110, accuracy: 0.22 }); story.targets.push(p); }
      setObj('Разберись с бандой «Зелёных» в центральном парке', PARK_C);
      dialog([['Макс', 'Центральный парк. Значит, «Зелёные»... Ну держитесь.'], ['Подсказка', 'Выбор оружия: 1–4 или колесо мыши, Q — убрать оружие. Прячься за деревьями и машинами.']]);
    }, update() {
      const left = story.targets.filter(p => !p.dead).length;
      setObj(`Устрани бойцов «Зелёных» (${6 - left}/6)`, left ? PARK_C : null);
      if (!left) {
        dialog([['Макс', 'У главаря записка... «Груз 200 — на склад №7. В.»'], ['Макс', '«В.» — Виктор?! Склад №7 на южной окраине...'], ['Макс', 'Чёрт, моторы! Их дружки уже едут — нужно оторваться.']], () => complete());
        return 'wait';
      }
    } },
  { title: 'Хвост', start() { story.away = 0; story.chase = 0; for (let i = 0; i < 2; i++) spawnGangCar(); setObj('Оторвись от машин «Зелёных»'); },
    update() {
      const dt = story.chase ? clamp(time - story.chase, 0, .1) : 0; story.chase = time; story.tail = (story.tail || 0) + dt;
      const near = cars.filter(c => c.driver == 'gang' && !c.wreck && d2(c.x, c.z, player.x, player.z) < 95).length; story.away = near ? 0 : story.away + dt;
      setObj(near ? `Оторвись от «Зелёных» или подбей их машины (на хвосте: ${near})` : 'Почти ушёл — не останавливайся');
      if (story.away > 5 || story.tail > 90) { story.tail = 0; for (const c of cars) if (c.driver == 'gang') { c.driver = null; setDriverVisible(c, false); } complete(); phoneLater([['📱 Неизвестный', 'Ищешь брата, Макс? Он у меня. Живой... пока.'], ['📱 Виктор', 'Приезжай на склад №7. Один. Поговорим о долгах семьи Северовых.'], ['Макс', 'Значит, всё-таки Виктор. Еду.']]); }
    } },
  { title: 'Склад №7', start() {
      story.targets = [];
      const spots = [[204, 268], [228, 268], [209, 276], [221, 276], [216, 264], [206, 279.5], [220, 279.5]];
      for (const [x, z] of spots) story.targets.push(newPed(x, z, { gang: true, armed: Math.random() < 0.5 ? 'rifle' : 'pistol', look: { female: false, shirt: 0x222222, pants: 0x111111, jacket: 0x1a1a1a, hairStyle: pick(['buzz', 'bald', 'short']), glasses: true, longSleeve: true }, keep: true, state: 'guard', hp: 110, accuracy: 0.26 }));
      const v = npc.viktor; v.m.g.visible = false; v.dead = true; v.hidden = true;
      const boss = newPed(216, 277.5, { gang: true, armed: 'pistol', look: { female: false, shirt: 0xf4f4f4, pants: 0xf4f4f4, jacket: 0xf0f0f0, hair: 0x111111, hairStyle: 'short', glasses: true, skin: 0xe0ac69, longSleeve: true }, keep: true, state: 'guard', hp: 380, accuracy: 0.32, name: 'Виктор' });
      boss.boss = true; story.targets.push(boss);
      story.lexa = newPed(216, 280.6, { story: 'lexa', keep: true, state: 'idle', idleKind: 'cross', look: { female: false, shirt: 0x3a4a6a, hair: 0x2c1b0e, hairStyle: 'short', beard: true }, name: 'Лёха' }); story.lexa.a = -Math.PI / 2;
      setObj('Приезжай на склад №7 на южной окраине', { x: 216, z: 258 }); story.s = 0;
    }, update() {
      const left = story.targets.filter(p => !p.dead).length;
      if (story.s == 0 && d2(player.x, player.z, 216, 262) < 25) { story.s = 1; dialog([['Виктор', 'Пришёл всё-таки! Твой брат слишком много знал о моих делах.'], ['Виктор', 'Теперь вас будет двое. Парни — валите его!']]); }
      if (story.s == 1) setObj(`Убей Виктора и его охрану (${8 - left}/8)`, left ? YARD_C : null);
      if (left == 0 && story.s < 2) { story.s = 2; toast('Виктор мёртв. Освободи Лёху!'); }
      if (story.s == 2) {
        setObj('Освободи Лёху', { x: story.lexa.x, z: story.lexa.z - 1.5 });
        if (story.lexa.dead) { fail('Лёха погиб...'); return; }
        if (near(story.lexa)) {
          dialog([['Лёха', 'Макс?! Братишка... я думал, мне конец.'], ['Макс', 'Держись, развяжу. Виктора больше нет.'], ['Лёха', 'Он возил через клуб контрабанду, я хотел сдать его. А теперь... клуб «Неон» остался без хозяина.'], ['Макс', 'Похоже, у этого города новый хозяин. Пойдём, брат.']], () => { complete('Клуб «Неон» теперь твой: +$5000'); player.money += 5000; story.done = true; story.lexa.state = 'walk'; story.lexa.keep = false; setTimeout(() => big('КОНЕЦ', 'Сюжет пройден! Свободная игра: город твой.', '#ff7ae4', 6), 3800); });
          return 'wait';
        }
      }
    } },
];
function phoneLater(lines) { story.phone = { lines, t: 3 }; }
function startMission(i) { story.m = i; story.s = 0; if (i >= MISSIONS.length) { setObj('Свободная игра: клуб, рыбалка, магазины, гонки и хаос'); story.marker = null; return; } big(MISSIONS[i].title, `Миссия ${i + 1} из ${MISSIONS.length}`, '#ff7ae4'); MISSIONS[i].start(); }
function complete(sub) { sfx.win(); big('МИССИЯ ПРОЙДЕНА', sub || '', '#ffd84f'); story.marker = null; story.obj = ''; story.m++; save(); story.next = 4.5; }
function fail(why) { sfx.fail(); big('МИССИЯ ПРОВАЛЕНА', why, '#ff4444'); story.marker = null; story.failT = 4; cleanupMission(); }
function cleanupMission() {
  if (story.car && !story.car.removed && player.car === story.car) exitCar();
  for (const p of story.targets || []) if (!p.removed) removePed(p);
  story.targets = [];
  if (story.lexa && !story.lexa.removed) { removePed(story.lexa); story.lexa = null; }
  const v = npc.viktor; if (v && v.hidden) { v.hidden = false; v.dead = false; v.deadT = 0; v.m.g.visible = true; v.hp = 100; v.x = 108.5; v.z = 84; }
}
function storyUpdate(dt) {
  if (story.phone) { story.phone.t -= dt; if (story.phone.t <= 0 && !inDialog()) { const l = story.phone.lines; story.phone = null; sfx.phone(); dialog(l); } }
  if (story.next) { story.next -= dt; if (story.next <= 0) { story.next = 0; if (!story.phone && !inDialog()) startMission(story.m); else story.next = 0.5; } return; }
  if (story.failT) { story.failT -= dt; if (story.failT <= 0) { story.failT = 0; startMission(story.m); } return; }
  if (story.m < MISSIONS.length && !inDialog()) MISSIONS[story.m].update(dt);
}
