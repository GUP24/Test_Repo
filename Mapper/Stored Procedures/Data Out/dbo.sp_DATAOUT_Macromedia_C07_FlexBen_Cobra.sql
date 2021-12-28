create procedure stage.sp_DATAOUT_Macromedia_C07_FlexBen_Cobra (	
						@intEmployersID 	as int,
						@intJobsID 		as int,
						@intFileLoadLogID	as int
						)
AS

/******************************************************************
Purpose :   This Proc will Extract the COBRA Information and
			put it into the Client COBRA Tables

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Richard W Collins	11/29/2004

History:	Richard W Collins	11/29/2004

			Richard W Collins	02/28/2005	Updated to support new COBRA EAP Product per ISD 2005.03
										
			Richard W Collins	04/04/2005	Updated to support additional dental, vision and FSA products per ISD 2005.05

			Thuy Bui			04/14/2005	Added Benefit Effective Date fields per ISD 2005.06	
			
			Jason Carden		Modified	7/26/2005	Per Quickbase Item #250
		 	Added logic to Employee address info.

Notes:		Thuy's notes:
			Per my conversation with Sharon, this is a summation of what involve in a COBRA feed.
			1) Depend on carrier, we will either send participant and dependent data in separate record format,
				which means different Mapper table.
			2) There are at least 3 passes use to populate data:
				a) First pass: get all COBRA information for participant store in PersonDependentCobraCoverage table.
					DependentsID would be null.
				b) Second pass: get all COBRA information for dependent store in PersonDependentCobraCoverage table.
					DependentsID would not be null.
				c) Third pass: get all COBRA information for dependent of people that eligible for COBRA due to certain
					events like Death, Termination, Class Change, ... that we have not reported already. Certain client
					will request that we report these dependent as participant.
*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)

DECLARE @varSQL 		varchar(1000)


/*
	DECLARE @intEmployersID 	as int
	DECLARE	@intJobsID 		as int
	DECLARE	@intFileLoadLogID	as int
	
	SET @intEmployersID 		= 62
	SET @intJobsID				= 603
	SET @intFileLoadLogID 		= -1
*/

SET NOCOUNT ON


/************************************************************
		Purge old data from table(s)
************************************************************/
--Purge the data for the load
DELETE
FROM	DataOutMacromediaC07FlexBenCobra
WHERE	mapJobsID = @intJobsID


IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 1
		GOTO 	ERRORHANDLER
	END


/************************************************************
		Populate Participant table with data from COBRA table
			Certain coverage(s)
			DependentsID from the COBRA table will be null
			We need to store additionnal information such as:
				ProductsID
				TableRecordID
				CoverageEndDate
			for each product in the DataOut table
		for certain eeEventsID only (?)
		like (Class Change [22], Termination [36], Death [37])
		Dead employees most likely will not be on the feed. Err them out.
************************************************************/
INSERT	INTO DataOutMacromediaC07FlexBenCobra (
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		--[RecordID],
		[PersonsID],
		[SubscriberMapperID],
		[IsSubscriber],
		[PersonsMapperID],
		[DependentsMapperID],
		[MapperID],
		[EmployeeSocialSecurityNumber],
		[EmployeeLastName],
		[EmployeeFirstName],
		[EmployeeMiddleInitial],
		[EmployeeAddressLine1],
		[EmployeeAddressLine2],
		[EmployeeCity],
		[EmployeeState],
		[EmployeeZipCode],
		[EmployeeCountry],
		[PhoneNumber],
		[EmployeeDateofHire],
		[EmployeeDateofTermination],
		[EmployeeDateofBirth],
		[EmployeeGender],
		[ProcessOrder],
		[IncludeInFile],
		[ArchiveData],
		[ErrorFlag],
		[ActionFlag]
		)
		(
		SELECT DISTINCT
				@intEmployersID,                                               -- [mapEmployersID]
				@intJobsID,            -- [mapJobsID]
				@intFileLoadLogID,                                             -- [mapFileLoadLogID]
				--RecordID,                                                     -- [RecordID]
				P.[PersonsID],                                                    -- [PersonsID]
				P.[MapperID],                                           -- [SubscriberMapperID]
				1,		                                                 -- [IsSubscriber]
				P.[MapperID],                                              -- [PersonsMapperID]
				NULL,                                           -- [DependentsMapperID]
				P.[MapperID],                                                     -- [MapperID]
				P.[SSN],                              -- [EmployeeSocialSecurityNumber]
				P.[LastName],                                           -- [EmployeeLastName]
				P.[FirstName],                                          -- [EmployeeFirstName]
				P.[MiddleName],                                      -- [EmployeeMiddleInitial]
				[Address] =	(case 
								when P.[state] = 'FC' then '601 Townsend St.'
								when P.[zip] = '99999' then '601 Townsend St.'
								else P.[Address]
								end),   							-- [EmployeeAddressLine1]
				[Address2] = (case 
								when P.[state] = 'FC' then ''
								when P.[zip] = '99999' then ''
								else P.[Address2]
								end),                                      -- [EmployeeAddressLine2]
				[City] =	(case 
								when P.[state] = 'FC' then 'San Francisco'
								when P.[zip] = '99999' then 'San Francisco'
								else P.[City]
								end),                                                -- [EmployeeCity]
				[State] =	(case 
								when P.[state] = 'FC' then 'CA'
								when P.[zip] = '99999' then 'CA'
								else P.[State]
								end),                                               -- [EmployeeState]
				[Zip] =		(case 
								when P.[state] = 'FC' then '94103'
								when P.[zip] = '99999' then '94103'								
								else P.[zip]
								end),                                            -- [EmployeeZipCode]
				NULL,                                             -- [EmployeeCountry]
				P.[HomePhone],                                                 -- [PhoneNumber]
				P.[HireDate],                                        -- [EmployeeDateofHire]
				P.[TerminationDate],                                 -- [EmployeeDateofTermination]
				P.[DateOfBirth],                                       -- [EmployeeDateofBirth]
				P.[eeGenderID],                                              -- [EmployeeGender]
				1,                                                 -- [ProcessOrder]
				1,                                                -- [IncludeInFile]
				1,                                                  -- [ArchiveData]
				NULL,                                                           -- [ErrorFlag]
				NULL															-- [ActionFlag]
		FROM 	Persons50 P 
				INNER JOIN PersonDependentCobraCoverage45 AS PDCC 	ON 	PDCC.[mapJobsID] 			= 	P.[mapJobsID]
																	AND	PDCC.[EmployersID]			=	P.[EmployersID]
																	AND	PDCC.[PersonsID] 			= 	P.[PersonsID]
																	AND	PDCC.[DependentsID] 		IS 	NULL						--	Employee
				INNER JOIN PersonCoverage50 AS PERCOV 				ON 	PERCOV.[mapJobsID] 			= 	P.[mapJobsID]
																	AND	PERCOV.[EmployersID]		=	P.[EmployersID]
																	AND PERCOV.[PersonsID]			= 	P.[PersonsID]
																	AND	PERCOV.[ProductsID] 		= 	PDCC.[ProductsID]
																	AND	PERCOV.[CoverageBeginDate] 	!= 	PDCC.[CoverageEndDate]
				INNER JOIN camProducts AS PROD 						ON 	PROD.[EmployersID]			=	PDCC.[EmployersID]
																	AND	PROD.[ProductsID]			= 	PDCC.[ProductsID]
																	AND	PROD.[EmployerKey] 			IN 	('1','2','3','19','29')				--	1 == Medical
																																			--	2 == Dental
																																			--	3 == Vision
																																			-- 19 == FSA
																																			-- 29 == EAP
				INNER JOIN camOptions AS OPT 						ON 	OPT.[EmployersID]			=	PDCC.[EmployersID]
																	AND	OPT.[ProductsID]			= 	PDCC.[ProductsID]
																	AND	OPT.[OptionsID]				= 	PDCC.[OptionsID]
																	AND	OPT.[OptOutFlag] 			= 	0
				INNER JOIN camEmployersLocation	AS EL				ON 	EL.[EmployersID]			=	P.[EmployersID]
																	AND	EL.[EmployersLocationID]	= 	P.[EmployersLocationID]
																	AND	EL.[LocationFlag] 			= 	0							-- 	Non Test Location
		WHERE 	P.[mapJobsID] 	= 	@intJobsID
		)


IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 2
		GOTO 	ERRORHANDLER
	END


/************************************************************
		Populate Dependent table with data from COBRA table
			Certain coverage(s)
			DependentsID from the COBRA table will not be null
			We need to store additionnal information such as:
				ProductsID
				TableRecordID
				CoverageEndDate
			for each product in the DataOut table
		for certain eeEventsID only (?)
		like (Termination [36] or other customize event [69])
************************************************************/
INSERT	INTO DataOutMacromediaC07FlexBenCobra (
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		--[RecordID],
		[PersonsID],
		[SubscriberMapperID],
		[IsSubscriber],
		[PersonsMapperID],
		[DependentsMapperID],
		[MapperID],
		[EmployeeSocialSecurityNumber],
		[EmployeeLastName],
		[EmployeeFirstName],
		[EmployeeMiddleInitial],
		[EmployeeAddressLine1],
		[EmployeeAddressLine2],
		[EmployeeCity],
		[EmployeeState],
		[EmployeeZipCode],
		[EmployeeCountry],
		[PhoneNumber],
		[EmployeeDateofHire],
		[EmployeeDateofTermination],
		[EmployeeDateofBirth],
		[EmployeeGender],
		[ProcessOrder],
		[IncludeInFile],
		[ArchiveData],
		[ErrorFlag],
		[ActionFlag]
		)
		(
		SELECT DISTINCT
				@intEmployersID,                                               -- [mapEmployersID]
				@intJobsID,                                                    -- [mapJobsID]
				@intFileLoadLogID,                                             -- [mapFileLoadLogID]
				--RecordID,                                                     -- [RecordID]
				P.[PersonsID],                                                    -- [PersonsID]
				P.[MapperID],                                           -- [SubscriberMapperID]
				1,		                                                 -- [IsSubscriber]
				P.[MapperID],                                              -- [PersonsMapperID]
				NULL,                                           -- [DependentsMapperID]
				P.[MapperID],                                                     -- [MapperID]
				P.[SSN],                              -- [EmployeeSocialSecurityNumber]
				P.[LastName],                                           -- [EmployeeLastName]
				P.[FirstName],                                          -- [EmployeeFirstName]
				P.[MiddleName],                                      -- [EmployeeMiddleInitial]
				[Address] =	(case 
								when P.[state] = 'FC' then '601 Townsend St.'
								when P.[zip] = '99999' then '601 Townsend St.'
								else P.[Address]
								end),   							-- [EmployeeAddressLine1]
				[Address2] = (case 
								when P.[state] = 'FC' then ''
								when P.[zip] = '99999' then ''
								else P.[Address2]
								end),                                      -- [EmployeeAddressLine2]
				[City] =	(case 
								when P.[state] = 'FC' then 'San Francisco'
								when P.[zip] = '99999' then 'San Francisco'
								else P.[City]
								end),                                                -- [EmployeeCity]
				[State] =	(case 
								when P.[state] = 'FC' then 'CA'
								when P.[zip] = '99999' then 'CA'
								else P.[State]
								end),                                               -- [EmployeeState]
				[Zip] =		(case 
								when P.[state] = 'FC' then '94103'
								when P.[zip] = '99999' then '94103'
								else P.[zip]
								end),                                            -- [EmployeeZipCode]
				NULL,                                             -- [EmployeeCountry]
				P.[HomePhone],                                                 -- [PhoneNumber]
				P.[HireDate],                                        -- [EmployeeDateofHire]
				P.[TerminationDate],                                 -- [EmployeeDateofTermination]
				P.[DateOfBirth],                                       -- [EmployeeDateofBirth]
				P.[eeGenderID],                                              -- [EmployeeGender]
				1,                                                 -- [ProcessOrder]
				1,                                                -- [IncludeInFile]
				1,                                                  -- [ArchiveData]
				NULL,                                                           -- [ErrorFlag]
				NULL															-- [ActionFlag]
		FROM 	Persons50 P 
				INNER JOIN PersonDependentCobraCoverage45 AS PDCC 	ON 	PDCC.[mapJobsID] 			= 	P.[mapJobsID]
																	AND	PDCC.[EmployersID]			=	P.[EmployersID]
																	AND	PDCC.[PersonsID] 			= 	P.[PersonsID]
																	AND	PDCC.[DependentsID] 		IS 	NOT NULL					--	Dependent
				INNER JOIN PersonCoverage50 AS PERCOV 				ON 	PERCOV.[mapJobsID] 			= 	P.[mapJobsID]
																	AND	PERCOV.[EmployersID]		=	P.[EmployersID]
																	AND PERCOV.[PersonsID]			= 	P.[PersonsID]
																	AND	PERCOV.[ProductsID] 		= 	PDCC.[ProductsID]
				INNER JOIN camProducts AS PROD						ON 	PROD.[EmployersID]			=	PDCC.[EmployersID]
																	AND	PROD.[ProductsID]			= 	PDCC.[ProductsID]
																	AND	PROD.[EmployerKey] 			IN 	('1','2','3','19','29')				--	1 == Medical
																																			--	2 == Dental
																																			--	3 == Vision
																																			-- 19 == FSA
																																			-- 29 == EAP
				INNER JOIN camOptions AS OPT 						ON 	OPT.[EmployersID]			=	PDCC.[EmployersID]
																	AND OPT.[ProductsID]			= 	PDCC.[ProductsID]
																	AND	OPT.[OptionsID]				= 	PDCC.[OptionsID]
																	AND	OPT.[OptOutFlag] 			= 	0
				INNER JOIN camEmployersLocation	AS EL				ON 	EL.[EmployersID]			=	P.[EmployersID]
																	AND	EL.[EmployersLocationID] 	= 	P.[EmployersLocationID]
																	AND	EL.[LocationFlag] 			= 	0							-- 	Non Test Location
				INNER JOIN Dependents50	AS D						ON 	D.[mapJobsID]				= 	P.[mapJobsID]
																	AND	D.[EmployersID]				=	P.[EmployersID]
																	AND	D.[PersonsID]				= 	P.[PersonsID]
				INNER JOIN DependentCoverage50 AS DC 				ON	DC.[mapJobsID]				= 	D.[mapJobsID]
																	AND	DC.[EmployersID]			=	D.[EmployersID]
																	AND	DC.[DependentsID] 			= 	D.[DependentsID]
																	AND	DC.[DependentsID] 			= 	PDCC.[DependentsID]
																	AND DC.[PersonsCoverageID]		= 	PERCOV.[PersonsCoverageID]
																	AND	DC.[eeEventID]				= 	PDCC.[eeEventsID]	--CCR Added More Join to force strict on same event
																	AND	DC.[EventDate] 				= 	PDCC.[EventDate]
																	AND	DC.[CoverageBeginDate] 		!= 	PDCC.[CoverageEndDate]
		WHERE 	P.[mapJobsID] 	= 	@intJobsID
		)


IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 3
		GOTO 	ERRORHANDLER
	END


/************************************************************
		Populate Dependent table with data from COBRA table
			Certain coverage(s)
			DependentsID from the COBRA table will not be null
			We need to store additionnal information such as:
				ProductsID
				TableRecordID
				CoverageEndDate
			for each product in the DataOut table
		for certain eeEventsID only (?)
		like (Termination [36] or other customize event [69])
************************************************************/
-- Create Temp Table to hold Dependent Data
create table #Dependents 
	(
		PersonsID 			int,
		PersonsMapperID 	uniqueidentifier,
		DependentsID 		int,
		DependentsMapperID 	uniqueidentifier,
		DepSSN 				varchar(12),
		DepFirstName 		varchar(50),
		DepLastName 		varchar(50),
		DepDateOfBirth 		varchar(10),
		IsSpouse 			varchar(20),
		DepOrder 			int
	)

-- Fill the Temp Table
insert 	into #Dependents	
		(
		PersonsID,
		PersonsMapperID,
		DependentsID,
		DependentsMapperID,
		DepSSN,
		DepFirstName,
		DepLastName,
		DepDateOfBirth,
		IsSpouse
		)
select 	distinct
		P.PersonsID,
		P.MapperID,
		D.DependentsID,
		D.MapperID,
		D.SSN,
		D.FirstName,
		D.LastName,
		convert(varchar, D.DateOfBirth, 101),
		case eeDependentRelationID 
			when 2 then 1 
			else 0 
		end
FROM 	Persons50 P 
		INNER JOIN PersonDependentCobraCoverage45 AS PDCC 	ON 	PDCC.[mapJobsID] 			= 	P.[mapJobsID]
															AND	PDCC.[EmployersID]			=	P.[EmployersID]
															AND	PDCC.[PersonsID] 			= 	P.[PersonsID]
															AND	PDCC.[DependentsID] 		IS 	NOT NULL					--	Dependent
		INNER JOIN PersonCoverage50 AS PERCOV 				ON 	PERCOV.[mapJobsID] 			= 	P.[mapJobsID]
															AND	PERCOV.[EmployersID]		=	P.[EmployersID]
															AND PERCOV.[PersonsID]			= 	P.[PersonsID]
															AND	PERCOV.[ProductsID] 		= 	PDCC.[ProductsID]
		INNER JOIN camProducts AS PROD						ON 	PROD.[EmployersID]			=	PDCC.[EmployersID]
															AND	PROD.[ProductsID]			= 	PDCC.[ProductsID]
															AND	PROD.[EmployerKey] 			IN 	('1','2','3','19','29')				--	1 == Medical
																																	--	2 == Dental
																																	--	3 == Vision
																																	-- 19 == FSA
																																	-- 29 == EAP
		INNER JOIN camOptions AS OPT 						ON 	OPT.[EmployersID]			=	PDCC.[EmployersID]
															AND OPT.[ProductsID]			= 	PDCC.[ProductsID]
															AND	OPT.[OptionsID]				= 	PDCC.[OptionsID]
															AND	OPT.[OptOutFlag] 			= 	0
		INNER JOIN camEmployersLocation	AS EL				ON 	EL.[EmployersID]			=	P.[EmployersID]
															AND	EL.[EmployersLocationID] 	= 	P.[EmployersLocationID]
															AND	EL.[LocationFlag] 			= 	0							-- 	Non Test Location
		INNER JOIN Dependents50	AS D						ON 	D.[mapJobsID]				= 	P.[mapJobsID]
															AND	D.[EmployersID]				=	P.[EmployersID]
															AND	D.[PersonsID]				= 	P.[PersonsID]
		INNER JOIN DependentCoverage50 AS DC 				ON	DC.[mapJobsID]				= 	D.[mapJobsID]
															AND	DC.[EmployersID]			=	D.[EmployersID]
															AND	DC.[DependentsID] 			= 	D.[DependentsID]
															AND	DC.[DependentsID] 			= 	PDCC.[DependentsID]
															AND DC.[PersonsCoverageID]		= 	PERCOV.[PersonsCoverageID]
															AND	DC.[eeEventID]				= 	PDCC.[eeEventsID]	--CCR Added More Join to force strict on same event
															AND	DC.[EventDate] 				= 	PDCC.[EventDate]
															AND	DC.[CoverageBeginDate] 		!= 	PDCC.[CoverageEndDate]
WHERE 	P.[mapJobsID] 			= 	@intJobsID


IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 4
		GOTO 	ERRORHANDLER
	END


/************************************************************
		Populate Dependent table with data not from COBRA table
			Certain coverage(s)
			DependentsID from the COBRA table will not be null
			We need to store additionnal information such as:
				ProductsID
				TableRecordID
				CoverageEndDate
			for each product
		for certain eeEventsID only (?) 
		like (Termination [36] or other customize event [69])
		but they were not populated previously
************************************************************/
insert 	into #Dependents	
		(
		PersonsID,
		PersonsMapperID,
		DependentsID,
		DependentsMapperID,
		DepSSN,
		DepFirstName,
		DepLastName,
		DepDateOfBirth,
		IsSpouse
		)
select 	distinct
		P.PersonsID,
		P.MapperID,
		D.DependentsID,
		D.MapperID,
		D.SSN,
		D.FirstName,
		D.LastName,
		convert(varchar, D.DateOfBirth, 101),
		case eeDependentRelationID 
			when 2 then 1 
			else 0 
		end
FROM 	Persons50 P 
		INNER JOIN PersonDependentCobraCoverage45 AS PDCC 	ON 	PDCC.[mapJobsID] 			= 	P.[mapJobsID]
															AND	PDCC.[EmployersID]			=	P.[EmployersID]
															AND	PDCC.[PersonsID] 			= 	P.[PersonsID]
															AND	PDCC.[DependentsID] 		IS 	NULL						--	Dependent
															AND	PDCC.[eeEventsID] 			IN 	(36, 37)					-- 	36	== 	Status to Termination
																															--	37	==	Status to Death
		INNER JOIN PersonCoverage50 AS PERCOV				ON 	PERCOV.[mapJobsID] 			= 	P.[mapJobsID]
															AND	PERCOV.[EmployersID]		=	P.[EmployersID]
															AND	PERCOV.[PersonsID]			= 	P.[PersonsID]
															AND	PERCOV.[ProductsID] 		= 	PDCC.[ProductsID]
		INNER JOIN camProducts AS PROD 						ON 	PROD.[EmployersID]			=	PDCC.[EmployersID]
															AND	PROD.[ProductsID]			= 	PDCC.[ProductsID]
															AND	PROD.[EmployerKey] 			IN 	('1','2','3','19','29')				--	1 == Medical
																																	--	2 == Dental
																																	--	3 == Vision
																																	-- 19 == FSA
																																	-- 29 == EAP
		INNER JOIN camOptions AS OPT 						ON 	OPT.[EmployersID]			=	PDCC.[EmployersID]
															AND OPT.[ProductsID]			= 	PDCC.[ProductsID]
															AND	OPT.[OptionsID]				= 	PDCC.[OptionsID]
															AND	OPT.[OptOutFlag] 			= 	0
		INNER JOIN camEmployersLocation	AS EL				ON 	EL.[EmployersID]			=	P.[EmployersID]
															AND	EL.[EmployersLocationID] 	= 	P.[EmployersLocationID]
															AND	EL.[LocationFlag] 			= 	0							-- 	Non Test Location
		INNER JOIN Dependents50	AS D						ON 	D.[mapJobsID]				= 	P.[mapJobsID]
															AND	D.[EmployersID]				=	P.[EmployersID]
															AND	D.[PersonsID]				= 	P.[PersonsID]
															AND	D.[MapperID] NOT IN 
																(
																	SELECT	DISTINCT [DependentsMapperID]
																	FROM   	#Dependents
																)
		INNER JOIN DependentCoverage50 AS DC 				ON	DC.[mapJobsID] 				= 	D.[mapJobsID]
															AND	DC.[EmployersID]			=	D.[EmployersID]
															AND	DC.[DependentsID] 			= 	D.[DependentsID]
															AND	DC.[PersonsCoverageID]		= 	PERCOV.[PersonsCoverageID]
															AND	DC.[eeEventID]				= 	PDCC.[eeEventsID]	--CCR Added More Join to force strict on same event
															AND	DC.[EventDate] 				= 	PDCC.[EventDate]
															AND	DC.[CoverageBeginDate] 		!= 	PDCC.[CoverageEndDate]
WHERE 	P.[mapJobsID]			= 	@intJobsID
		

IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 5
		GOTO 	ERRORHANDLER
	END


-- Loop through records and set the Sort Order
declare @i int

set @i = 1

while @i <=8
	begin
		update 	t
		set 	DepOrder = @i
		from 	#Dependents t
				join 	(
							select 	t.PersonsID, 'MinDependentsID' = min(t.DependentsID)
							from 	#Dependents t
							where 	t.DepOrder is null
							and		t.IsSpouse = 0
							group by 
									t.PersonsID
						) as a
					on 	t.PersonsID 	= 	a.PersonsID
					and t.DependentsID 	= 	a.MinDependentsID
		set @i = @i + 1
	end


-- UPDATE the Dependent Fields with the SPOUSE data in the #Dependents temp table.
UPDATE 	DO
SET	
		[SpouseSocialSecurityNumber] 	= 	t_spouse.DepSSN,
		[SpouseLastName]				= 	t_spouse.DepLastName,
		[SpouseFirstName]				= 	t_spouse.DepFirstName,
		[SpouseDateofBirth]				= 	t_spouse.DepDateOfBirth
from 	DataOutMacromediaC07FlexBenCobra DO
		left outer join #Dependents t_spouse	on 	DO.PersonsID 		= 	t_spouse.PersonsID
												and t_spouse.IsSpouse 	= 	1


-- UPDATE the Dependent Fields with the NON-SPOUSE data in the #Dependents temp table.
UPDATE 	DO
SET	
		[Dependant1SocialSecurityNum] 	= 	t1.DepSSN,
		[Dependant1LastName]			= 	t1.DepLastName,
		[Dependant1FirstName]			= 	t1.DepFirstName,
		[Dependant1DateofBirth]			= 	t1.DepDateOfBirth,
		[Dependant2SocialSecurityNum] 	= 	t2.DepSSN,
		[Dependant2LastName]			= 	t2.DepLastName,
		[Dependant2FirstName]			= 	t2.DepFirstName,
		[Dependant2DateofBirth]			= 	t2.DepDateOfBirth,
		[Dependant3SocialSecurityNum] 	= 	t3.DepSSN,
		[Dependant3LastName]			= 	t3.DepLastName,
		[Dependant3FirstName]			= 	t3.DepFirstName,
		[Dependant3DateofBirth]			= 	t3.DepDateOfBirth,
		[Dependant4SocialSecurityNum] 	= 	t4.DepSSN,
		[Dependant4LastName]			= 	t4.DepLastName,
		[Dependant4FirstName]			= 	t4.DepFirstName,
		[Dependant4DateofBirth]			= 	t4.DepDateOfBirth,
		[Dependant5SocialSecurityNum] 	= 	t5.DepSSN,
		[Dependant5LastName]			= 	t5.DepLastName,
		[Dependant5FirstName]			= 	t5.DepFirstName,
		[Dependant5DateofBirth]			= 	t5.DepDateOfBirth,
		[Dependant6SocialSecurityNum] 	= 	t6.DepSSN,
		[Dependant6LastName]			= 	t6.DepLastName,
		[Dependant6FirstName]			= 	t6.DepFirstName,
		[Dependant6DateofBirth]			= 	t6.DepDateOfBirth,
		[Dependant7SocialSecurityNum] 	= 	t7.DepSSN,
		[Dependant7LastName]			= 	t7.DepLastName,
		[Dependant7FirstName]			= 	t7.DepFirstName,
		[Dependant7DateofBirth]			= 	t7.DepDateOfBirth,
		[Dependant8SocialSecurityNum] 	= 	t8.DepSSN,
		[Dependant8LastName]			= 	t8.DepLastName,
		[Dependant8FirstName]			= 	t8.DepFirstName,
		[Dependant8DateofBirth]			= 	t8.DepDateOfBirth
from 	DataOutMacromediaC07FlexBenCobra DO
		left outer join #Dependents t1	on 	DO.PersonsID 	= 	t1.PersonsID
										and t1.DepOrder 	= 	1
		left outer join #Dependents t2	on 	DO.PersonsID 	= 	t2.PersonsID
										and t2.DepOrder 	= 	2
		left outer join #Dependents t3	on 	DO.PersonsID 	= 	t3.PersonsID
										and t3.DepOrder 	= 	3
		left outer join #Dependents t4	on 	DO.PersonsID 	= 	t4.PersonsID
										and t4.DepOrder 	= 	4
		left outer join #Dependents t5	on 	DO.PersonsID 	= 	t5.PersonsID
										and t5.DepOrder 	= 	5
		left outer join #Dependents t6	on 	DO.PersonsID 	= 	t6.PersonsID
										and t6.DepOrder 	= 	6
		left outer join #Dependents t7	on 	DO.PersonsID 	= 	t7.PersonsID
										and t7.DepOrder 	= 	7
		left outer join #Dependents t8	on 	DO.PersonsID 	= 	t8.PersonsID
										and t8.DepOrder 	= 	8


-- clean up 
drop table #Dependents


/************************************************************
		Populate Medical TableRecordID
************************************************************/
UPDATE	DO
SET		[QualifyingEventType] 	= 	PDCC.[eeEventsID],
		[QualifyingEventDate] 	= 	PDCC.[EventDate],
		[TableRecordIDMedical] 	= 	PDCC.[TableRecordID],
		[BenefitCode1] 			= 	OPT.[EmployerKey],
		[BenefitTier1] 			= 	PDCC.[eeCoverageLevelsID],
		[BenefitEffectiveDate1] = 	PC.[CoverageChangeDate]
FROM	DataOutMacromediaC07FlexBenCobra DO
		INNER JOIN PersonDependentCobraCoverage45  	AS PDCC		ON 	PDCC.[mapJobsID] 		= 	DO.[mapJobsID]
																AND PDCC.[PersonsID] 		= 	DO.[PersonsID]
		INNER JOIN PersonCoverage50 				AS PC 		ON 	PC.[mapJobsID] 			= 	PDCC.[mapJobsID]
																AND PC.[EmployersID]		= 	PDCC.[EmployersID]
																AND PC.[PersonsID] 			= 	PDCC.[PersonsID]
																AND	PC.[ProductsID]			= 	PDCC.[ProductsID]
		INNER JOIN camProducts 						AS PROD		ON 	PROD.[EmployersID] 		= 	PDCC.[EmployersID]
																AND PROD.[ProductsID]		= 	PDCC.[ProductsID]
																AND	PROD.[EmployerKey] 		= 	'1'				-- 1 == Medical
		INNER JOIN camOptions 						OPT 		ON 	OPT.[EmployersID] 		= 	PDCC.[EmployersID]
																AND	OPT.[ProductsID] 		= 	PDCC.[ProductsID]
																AND	OPT.[OptionsID] 		= 	PDCC.[OptionsID]
																
WHERE	DO.[mapJobsID] = @intJobsID



IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 8
		GOTO 	ERRORHANDLER
	END

/************************************************************
		Populate Dental TableRecordID 
************************************************************/
UPDATE	DO
SET		[QualifyingEventType] 	= 	PDCC.[eeEventsID],
		[QualifyingEventDate] 	= 	PDCC.[EventDate],
		[TableRecordIDDental] 	= 	PDCC.[TableRecordID],
		[BenefitCode2] 			= 	OPT.[EmployerKey],
		[BenefitTier2] 			= 	PDCC.[eeCoverageLevelsID],
		[BenefitEffectiveDate2] = 	PC.[CoverageChangeDate]
FROM	DataOutMacromediaC07FlexBenCobra DO
		INNER JOIN PersonDependentCobraCoverage45  	AS PDCC		ON 	PDCC.[mapJobsID] 		= 	DO.[mapJobsID]
																AND PDCC.[PersonsID] 		= 	DO.[PersonsID]
		INNER JOIN PersonCoverage50 				AS PC 		ON 	PC.[mapJobsID] 			= 	PDCC.[mapJobsID]
																AND PC.[EmployersID]		= 	PDCC.[EmployersID]
																AND PC.[PersonsID] 			= 	PDCC.[PersonsID]
																AND	PC.[ProductsID]			= 	PDCC.[ProductsID]
		INNER JOIN camProducts 						AS PROD		ON 	PROD.[EmployersID] 		= 	PDCC.[EmployersID]
																AND PROD.[ProductsID]		= 	PDCC.[ProductsID]
																AND	PROD.[EmployerKey] 		= 	'2'				-- 2 == Dental
		INNER JOIN camOptions 						OPT 		ON 	OPT.[EmployersID] 		= 	PDCC.[EmployersID]
																AND	OPT.[ProductsID] 		= 	PDCC.[ProductsID]
																AND	OPT.[OptionsID] 		= 	PDCC.[OptionsID]
																
WHERE	DO.[mapJobsID] = @intJobsID



IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 8
		GOTO 	ERRORHANDLER
	END


/************************************************************
		Populate Vision TableRecordID
************************************************************/
UPDATE	DO
SET		[QualifyingEventType] 	= 	PDCC.[eeEventsID],
		[QualifyingEventDate] 	= 	PDCC.[EventDate],
		[TableRecordIDVision] 	= 	PDCC.[TableRecordID],
		[BenefitCode3] 			= 	OPT.[EmployerKey],
		[BenefitTier3] 			= 	PDCC.[eeCoverageLevelsID],
		[BenefitEffectiveDate3] = 	PC.[CoverageChangeDate]
FROM	DataOutMacromediaC07FlexBenCobra DO
		INNER JOIN PersonDependentCobraCoverage45  	AS PDCC		ON 	PDCC.[mapJobsID] 		= 	DO.[mapJobsID]
																AND PDCC.[PersonsID] 		= 	DO.[PersonsID]
		INNER JOIN PersonCoverage50 				AS PC 		ON 	PC.[mapJobsID] 			= 	PDCC.[mapJobsID]
																AND PC.[EmployersID]		= 	PDCC.[EmployersID]
																AND PC.[PersonsID] 			= 	PDCC.[PersonsID]
																AND	PC.[ProductsID]			= 	PDCC.[ProductsID]
		INNER JOIN camProducts 						AS PROD		ON 	PROD.[EmployersID] 		= 	PDCC.[EmployersID]
																AND PROD.[ProductsID]		= 	PDCC.[ProductsID]
																AND	PROD.[EmployerKey] 		= 	'3'				-- 3 == Vision
		INNER JOIN camOptions 						OPT 		ON 	OPT.[EmployersID] 		= 	PDCC.[EmployersID]
																AND	OPT.[ProductsID] 		= 	PDCC.[ProductsID]
																AND	OPT.[OptionsID] 		= 	PDCC.[OptionsID]
																
WHERE	DO.[mapJobsID] = @intJobsID



IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 8
		GOTO 	ERRORHANDLER
	END

	
/************************************************************
		Populate FSA TableRecordID
************************************************************/
UPDATE	DO
SET		[QualifyingEventType] 	= 	PDCC.[eeEventsID],
		[QualifyingEventDate] 	= 	PDCC.[EventDate],
		[TableRecordIDFSA] 		= 	PDCC.[TableRecordID],
		[BenefitCode4] 			= 	OPT.[EmployerKey],
		[BenefitTier4] 			= 	PC.[MonthlyCostPre],
		[BenefitEffectiveDate4] = 	PC.[CoverageChangeDate]
FROM	DataOutMacromediaC07FlexBenCobra DO
		INNER JOIN PersonDependentCobraCoverage45  	AS PDCC		ON 	PDCC.[mapJobsID] 		= 	DO.[mapJobsID]
																AND PDCC.[PersonsID] 		= 	DO.[PersonsID]
		INNER JOIN PersonCoverage50 				AS PC 		ON 	PC.[mapJobsID] 			= 	PDCC.[mapJobsID]
																AND PC.[EmployersID]		= 	PDCC.[EmployersID]
																AND PC.[PersonsID] 			= 	PDCC.[PersonsID]
																AND	PC.[ProductsID]			= 	PDCC.[ProductsID]
		INNER JOIN camProducts 						AS PROD		ON 	PROD.[EmployersID] 		= 	PDCC.[EmployersID]
																AND PROD.[ProductsID]		= 	PDCC.[ProductsID]
																AND	PROD.[EmployerKey] 		= 	'19'				-- 19 == FSA
		INNER JOIN camOptions 						OPT 		ON 	OPT.[EmployersID] 		= 	PDCC.[EmployersID]
																AND	OPT.[ProductsID] 		= 	PDCC.[ProductsID]
																AND	OPT.[OptionsID] 		= 	PDCC.[OptionsID]
																
WHERE	DO.[mapJobsID] = @intJobsID



IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 8
		GOTO 	ERRORHANDLER
	END
	

/************************************************************
		Populate EAP TableRecordID
************************************************************/
UPDATE	DO
SET		[QualifyingEventType] 	= 	PDCC.[eeEventsID],
		[QualifyingEventDate] 	= 	PDCC.[EventDate],
		[TableRecordIDEAP] 		= 	PDCC.[TableRecordID],
		[BenefitCode5] 			= 	PROD.[EmployerKey],
		[BenefitTier5] 			= 	'FAM',
		[BenefitEffectiveDate5] = 	PC.[CoverageChangeDate]
FROM	DataOutMacromediaC07FlexBenCobra DO
		INNER JOIN PersonDependentCobraCoverage45  	AS PDCC		ON 	PDCC.[mapJobsID] 		= 	DO.[mapJobsID]
																AND PDCC.[PersonsID] 		= 	DO.[PersonsID]
		INNER JOIN PersonCoverage50 				AS PC 		ON 	PC.[mapJobsID] 			= 	PDCC.[mapJobsID]
																AND PC.[EmployersID]		= 	PDCC.[EmployersID]
																AND PC.[PersonsID] 			= 	PDCC.[PersonsID]
																AND	PC.[ProductsID]			= 	PDCC.[ProductsID]
		INNER JOIN camProducts 						AS PROD		ON 	PROD.[EmployersID] 		= 	PDCC.[EmployersID]
																AND PROD.[ProductsID]		= 	PDCC.[ProductsID]
																AND	PROD.[EmployerKey] 		= 	'29'				-- 29 == EAP
		INNER JOIN camOptions 						OPT 		ON 	OPT.[EmployersID] 		= 	PDCC.[EmployersID]
																AND	OPT.[ProductsID] 		= 	PDCC.[ProductsID]
																AND	OPT.[OptionsID] 		= 	PDCC.[OptionsID]
WHERE	DO.[mapJobsID] = @intJobsID



IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 9
		GOTO 	ERRORHANDLER
	END


/************************************************************
		Err out Death employee record
************************************************************/


/************************************************************
		Err out record that has a COBRA record but the
		coverage end date of current coverage record is null
************************************************************/


RETURN


ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 	THEN 'Error There was a Problem Deleting data from DataOutMacromediaC07FlexBenCobra table.'
			WHEN 2 	THEN 'Error There was a Problem Inserting data into DataOutMacromediaC07FlexBenCobra.'
			WHEN 4 	THEN 'Error There was a Problem Inserting data into #Dependents.'
			WHEN 5 	THEN 'Error There was a Problem Inserting data into #Dependents 2.'
			WHEN 8 	THEN 'Error There was a Problem Populating data into DataOutMacromediaC07FlexBenCobra (Medical). Option #1'
			WHEN 9 	THEN 'Error There was a Problem Populating data into DataOutMacromediaC07FlexBenCobra (Medical). Option #2'
			WHEN 10	THEN 'Error There was a Problem Populating data into DataOutMacromediaC07FlexBenCobra (Medical). Option #3'
			WHEN 11	THEN 'Error There was a Problem Populating data into DataOutMacromediaC07FlexBenCobra (Medical). Option #4'
			WHEN 12	THEN 'Error There was a Problem Populating data into DataOutMacromediaC07FlexBenCobra (Medical). Option #5'
			WHEN 13	THEN 'Error There was a Problem Populating data into DataOutMacromediaC07FlexBenCobra (EAP).'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN 

go
dba.stagetodbo
go
