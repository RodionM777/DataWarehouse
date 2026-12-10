IF NOT EXISTS (SELECT * FROM sys.databases WHERE name = N'Operational')
BEGIN CREATE DATABASE [Operational] COLLATE Latin1_General_100_BIN2_UTF8 END
GO

-- Switch to the Operational database
USE [Operational];
GO

create table "person"
(
    person_id bigint identity(1, 1),
    name varchar(255) not null,
    surname varchar(255) not null,
    primary key (person_id)
);

create table "location"
(
    location_id bigint identity(1, 1),
    primary key (location_id)
);

create table "machine"
(
    machine_id bigint identity(1, 1),
    machine_serial varchar(127) not null,
    location_id bigint not null,
    primary key (machine_id),
    constraint machine_location_id
        foreign key (location_id) references "location" on update no action on delete no action
);

create table "ingredient"
(
    ingredient_id bigint identity(1, 1),
    name varchar(max) not null,
    intensity varchar(255) not null,
    primary key (ingredient_id),
    constraint ingredient_enum_check_intensity
        check( intensity in ('Low', 'Medium', 'High') )
);

create table "usage"
(
    usage_id bigint identity(1, 1),
    machine_id bigint not null,
    person_id bigint not null,
    start_datetime datetime2 not null,
    duration     time not null,
    ingredient_id bigint,
    load decimal(5,2) not null,
    primary key (usage_id),
    constraint usage_machine_id
        foreign key (machine_id) references "machine" on update no action on delete no action,
    constraint usage_ingredient_id
        foreign key (ingredient_id) references "ingredient" on update no action on delete no action,
    constraint usage_person_id
        foreign key (person_id) references "person" on update no action on delete no action,
);

create table "satisfaction"
(
    usage_id bigint not null,
    level int not null,
    description varchar(max),
    primary key (usage_id),
    unique (usage_id),
    constraint satisfaction_usage_id
        foreign key (usage_id) references "usage" on update no action on delete no action
);

