const departments = [
  ["01", "Social Media", "VK · Instagram · Threads · Telegram"],
  ["02", "Creative Studio", "Тексты · Изображения · Видео"],
  ["03", "Ads & Growth", "Конкуренты · Аудитории · Реклама"],
  ["04", "Sales & Customer Communication", "Лиды · Диалоги · Продажи"],
  ["05", "Personal Secretary", "Поручения · Поездки · Напоминания"],
  ["06", "Shopping & Orders", "Поиск · Сравнение · Заказы"],
  ["07", "Business Analytics", "Финансы · KPI · Прогнозы"],
  ["08", "Schedule & Bookings", "Календарь · Записи · Встречи"],
  ["09", "Agent Management", "Задачи · Права · Мониторинг"],
];

export default function Home() {
  return (
    <main className="shell">
      <header className="topbar">
        <a className="brand" href="/">SKYNET<span>AI</span></a>
        <span className="status"><i /> PLATFORM SCAFFOLD</span>
      </header>

      <section className="hero">
        <p className="eyebrow">YOUR AI OPERATING SYSTEM</p>
        <h1>Одна команда.<br /><span>Все ваши процессы.</span></h1>
        <p className="intro">
          Универсальная платформа AI-агентов для бизнеса и личных задач.
          Один директор координирует специализированные команды.
        </p>
        <div className="hero-note">Платформа находится на этапе разработки. Интеграции пока не подключены.</div>
      </section>

      <section className="director">
        <div><p className="eyebrow">CENTRAL INTELLIGENCE</p><h2>SKYNET Director</h2><p>Главный координатор задач и агентов</p></div>
        <span className="pill">CORE · PLANNED</span>
      </section>

      <section className="grid">
        {departments.map(([number, name, detail]) => (
          <article className="card" key={number}>
            <span className="number">{number}</span>
            <h3>{name}</h3>
            <p>{detail}</p>
            <span className="planned">В разработке</span>
          </article>
        ))}
      </section>
      <footer>SKYNET AI <span>Independent platform · 2026</span></footer>
    </main>
  );
}
