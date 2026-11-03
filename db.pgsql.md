---
title: "Databases Labolatory: Laundry"
geometry: margin=1cm
output: pdf_document
mainfont: "Segoe UI"
---

### 8. ERD:
![ERD Schema](db.pgsql.svg)

\pagebreak

### 9. ERD Description:

**Person**: The individual who can use a laundry machine.

- **person_id**:
	- Primary Key; Auto-Incremented Identifier  (Required).
	- *Domain*: Numerical .
- **name**:
	- Persons First (and middle) Name  (Required).
	- *Domain*: String Characters 255 .
- **surname**:
	- Persons Surname  (Required).
	- *Domain*: String Characters 255 .

**Location**: Link table to EXCEL sheet data.

- **location_id**:
	- Primary Key; Auto-Incremented Identifier  (Required).
	- *Domain*: Numerical .

**Machine**: A single machine utilized at a specific laundry location.

- **machine_id**:
	- Primary Key; Auto-Incremented Identifier  (Required).
	- *Domain*: Numerical .
- **machine_serial**:
	- Serial number of a specific machine.  (Required).
	- *Domain*: String Characters Matching EXCEL sheet .
- **location_id**:
	- Location Identifier  (Required).
	- *Domain*: Numerical (Set of ids from Location).
	- *Relation Definition*: Machine at Location\newline	-  Implementation of the n to one relationship between Machine and Location (at).

**Ingredient**: Ingredient (detergent) that can be used during machine cycle.

- **ingredient_id**:
	- Primary Key; Auto-Incremented Identifier  (Required).
	- *Domain*: Numerical; .
- **name**:
	- The name of a detergent that can be dispensed to a user,  (Required).
	- *Domain*: Long String .
- **intensity**:
	- The intensity of a detergent that can be dispensed to a user,  (Required).
	- *Domain*: Enum of ('Low', 'Medium', 'High').

**Usage**: Machine Cycle Usage Log

- **usage_id**:
	- Primary Key; Auto-Incremented Identifier  (Required).
	- *Domain*: Numerical .
- **machine_id**:
	- Foreign Key; The Identifier of the machine being used.  (Required).
	- *Domain*: Numerical (Set of ids from Machine).
	- *Relation Definition*: Usage involves Machine\newline	-  Implementation of the n to one relationship between Usage and Machine (involves).
- **person_id**:
	- Foreign Key; The Identifier of the person who started the machine  (Required).
	- *Domain*: Numerical (Set of ids from Person).
	- *Relation Definition*: Usage by Person\newline	-  Implementation of the n to one relationship between Usage and Person (by).
- **start_datetime**:
	- The time and date at which the machine started its cycle,  (Required).
	- *Domain*: Datetime (YYYY-MM-SS HH:mm:ss) .
- **duration**:
	- The duration of the entire cycle of the machine,  (Required).
	- *Domain*: Time Offset .
- **ingredient_id**:
	- Foreign Key; The Identifier of the ingredient used in the machine  (Optional).
	- *Domain*: Numerical (Set of ids from Ingredient).
	- *Relation Definition*: Usage with Ingredient\newline	-  Implementation of the n to one relationship between Usage and Ingredient (with).
- **load**:
	- Total Weight of Laudry put into the machine  (Required).
	- *Domain*: Decimal kilograms .

**Satisfaction**: Machine Cycle Satisfaction Log

- **usage_id**:
	- Primary Key; Foreign Key; The Identifier used to distinguish usage  (Required).
	- *Domain*: Numerical (Set of ids from Usage).
	- *Relation Definition*: Satisfaction for Usage\newline	-  Implementation of the one to one relationship between Satisfaction and Usage (for).
- **level**:
	- Numeric satisfaction level, obtained from a post usage survey,  (Required).
	- *Domain*: Numerical (1:Not Satisfied-5:Satisfied) .
- **description**:
	- Text Review from the customer, the possible basis for the satisfaction level,  (Optional).
	- *Domain*: Long String .


### 10. RDS:
- Person([person_id]{.underline}, name, surname)
- Location([location_id]{.underline})
- Machine([machine_id]{.underline}, machine_serial, location_id REF Location)
- Ingredient([ingredient_id]{.underline}, name, intensity)
- Usage([usage_id]{.underline}, machine_id REF Machine, person_id REF Person, start_datetime, duration, ingredient_id REF Ingredient, load)
- Satisfaction([usage_id]{.underline} REF Usage, level, description)
