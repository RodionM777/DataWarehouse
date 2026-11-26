drop table if exists "usage_ingredient_bridge";
drop table if exists "usage";
drop table if exists "ingredient";
drop table if exists "machine";

create table "machine" -- (Dimension Table) -- One tuple describes an individual machine, that the laundry network owns
(
    machine_id bigint identity(1, 1), -- (%s, PK): Machine Identifier
    machine_serial varchar(127) not null, -- (%s, BK): Unique machine model serial number
    brand varchar(127) not null, -- (%s): Brand of the machine
    model varchar(127) not null, -- (%s): Model of the machine
    type varchar(127) not null, -- (%s): Type of the machine. Allowed values: ('Washing Machine', 'Dryer')
    max_load decimal(10, 2) not null, -- (%s): Maximum load the machine can take in kilograms
    primary key (machine_id),
    constraint machine_type_check
        check( type in ('Washing Machine', 'Dryer') )
);

create table "ingredient" -- (Dimension Table) -- One tuple describes the ingredient that can be used in a washing machine cycle
(
    ingredient_id bigint identity(1, 1), -- (%s, PK): Ingredient Identifier
    name varchar(max) not null, -- (%s, BK): Full name of the ingredient
    brand varchar(32) not null, -- (%s): Brand of the ingredient
    intensity varchar(255) not null, -- (%s): Category of the intensity of the ingredient. Allowed values: ('Low', 'Medium', 'High')
    primary key (ingredient_id),
    constraint ingredient_enum_check_intensity
        check( intensity in ('Low', 'Medium', 'High') )
);

create table "usage" -- (Fact Table) -- One tuple describes one fact of machine usage. (The definition of fact is described in detail in Dimension Model).
(
    usage_id bigint identity (1, 1), -- (%s, PK): Usage Identifier
    machine_id bigint not null, -- (%s, FK): Machine
    person_id bigint not null, -- (%s, FK): Person
    duration_minutes int not null, -- (%s): Length of machine cycle in minutes
    machine_load float not null, -- (%s): Actual Weight of the load in the machine
    satisfaction_level int not null, -- (%s): Allowed values: (1-5).
    use_count int not null default 1, -- (%s) always 1
    primary key (usage_id),
    constraint usage_machine_id
        foreign key (machine_id) references "machine" on update no action on delete no action,
    constraint usage_duration_minutes_check
        check( duration_minutes > 0 ),
    constraint usage_satisfaction_level_check
        check( satisfaction_level between 1 and 5 ),
    constraint usage_use_count_check
        check( use_count = 1 ),
    constraint usage_machine_load_check
        check( machine_load >= 0 )
);

create table "usage_ingredient_bridge"
(
    usage_id bigint,
    ingredient_id bigint,
    primary key (usage_id, ingredient_id),
    constraint usage_ingredient_bridge_usage_id
        foreign key (usage_id) references "usage" on update no action on delete no action,
    constraint usage_ingredient_bridge_ingredient_id
        foreign key (ingredient_id) references "ingredient" on update no action on delete no action
);

insert into machine (machine_serial, brand, model, type, max_load) values
('M001', 'BrandX', 'Model1', 'Washing Machine', 10.0),
('M002', 'BrandY', 'Model2', 'Dryer', 8.0);

insert into ingredient (name, brand, intensity) values
('DetergentA', 'BrandA', 'Medium'),
('DetergentB', 'BrandB', 'High');

insert into usage (machine_id, person_id, duration_minutes, machine_load, satisfaction_level) values
(1, 101, 30, 5.0, 4),
(2, 101, 20, 7.0, 2);

insert into usage_ingredient_bridge (usage_id, ingredient_id) values
(1, 1),
(1, 2),
(2, 1);


SELECT
    u.person_id,
    SUM(u.duration_minutes) as total_usage_duration,
    COUNT(DISTINCT uib.ingredient_id) as total_unique_ingredients_used
FROM usage AS u
JOIN usage_ingredient_bridge uib on u.usage_id = uib.usage_id
GROUP BY u.person_id;


WITH duration_by_person AS (
    SELECT
        person_id,
        SUM(duration_minutes) AS total_usage_duration
    FROM usage
    GROUP BY person_id
), ingredients_by_person AS (
    SELECT
        u.person_id,
        COUNT(DISTINCT uib.ingredient_id) AS total_unique_ingredients_used
    FROM usage AS u
    JOIN usage_ingredient_bridge AS uib
        ON u.usage_id = uib.usage_id
    GROUP BY u.person_id
)
SELECT
    d.person_id,
    d.total_usage_duration,
    i.total_unique_ingredients_used
FROM duration_by_person AS d
JOIN ingredients_by_person AS i
    ON d.person_id = i.person_id;