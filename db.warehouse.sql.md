### PERSON (Dimension Table)
*One tuple describes one user of the laundry network*
- **Person_Id** (Numeric, PK): User Identifier
- **Pid** (Numeric, BK): Person Identification Number
- **Name** (Varchar(255)): Name of the User
- **Surname** (Varchar(255)): Surname of the User
- **Is_Current** (Boolean): 1 if information is current, otherwise 0 (SCD2 implementation)

### LOCATION (Dimension Table)
*One tuple describes on laundry location*
- **Location_Id** (Numeric, PK): Location Identifier
- **District_Name** (Varchar(255)): District where the laundromat is located
- **Postal_Code** (Varchar(127)): Postal Code of the location where the laundromat is located
- **Street_And_Building_Number** (Varchar(Max)): Street and Building Number where the laundromat is located

### MACHINE (Dimension Table)
*One tuple describe an individual machine, that the laundry network owns*
- **Machine_Id** (Numeric, PK): Machine Identifier
- **Machine_Serial** (Varchar(127), BK): Unique machine model serial number
- **Brand** (Varchar(127)): Brand of the machine
- **Model** (Varchar(127)): Model of the machine
- **Type** (Varchar(127)): Type of the machine. Allowed values: ('Washing Machine', 'Dryer')
- **Max_Load** (Numeric(10, 2)): Maximum load the machine can take in kilograms

### INGREDIENT (Dimension Table)
*One tuple describes the ingredient that can be used in a washing machine cycle*
- **Ingredient_Id** (Numeric, PK): Ingredient Identifier
- **Name** (Varchar(Max), BK): Full name of the ingredient
- **"Brand?"** (Varchar(Max)): Brand of the ingredient
- **Intensity** (Varchar(255)): Category of the intensity of the ingredient. Allowed values: ('Low', 'Medium', 'High')

### DATE (Dimension Table)
*One tuple describes one day.*
- **Date_Id** (Numeric, PK): Date identifier
- **Date** (Date): Calendar date
- **Year** (4 digits): Year
- **Month** (Varchar(10)): Month name (January, February, ..., December)
- **Month_No** (Numeric): Month's numeric value
- **Day_Of_Week** (Varchar(10)): Day of week (Monday, Tuesday, ..., Sunday)
- **Day_Of_Week_No** (Numeric): Weekday's numeric value.
- **Working_Day** (Varchar(20)): Allowed values: day off, working day.
- **Vacation** (Varchar(30)): Vacation time characteristics. Allowed values: non-holiday, winter holiday, summer holiday.
- **Holiday** (Varchar(50)): Type of holiday. Allowed values: Christmas, Grandmother's day, Grandfather's day, etc.
- **Before_Holiday** (Varchar(67)): Allowed values: tomorrow is Grandmother's day, tomorrow is Grandfather's day, etc.

### TIME (Dimension Table)
*One tuple describes one hour (independent of date).*
- **Time_Id** (Numeric, PK): Time identifier
- **Hour** (Numeric): Hour (values from 0 to 23)
- **Time_Of_Day** (Varchar(30)): Time of day. Allowed values: between 0 and 8, between 9 and 12, between 13 and 15, between 16 and 20, between 21 and 23

### JUNK (Dimension Table)
*One tuple whatever*
- **Junk_Id** (Numeric, PK): Junk identifier
- **Satisfaction_Description** (Varchar(Max)): Textual Review of Service by Customer
- **Duration_Band** (Varchar(20)): Duration Band. Allowed values: ('-19', '20-39', '40-59', '60-79', '80-99', '100-119', '120-').
- **Machine_Load_Category** (Varchar(20)) Weight Category. Allowed values: ('-2', '2-4', '5-7', '8-10', '10-').

### USAGE (Fact Table)
*One tuple describes one fact of machine usage. (The definition of fact is described in detail in Dimension Model).*
- **Machine_Id** (Numeric, FK): Machine
- **Person_Id** (Numeric, FK): Person
- **Date_Id** (Numeric, FK): Start Date
- **Time_Id** (Numeric, FK): Start Time
- **Duration_Minutes** (Numeric): Length of machine cycle in minutes
- **Ingredient_Id** (Numeric, FK): Ingredient
- **Location_Id** (Numeric, FK): Location
- **Machine_Load** (Numeric): Actual Weight of the load in the machine
- **Satisfaction_Level** (Numeric): Allowed values: (1-5).
- **Ingredient_Used** (Boolean) 0 if ingredient_id is null else 1
- **Use_Count** (Boolean) always 1
- **Junk_Id** (Numeric, FK): Junk

