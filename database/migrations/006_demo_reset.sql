-- Lab 6: Demo data reset
-- Safe to run repeatedly.

BEGIN;

-- 1. Remove previous demo articles.
DELETE FROM articles
WHERE url IN (
    'https://example.com/demo/pubg-ranked-season',
    'https://example.com/demo/genshin-update',
    'https://example.com/demo/mobile-legends-strategy',
    'https://example.com/demo/cod-mobile-controls'
);

-- 2. Remove previous demo events.
DELETE FROM events
WHERE title IN (
    'PUBG Mobile — тренировочный турнир',
    'Genshin Impact — совместный игровой вечер',
    'Mobile Legends — командный кубок',
    'Call of Duty: Mobile — вечер матчей'
);

-- 3. Ensure games exist.
INSERT INTO games (name, platform)
SELECT v.name, v.platform
FROM (
    VALUES
        ('PUBG Mobile', 'Android / iOS'),
        ('Genshin Impact', 'Android / iOS'),
        ('Mobile Legends: Bang Bang', 'Android / iOS'),
        ('Call of Duty: Mobile', 'Android / iOS')
) AS v(name, platform)
WHERE NOT EXISTS (
    SELECT 1 FROM games g WHERE g.name = v.name
);

-- 4. Ensure source exists.
INSERT INTO sources (name, url)
VALUES (
    'Gaming Digest Demo',
    'https://example.com/gaming-digest-demo'
)
ON CONFLICT (url) DO NOTHING;

-- 5. Ensure categories exist.
INSERT INTO categories (name, slug)
VALUES
    ('Новости', 'news'),
    ('Обновления', 'updates'),
    ('Релизы', 'releases'),
    ('Турниры', 'tournaments')
ON CONFLICT (slug) DO NOTHING;

-- 6. Restore demo articles.
INSERT INTO articles (
    title, summary, content, url,
    published_at, status, source_id
)
SELECT
    v.title,
    v.summary,
    v.content,
    v.url,
    CURRENT_TIMESTAMP,
    'published',
    s.id
FROM sources s
CROSS JOIN (
    VALUES
    (
        'Как подготовиться к рейтинговому сезону в PUBG Mobile',
        'Демонстрационный материал о подготовке к новому рейтинговому сезону.',
        'Советы по выбору режима, командному взаимодействию и настройке управления. Материал подготовлен для демонстрации Gaming Digest.',
        'https://example.com/demo/pubg-ranked-season'
    ),
    (
        'Что проверить перед крупным обновлением Genshin Impact',
        'Демонстрационный обзор подготовки мобильного устройства к обновлению игры.',
        'Перед установкой обновления рекомендуется проверить свободное место, стабильность соединения и актуальность клиента. Материал подготовлен для демонстрации Gaming Digest.',
        'https://example.com/demo/genshin-update'
    ),
    (
        'Командная стратегия в Mobile Legends: Bang Bang',
        'Демонстрационный материал о ролях, выборе героев и командной координации.',
        'Сбалансированный состав команды и согласованные действия помогают эффективнее контролировать карту и достигать целей матча. Материал подготовлен для демонстрации Gaming Digest.',
        'https://example.com/demo/mobile-legends-strategy'
    ),
    (
        'Настройки управления в Call of Duty: Mobile',
        'Демонстрационный материал о настройке интерфейса и управления.',
        'Настройки чувствительности и расположения элементов управления стоит подбирать под собственный стиль игры. Материал подготовлен для демонстрации Gaming Digest.',
        'https://example.com/demo/cod-mobile-controls'
    )
) AS v(title, summary, content, url)
WHERE s.url = 'https://example.com/gaming-digest-demo';

-- 7. Restore article categories.
INSERT INTO article_categories (article_id, category_id)
SELECT a.id, c.id
FROM articles a
JOIN categories c ON c.slug =
    CASE
        WHEN a.url LIKE '%pubg%' THEN 'news'
        WHEN a.url LIKE '%genshin%' THEN 'updates'
        WHEN a.url LIKE '%mobile-legends%' THEN 'news'
        WHEN a.url LIKE '%cod-mobile%' THEN 'updates'
    END
WHERE a.url IN (
    'https://example.com/demo/pubg-ranked-season',
    'https://example.com/demo/genshin-update',
    'https://example.com/demo/mobile-legends-strategy',
    'https://example.com/demo/cod-mobile-controls'
)
ON CONFLICT DO NOTHING;

-- 8. Restore future demo events.
INSERT INTO events (
    title, description, starts_at, ends_at, game_id
)
SELECT
    v.title,
    v.description,
    CURRENT_TIMESTAMP + v.days_after * INTERVAL '1 day',
    CURRENT_TIMESTAMP + v.days_after * INTERVAL '1 day'
        + INTERVAL '2 hours',
    g.id
FROM (
    VALUES
    (
        'PUBG Mobile — тренировочный турнир',
        'Демонстрационный турнир для проверки списка игровых событий.',
        'PUBG Mobile',
        3
    ),
    (
        'Genshin Impact — совместный игровой вечер',
        'Демонстрационная встреча игроков для совместного прохождения.',
        'Genshin Impact',
        5
    ),
    (
        'Mobile Legends — командный кубок',
        'Демонстрационный командный турнир.',
        'Mobile Legends: Bang Bang',
        7
    ),
    (
        'Call of Duty: Mobile — вечер матчей',
        'Демонстрационная серия командных матчей.',
        'Call of Duty: Mobile',
        10
    )
) AS v(title, description, game_name, days_after)
JOIN games g ON g.name = v.game_name;

COMMIT;