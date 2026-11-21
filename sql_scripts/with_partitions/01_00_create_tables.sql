create table "person" -- (Dimension Table) -- One tuple describes one user of the laundry network
(
    person_id bigint identity(1, 1), -- (%s, PK): User Identifier
    pid bigint not null, -- (%s, BK): Person Identification Number
    name varchar(255) not null, -- (%s): Name of the User
    surname varchar(255) not null, -- (%s): Surname of the User
    is_current bit not null, -- (%s): 1 if information is current, otherwise 0 (SCD2 implementation)
    primary key (person_id),
    constraint person_is_current_check
        check( is_current in (0, 1) )
);

create table "location" -- (Dimension Table) -- One tuple describes on laundry location
(
    location_id bigint identity(1, 1), -- (%s, PK): Location Identifier
    district_name varchar(255) not null, -- (%s): District where the laundromat is located
    postal_code varchar(127) not null, -- (%s): Postal Code of the location where the laundromat is located
    street_and_building_number varchar(max) not null, -- (%s): Street and Building Number where the laundromat is located
    primary key (location_id)
);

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

create table "date" -- (Dimension Table) -- One tuple describes one day.
(
    date_id bigint identity(1, 1), -- (%s, PK): Date identifier
    date date not null, -- (%s): Calendar date
    year int not null, -- (4 digits): Year
    month varchar(10) not null, -- (%s): Month name (January, February, ..., December)
    month_no int not null, -- (%s): Month's numeric value
    day_of_week varchar(10) not null, -- (%s): Day of week (Monday, Tuesday, ..., Sunday)
    day_of_week_no int not null, -- (%s): Weekday's numeric value.
    working_day varchar(20) not null, -- (%s): Allowed values: day off, working day.
    vacation varchar(30) not null, -- (%s): Vacation time characteristics. Allowed values: non-holiday, winter holiday, summer holiday.
    holiday varchar(50) not null, -- (%s): Type of holiday. Allowed values: Christmas, Grandmother's day, Grandfather's day, etc.
    before_holiday varchar(67) not null, -- (%s): Allowed values: tomorrow is Grandmother's day, tomorrow is Grandfather's day, etc.
    primary key (date_id),
    constraint date_month_check
        check( month in ('January','February','March','April','May','June',
                         'July','August','September','October','November','December')),
    constraint date_month_no_check
        check( month_no between 1 and 12 ),
    constraint date_day_of_week_check
        check( day_of_week in ('Monday','Tuesday','Wednesday','Thursday',
                               'Friday','Saturday','Sunday')),
    constraint date_day_of_week_no_check
        check( day_of_week_no between 1 and 7 ),
    constraint date_working_day_check
        check( working_day in ('day off','working day')),
    constraint date_vacation_check
        check( vacation in ('non-holiday','winter holiday','summer holiday'))
);

create table "time" -- (Dimension Table) -- One tuple describes one hour (independent of date).
(
    time_id bigint identity(1, 1), -- (%s, PK): Time identifier
    hour int not null, -- (%s): Hour (values from 0 to 23)
    time_of_day varchar(30) not null, -- (%s): Time of day. Allowed values: between 0 and 8, between 9 and 12, between 13 and 15, between 16 and 20, between 21 and 23
    primary key (time_id),
    constraint time_hour_check
        check( hour between 0 and 23 ),
    constraint time_time_of_day_check
        check( time_of_day in ('between 0 and 8','between 9 and 12','between 13 and 15',
                               'between 16 and 20','between 21 and 23'))
);

create table "usage" -- (Fact Table) -- One tuple describes one fact of machine usage. (The definition of fact is described in detail in Dimension Model).
(
    usage_id bigint identity (1, 1), -- (%s, PK): Usage Identifier
    machine_id bigint not null, -- (%s, FK): Machine
    person_id bigint not null, -- (%s, FK): Person
    date_id bigint not null, -- (%s, FK): Start Date
    use_date datetime2 unique not null,
    time_id bigint not null, -- (%s, FK): Start Time
    duration_minutes int not null, -- (%s): Length of machine cycle in minutes
    ingredient_id bigint, -- (%s, FK): Ingredient
    location_id bigint not null, -- (%s, FK): Location
    machine_load float not null, -- (%s): Actual Weight of the load in the machine
    satisfaction_level int not null, -- (%s): Allowed values: (1-5).
    ingredient_used bit not null, -- (%s) 0 if ingredient_id is null else 1
    use_count int not null default 1, -- (%s) always 1
--     primary key (usage_id),
    constraint usage_time_id
        foreign key (time_id) references "time" on update no action on delete no action,
    constraint usage_date_id
        foreign key (date_id) references "date" on update no action on delete no action,
    constraint usage_machine_id
        foreign key (machine_id) references "machine" on update no action on delete no action,
    constraint usage_ingredient_id
        foreign key (ingredient_id) references "ingredient" on update no action on delete no action,
    constraint usage_person_id
        foreign key (person_id) references "person" on update no action on delete no action,
    constraint usage_location_id
        foreign key (location_id) references "location" on update no action on delete no action,
    constraint usage_duration_minutes_check
        check( duration_minutes > 0 ),
    constraint usage_satisfaction_level_check
        check( satisfaction_level between 1 and 5 ),
    constraint usage_ingredient_used_check
        check( ingredient_used in (0, 1) ),
    constraint usage_use_count_check
        check( use_count = 1 ),
    constraint usage_machine_load_check
        check( machine_load >= 0 )
) on PS_MACHINE_USAGE_UseDate (use_date);