-- person reserves a machine for a period of time, they can then use it as many times as needed
-- a ticket is used to start a machine
-- -- person shows up, gets ticket -> no usage = left or no machine avaiable
-- -- no ticket = no show
-- a ticket can link to a reservation
-- a ticket can be printed but not used: (usage_id is NULL)
-- a ticket does not have to be reserved: (reservation_id is NULL)

-- a ticket should be able to start many machine cycles, unless each use requires a new ticket,
-- 	which then is linked to reservation again so (Reservation 0..1 -- 0..N Ticket)
--  this fixes the issue of multiple usage per unregistered person, although the same info is stored in usage.
--  
-----
-- if ticket dne:
--  reservation is for a machine, usage is for a machine,
-- !! there is no explicit real world link between usage and reservation, (how does the machine know that the reservant used it)
-----
-- Given that the ticket has to exist:
--  ticket machine, either prints an empty reservation ticket (or creates new one for NOW, t.b.c)
--  if a person needs to use a miachine multiple times, during their reserved timeslot, they get a new ticket.
-- ?? ticket should store machine_id? cause reservation knows the machine, so ticket gets that information?
--   issuing a ticket blocks the machine until the ticket is used (IMPROMPU RESERVATION?),
-- -- so the reservation itself would have to exist, then person_id would need to be nullable.
--   but it cant block it indefinitelly -> non reserved machines shouldn't be blocked
-- -- how to handle two people getting tickets for same machine? human decency ig.
-- SO ticket shouldn't have machine_id, its a simple one use entry,
-- !! the reserved tickets should only work for the reserved machine
create type intensity as enum ('Low', 'Medium', 'High');
create type machine_type as enum ('Washing Machine', 'Dryer');

create table person
(
	person_id bigserial,
	name varchar(255) not null,
	surname varchar(255) not null,
	primary key (person_id)
);

comment on table person is 'The individual who can use a laundry machine.';
comment on column person.person_id is 'Primary Key; Auto-Incremented Identifier Domain:';
comment on column person.name is 'Persons First (and middle) Name Domain: 255';
comment on column person.surname is 'Persons Surname Domain: 255';

create table location
(
	location_id bigserial,
	primary key (location_id)
);

comment on table location is 'Link table to EXCEL sheet data.';
comment on column location.location_id is 'Primary Key; Auto-Incremented Identifier Domain:';

create table machine
(
	machine_id bigserial,
	machine_serial varchar(127) not null,
	location_id bigint not null,
	primary key (machine_id),
	constraint machine_location_id
		foreign key (location_id) references location on update restrict on delete restrict
);

comment on table machine is 'A single machine utilized at a specific laundry location.';
comment on column machine.machine_id is 'Primary Key; Auto-Incremented Identifier Domain:';
comment on column machine.machine_serial is 'Serial number of a specific machine. Domain: Matching EXCEL sheet';
comment on column machine.location_id is 'Location Identifier Domain:';
comment on constraint machine_location_id on machine is 'at; Implementation of the n to one relationship between {} and {} ({}).';

create table ingredient
(
	ingredient_id bigserial,
	name text not null,
	intensity intensity not null,
	primary key (ingredient_id)
);

comment on table ingredient is 'Ingredient (detergent) that can be used during machine cycle.';
comment on column ingredient.ingredient_id is 'Primary Key; Auto-Incremented Identifier Domain:;';
comment on column ingredient.name is 'The name of a detergent that can be dispensed to a user, Domain:';
comment on column ingredient.intensity is 'The intensity of a detergent that can be dispensed to a user, Domain:';


create table usage
(
	usage_id bigserial,
	machine_id bigint not null,
	person_id bigint not null,
	start_datetime datetime not null,
	duration interval not null,
	ingredient_id bigint,
	load decimal(5,2) not null,
	primary key (usage_id),
	constraint usage_machine_id
		foreign key (machine_id) references machine on update restrict on delete restrict,
	constraint usage_ingredient_id
		foreign key (ingredient_id) references ingredient on update restrict on delete restrict,
	constraint usage_person_id
		foreign key (person_id) references person on update restrict on delete restrict,
);

comment on table usage is 'Machine Cycle Usage Log';
comment on column usage.usage_id is 'Primary Key; Auto-Incremented Identifier Domain:';
comment on column usage.start_datetime is 'The time and date at which the machine started its cycle, Domain: (YYYY-MM-SS HH:mm:ss)';
comment on column usage.duration is 'The duration of the entire cycle of the machine, Domain:';
comment on column usage.machine_id is 'Foreign Key; The Identifier of the machine being used. Domain:';
comment on column usage.ingredient_id is 'Foreign Key; The Identifier of the ingredient used in the machine Domain:';
comment on column usage.load is 'Total Weight of Laudry put into the machine Domain: kilograms';
comment on column usage.person_id is 'Foreign Key; The Identifier of the person who started the machine Domain:';
comment on constraint usage_machine_id on usage is 'involves; Implementation of the n to one relationship between {} and {} ({}).';
comment on constraint usage_ingredient_id on usage is 'with; Implementation of the n to one relationship between {} and {} ({}).';
comment on constraint usage_person_id on usage is 'by; Implementation of the n to one relationship between {} and {} ({}).';

create table satisfaction
(
	usage_id bigint not null,
	level int not null,
	description text,
	primary key (usage_id),
	unique (usage_id),
	constraint satisfaction_usage_id
		foreign key (usage_id) references usage on update restrict on delete restrict
);

comment on table satisfaction is 'Machine Cycle Satisfaction Log';
comment on column satisfaction.usage_id is 'Primary Key; Foreign Key; The Identifier used to distinguish usage Domain:';
comment on column satisfaction.level is 'Numeric satisfaction level, obtained from a post usage survey, Domain: (1:Not Satisfied-5:Satisfied)';
comment on column satisfaction.description is 'Text Review from the customer, the possible basis for the satisfaction level, Domain:';
comment on constraint satisfaction_usage_id on satisfaction is 'for; Implementation of the one to one relationship between {} and {} ({}).';