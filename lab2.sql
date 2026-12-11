-- ============================================================
-- 1. Трек-номера корреспонденции, отправленной в конвертах
-- ============================================================

SELECT c.tracking_number
FROM correspondence AS c
JOIN mail_types AS m
     ON m.mail_type_id = c.mail_type_id
WHERE m.packaging ILIKE '%конверт%'
ORDER BY c.tracking_number;


-- ============================================================
-- 2. Виды корреспонденции, у которых средние длина, ширина
--    и высота находятся в пропорциональном соотношении
--
--    Условие пропорциональности:
--    средняя ширина² = средняя длина × средняя высота
-- ============================================================

SELECT m.type_name,
       ROUND(AVG(c.length), 2) AS average_length,
       ROUND(AVG(c.width), 2)  AS average_width,
       ROUND(AVG(c.height), 2) AS average_height
FROM mail_types AS m
JOIN correspondence AS c
     ON c.mail_type_id = m.mail_type_id
GROUP BY m.mail_type_id, m.type_name
HAVING ABS(
           AVG(c.width) * AVG(c.width)
           - AVG(c.length) * AVG(c.height)
       ) < 0.01
ORDER BY m.type_name;


-- ============================================================
-- 3. Создание таблицы по запросу № 1.
--    Добавляются параметры корреспонденции и вся информация
--    о соответствующем виде корреспонденции.
-- ============================================================

DROP TABLE IF EXISTS lab2_variant_25;

CREATE TABLE lab2_variant_25 AS
SELECT
    c.tracking_number,
    c.weight,
    c.length,
    c.width,
    c.height,
    c.sender_id,
    c.stamp_total,

    m.mail_type_id,
    m.type_name,
    m.packaging,
    m.min_weight,
    m.max_weight,
    m.min_length,
    m.min_width,
    m.min_height,
    m.max_length,
    m.max_width,
    m.max_height
FROM correspondence AS c
JOIN mail_types AS m
     ON m.mail_type_id = c.mail_type_id
WHERE m.packaging ILIKE '%конверт%';


-- Просмотр созданной таблицы
SELECT *
FROM lab2_variant_25
ORDER BY tracking_number;


-- ============================================================
-- 4. Добавление в созданную таблицу посылок,
--    размеры которых выходят за допустимые границы.
-- ============================================================

INSERT INTO lab2_variant_25
SELECT
    c.tracking_number,
    c.weight,
    c.length,
    c.width,
    c.height,
    c.sender_id,
    c.stamp_total,

    m.mail_type_id,
    m.type_name,
    m.packaging,
    m.min_weight,
    m.max_weight,
    m.min_length,
    m.min_width,
    m.min_height,
    m.max_length,
    m.max_width,
    m.max_height
FROM correspondence AS c
JOIN mail_types AS m
     ON m.mail_type_id = c.mail_type_id
WHERE
    (
        m.type_name ILIKE '%посыл%'
        OR m.packaging ILIKE '%короб%'
    )
    AND (
        c.length NOT BETWEEN m.min_length AND m.max_length
        OR c.width NOT BETWEEN m.min_width AND m.max_width
        OR c.height NOT BETWEEN m.min_height AND m.max_height
    );


-- ============================================================
-- 5. Для посылок в конвертах с дробным весом
--    увеличить длину, ширину и высоту на 1 см.
-- ============================================================

UPDATE lab2_variant_25
SET length = length + 1,
    width  = width + 1,
    height = height + 1
WHERE packaging ILIKE '%конверт%'
  AND weight <> TRUNC(weight)
RETURNING tracking_number, weight, length, width, height;


-- ============================================================
-- 6. Удалить записи, в трек-номерах которых есть
--    более одного пробела в начале или в конце.
-- ============================================================

DELETE FROM lab2_variant_25
WHERE tracking_number ~ '(^ {2,}| {2,}$)'
RETURNING tracking_number;


-- ============================================================
-- 7. Количество различных видов упаковки,
--    использованных для конвертов, бандеролей и посылок.
-- ============================================================

SELECT
    CASE
        WHEN m.packaging ILIKE '%конверт%'
            THEN 'Конверты'
        WHEN m.type_name ILIKE '%бандерол%'
            THEN 'Бандероли'
        WHEN m.type_name ILIKE '%посыл%'
             OR m.packaging ILIKE '%короб%'
            THEN 'Посылки'
    END AS category,
    COUNT(DISTINCT m.packaging) AS packaging_count
FROM correspondence AS c
JOIN mail_types AS m
     ON m.mail_type_id = c.mail_type_id
WHERE m.packaging ILIKE '%конверт%'
   OR m.type_name ILIKE '%бандерол%'
   OR m.type_name ILIKE '%посыл%'
   OR m.packaging ILIKE '%короб%'
GROUP BY
    CASE
        WHEN m.packaging ILIKE '%конверт%'
            THEN 'Конверты'
        WHEN m.type_name ILIKE '%бандерол%'
            THEN 'Бандероли'
        WHEN m.type_name ILIKE '%посыл%'
             OR m.packaging ILIKE '%короб%'
            THEN 'Посылки'
    END
ORDER BY category;