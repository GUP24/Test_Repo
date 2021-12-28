SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_DATAOUT_COBRA_Template    Script Date: 4/5/2002 10:25:34 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_DATAOUT_COBRA_Template]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_DATAOUT_COBRA_Template]
GO


CREATE PROCEDURE [dbo].[sp_DATAOUT_COBRA_Template] (	
						@intEmployersID 	as int,
						@intJobsID 			as int,
						@intFileLoadLogID	as int
						)
AS

/******************************************************************
Purpose :   This Proc will Extract the COBRA Information and
			put it into the Client COBRA Tables

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Thuy Bui				09/27/2004

History:	Thuy Bui				09/27/2004

			Thuy Bui				08/16/2005	Clean up

Notes:		Per my conversation with Sharon, this is a summation of what involve in a COBRA feed.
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
				d) Fourth pass: for customize event like (6x). For the customize event, we will need to do something 
					special.
*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)

DECLARE @varSQL 		varchar(1000)


/*
	DECLARE @intEmployersID 	as int
	DECLARE	@intJobsID 			as int
	DECLARE	@intFileLoadLogID	as int
	
	SET @intEmployersID 		= xxx
	SET @intJobsID 				= xxx
	SET @intFileLoadLogID 		= -1
*/

SET NOCOUNT ON


/************************************************************
		Purge old data from table(s)
************************************************************/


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
INSERT	INTO DataOutCobraParticipant(
		)
		(
		SELECT DISTINCT
				@intEmployersID,                                               -- [mapEmployersID]
				@intJobsID,                                                    -- [mapJobsID]
				@intFileLoadLogID,                                             -- [mapFileLoadLogID]
				--RecordID,                                                     -- [RecordID]
				P.[PersonsID],                                                    -- [PersonsID]
				P.[MapperID],                                              -- [PersonsMapperID]
				NULL,                                           				-- [DependentsMapperID]
				P.[MapperID],                                                     -- [MapperID]
				NULL,                                                           	-- [ErrorFlag]
				CAST(PDCC.[eeEventsID] AS varchar)                                  -- [ActionFlag]
		FROM 	Persons50 P 
				INNER JOIN PersonDependentCobraCoverage45 AS PDCC 	ON 	PDCC.[mapJobsID] 			= 	P.[mapJobsID]
																	AND	PDCC.[EmployersID]			=	P.[EmployersID]
																	AND	PDCC.[PersonsID] 			= 	P.[PersonsID]
																	AND	PDCC.[DependentsID] 		IS 	NULL								--	Employee
				INNER JOIN PersonCoverage50 AS PC 					ON 	PC.[mapJobsID] 				= 	P.[mapJobsID]
																	AND	PC.[EmployersID]			=	P.[EmployersID]
																	AND PC.[PersonsID]				= 	P.[PersonsID]
																	AND	PC.[ProductsID] 			= 	PDCC.[ProductsID]
																	-- TNB 20040924 CODECHANGE
																	-- We do not join on Option ID because for a class change & opt out
																	-- the option id on the COBRA table and coverage table will not match
																	-- AND	PC.[OptionsID]			= 	PDCC.[OptionsID]
																	AND	PC.[CoverageBeginDate] 		!= 	PDCC.[CoverageEndDate]
				INNER JOIN camProducts AS PROD 						ON 	PROD.[EmployersID]			=	PDCC.[EmployersID]
																	AND	PROD.[ProductsID]			= 	PDCC.[ProductsID]
																	AND	PROD.[EmployerKey] 			IN 	('1', '2', '19')					--	1 == Medical, 2 == Dental, 19 == FSA
																	--	Use cobra_flag if you want all products
																	--	AND		PROD.[COBRA_FLAG]	=	1
				INNER JOIN camOptions AS OPT 						ON 	OPT.[EmployersID]			=	PDCC.[EmployersID]
																	AND OPT.[ProductsID]			= 	PDCC.[ProductsID]
																	AND	OPT.[OptionsID]				= 	PDCC.[OptionsID]
																	AND	OPT.[OptOutFlag] 			= 	0
				INNER JOIN camEmployersLocation	AS EL				ON 	EL.[EmployersID]			=	P.[EmployersID]
																	AND	EL.[EmployersLocationID] 	= 	P.[EmployersLocationID]
																	AND	EL.[LocationFlag] 			= 	0									-- 	Non Test Location
		WHERE 	P.[mapJobsID] 				= 	@intJobsID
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
INSERT	INTO DataOutCobraDependent(
		)
		(
		SELECT DISTINCT
				@intEmployersID,                                               -- [mapEmployersID]
				@intJobsID,                                                    -- [mapJobsID]
				@intFileLoadLogID,                                             -- [mapFileLoadLogID]
				--RecordID,                                                     -- [RecordID]
				P.[PersonsID],                                                    -- [PersonsID]
				P.[MapperID],                                              -- [PersonsMapperID]
				D.[MapperID],                                           -- [DependentsMapperID]
				D.[MapperID],                                                     -- [MapperID]
				'D',                                                      -- [RecType]
				NULL,                                                           -- [ErrorFlag]
				CAST(PDCC.[eeEventsID] AS varchar)                                  -- [ActionFlag]
		FROM 	Persons50 P 
				INNER JOIN PersonDependentCobraCoverage45 AS PDCC 	ON 	PDCC.[mapJobsID] 			= 	P.[mapJobsID]
																	AND	PDCC.[EmployersID]			=	P.[EmployersID]
																	AND	PDCC.[PersonsID] 			= 	P.[PersonsID]
																	AND	PDCC.[DependentsID] 		IS 	NOT NULL							--	Dependent
				INNER JOIN PersonCoverage50 AS PC 					ON 	PC.[mapJobsID] 				= 	P.[mapJobsID]
																	AND	PC.[EmployersID]			=	P.[EmployersID]
																	AND PC.[PersonsID]				= 	P.[PersonsID]
																	AND	PC.[ProductsID] 			= 	PDCC.[ProductsID]
																	-- TNB 20040924 CODECHANGE
																	-- We do not join on Option ID because for a class change & opt out
																	-- the option id on the COBRA table and coverage table will not match
																	-- AND	PC.[OptionsID]			= 	PDCC.[OptionsID]
				INNER JOIN camProducts AS PROD 						ON 	PROD.[EmployersID]			=	PDCC.[EmployersID]
																	AND	PROD.[ProductsID]			= 	PDCC.[ProductsID]
																	AND	PROD.[EmployerKey] 		IN 	('1', '2', '19')					--	1 == Medical, 2 == Dental, 19 == FSA				
																	--	Use cobra_flag if you want all products
																	--	AND		PROD.[COBRA_FLAG]	=	1
				INNER JOIN camOptions AS OPT 						ON 	OPT.[EmployersID]			=	PDCC.[EmployersID]
																	AND OPT.[ProductsID]			= 	PDCC.[ProductsID]
																	AND	OPT.[OptionsID]				= 	PDCC.[OptionsID]
																	AND	OPT.[OptOutFlag] 			= 	0
				INNER JOIN camEmployersLocation	AS EL				ON 	EL.[EmployersID]			=	P.[EmployersID]
																	AND	EL.[EmployersLocationID] 	= 	P.[EmployersLocationID]
																	AND	EL.[LocationFlag] 			= 	0									-- 	Non Test Location
				INNER JOIN Dependents50	AS D						ON 	D.[mapJobsID]				= 	P.[mapJobsID]
																	AND	D.[EmployersID]				=	P.[EmployersID]
																	AND	D.[PersonsID]				= 	P.[PersonsID]
				INNER JOIN DependentCoverage50 AS DC 				ON	DC.[mapJobsID] 				= 	D.[mapJobsID]
																	AND	DC.[EmployersID]			=	D.[EmployersID]
																	AND	DC.[DependentsID] 			= 	D.[DependentsID]
																	AND	DC.[DependentsID] 			= 	PDCC.[DependentsID]
																	AND DC.[PersonsCoverageID]		= 	PC.[PersonsCoverageID]
																	AND	DC.[CoverageBeginDate] 		!= 	PDCC.[CoverageEndDate]
		WHERE 	P.[mapJobsID] 			= 	@intJobsID
		)
		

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
INSERT	INTO DataOutCobraDependent
		(
		)
		(
		SELECT DISTINCT
				@intEmployersID,                                               -- [mapEmployersID]
				@intJobsID,                                                    -- [mapJobsID]
				@intFileLoadLogID,                                             -- [mapFileLoadLogID]
				--RecordID,                                                     -- [RecordID]
				P.[PersonsID],                                                    -- [PersonsID]
				P.[MapperID],                                              -- [PersonsMapperID]
				D.[MapperID],                                           -- [DependentsMapperID]
				D.[MapperID],                                                     -- [MapperID]
				'D',                                                      -- [RecType]
				NULL,                                                           -- [ErrorFlag]
				CAST(PDCC.[eeEventsID] AS varchar)                                  -- [ActionFlag]
		FROM 	Persons50 P 
				INNER JOIN PersonDependentCobraCoverage45 AS PDCC 	ON 	PDCC.[mapJobsID] 			= 	P.[mapJobsID]
																	AND	PDCC.[EmployersID]			=	P.[EmployersID]
																	AND	PDCC.[PersonsID] 			= 	P.[PersonsID]
																	AND	PDCC.[DependentsID] 		IS 	NULL								--	Dependent
																	AND	PDCC.[eeEventsID] 			IN 	(22, 36, 37)						-- 	22	== 	Class Change
																																			-- 	36	== 	Status to Termination
																																			--	37	==	Death
				INNER JOIN PersonCoverage50 AS PC 					ON 	PC.[mapJobsID] 				= 	P.[mapJobsID]
																	AND	PC.[EmployersID]			=	P.[EmployersID]
																	AND PC.[PersonsID]				= 	P.[PersonsID]
																	AND	PC.[ProductsID] 			= 	PDCC.[ProductsID]
																	-- TNB 20040924 CODECHANGE
																	-- We do not join on Option ID because for a class change & opt out
																	-- the option id on the COBRA table and coverage table will not match
																	-- AND	PC.[OptionsID]			= 	PDCC.[OptionsID]
																	AND	PC.[eeCoverageLevelsID]		=	(Values for EE+Dep)
				INNER JOIN camProducts AS PROD 						ON 	PROD.[EmployersID]			=	PDCC.[EmployersID]
																	AND	PROD.[ProductsID]			= 	PDCC.[ProductsID]
																	AND	PROD.[EmployerKey] 		IN 	('1', '2', '19')					--	1 == Medical, 2 == Dental, 19 == FSA				
																	--	Use cobra_flag if you want all products
																	--	AND		PROD.[COBRA_FLAG]	=	1
				INNER JOIN camOptions AS OPT 						ON 	OPT.[EmployersID]			=	PDCC.[EmployersID]
																	AND OPT.[ProductsID]			= 	PDCC.[ProductsID]
																	AND	OPT.[OptionsID]				= 	PDCC.[OptionsID]
																	AND	OPT.[OptOutFlag] 			= 	0
				INNER JOIN camEmployersLocation	AS EL				ON 	EL.[EmployersID]			=	P.[EmployersID]
																	AND	EL.[EmployersLocationID] 	= 	P.[EmployersLocationID]
																	AND	EL.[LocationFlag] 			= 	0									-- 	Non Test Location
				INNER JOIN Dependents50	AS D						ON 	D.[mapJobsID]				= 	P.[mapJobsID]
																	AND	D.[EmployersID]				=	P.[EmployersID]
																	AND	D.[PersonsID]				= 	P.[PersonsID]
																	AND	D.[MapperID] NOT IN 
																			(
																				SELECT	DISTINCT [DependentsMapperID]
																				FROM   	DataOutBelcanCeridianCobraParticipant
																				WHERE  	[mapJobsID] = @intJobsID
																				AND		[DependentsMapperID] IS NOT NULL
																			)
				INNER JOIN DependentCoverage50 AS DC 				ON	DC.[mapJobsID] 				= 	D.[mapJobsID]
																	AND	DC.[EmployersID]			=	D.[EmployersID]
																	AND	DC.[DependentsID] 			= 	D.[DependentsID]
																	AND DC.[PersonsCoverageID]		= 	PC.[PersonsCoverageID]
																	AND	DC.[CoverageBeginDate] 		!= 	PDCC.[CoverageEndDate]
		WHERE 	P.[mapJobsID] 			= 	@intJobsID
		)
		

IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 14
		GOTO 	ERRORHANDLER
	END


/************************************************************
		Populate coverage data for DataOutCobraParticipant
		ProductName
************************************************************/


/************************************************************
		Populate coverage data for DataOutCobraDependent
************************************************************/


/************************************************************
		Err out Death employee record
************************************************************/


/************************************************************
		Err out record that has a COBRA record but the
		coverage end date of current coverage record is null
************************************************************/


RETURN


ERRORHANDLER:
	--Get the SP Name from the SysObjects Table
	SELECT	@varSPName = Name
	FROM	SysObjects
	WHERE	ID = @@PROCID

	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 	THEN 'Error There was a Problem Deleting data from DataOutBelcanCeridianCobraParticipant.'
			WHEN 2 	THEN 'Error There was a Problem Inserting data into DataOutBelcanCeridianCobraParticipant (Termination).'
			WHEN 3 	THEN 'Error There was a Problem Deleting data from DataOutBelcanCeridianCobraDependent.'
			WHEN 2 	THEN 'Error There was a Problem Inserting data into DataOutBelcanCeridianCobraDependent (Termination).'
			WHEN 5 	THEN 'Error There was a Problem Inserting data into DataOutBelcanCeridianCobraParticipant (Non Term).'
			WHEN 6 	THEN 'Error There was a Problem Inserting data into DataOutBelcanCeridianCobraParticipant.(InEligible)'
			WHEN 7 	THEN 'Error There was a Problem Inserting data into  DataOutBelcanCeridianCobraParticipant (Entitlement to Medicare).'
			WHEN 8 	THEN 'Error There was a Problem Populating data into DataOutBelcanCeridianCobraParticipant (Medical).'
			WHEN 9 	THEN 'Error There was a Problem Populating data into DataOutBelcanCeridianCobraParticipant (Dental).'
			WHEN 10	THEN 'Error There was a Problem Populating data into DataOutBelcanCeridianCobraParticipant (FSA).'
			WHEN 11 THEN 'Error There was a Problem Populating data into DataOutBelcanCeridianCobraDependent (Medical).'
			WHEN 12	THEN 'Error There was a Problem Populating data into DataOutBelcanCeridianCobraDependent (Dental).'
			WHEN 13	THEN 'Error There was a Problem Populating data into DataOutBelcanCeridianCobraParticipant (Death Dependent).'
			WHEN 14	THEN 'Error There was a Problem Populating data into DataOutBelcanCeridianCobraDependent (Termination Dependent).'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN



SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

