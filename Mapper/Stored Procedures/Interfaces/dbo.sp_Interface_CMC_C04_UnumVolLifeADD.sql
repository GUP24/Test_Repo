   
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_Interface_CMC_C04_UnumVolLifeADD]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_Interface_CMC_C04_UnumVolLifeADD]
GO



CREATE PROCEDURE [dbo].[sp_Interface_CMC_C04_UnumVolLifeADD]
								(
								@intEmployersID as int, 
								@intJobsID 		as int
								)


AS


/******************************************************************
Purpose :	This Proc will do a Unum Voluntary Life and AD&D pull from CMC to Unum

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Richard W Collins		02/28/2006

History:	Richard W Collins		02/28/2006		Created		TD #1067 (BAEDI)

Notes:		

Sample:

DECLARE		@intEmployersID	int
DECLARE		@intJobsID		int

SET 		@intEmployersID	= 85
SET			@intJobsID 		= 857

exec 		sp_Interface_CMC_C04_UnumVolLifeADD 	@intEmployersID, @intJobsID
*******************************************************************/

DECLARE	@intError				int
DECLARE	@varMessage				varchar(255)
DECLARE	@varSPName				varchar(50)

DECLARE @intTestMode			int
DECLARE @intNextYearMode		int
DECLARE @intTrackChanges		int
DECLARE @varLSPrefix			varchar(500)
DECLARE @intLogLoadID			int
DECLARE @intCampusEmployersID	int

/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	SET 	@intEmployersID 	= 85
	SET 	@intJobsID 			= 857
*/


SET NOCOUNT ON


/*************************************************************************
TEST MODE - Next Year Mode
See if we are supposed to be running in Test Mode -
	TestMode = 1 		- Do not update Campus in Test Mode
	NextYearMode = 1 	- Pull from Next Year Tables
	TrackChanges = 1 	- Perform Change Detection
*************************************************************************/
--Set the Defaults for these Vars
exec sp_get_Job_Prefs	@intEmployersID, 
						@intJobsID,
						@intTestMode 		OUTPUT,
						@intNextYearMode	OUTPUT,
						@intTrackChanges	OUTPUT

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 1
		GOTO 	ERRORHANDLER
	END


/*************************************************************************
LOG LOAD ID
Get the Next LogLoad ID
*************************************************************************/
--Get the Next LogLoad ID
EXEC @intLogLoadID = sp_LogLoad_NoSelect	@intEmployersID, 
											@intJobsID, 
											NULL, 
											NULL, 
											NULL, 
											NULL
IF @@ERROR != 0 
	BEGIN
		SET		@intError = 2
		GOTO 	ERRORHANDLER
	END


/*************************************************************************
CLEAR MAP ERROR'S TABLE
This will delete the Data Out Tables, and the mapError's Table
*************************************************************************/
EXEC sp_br_DeleteTablesForJob	@intEmployersID, 
								@intJobsID


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 3
		GOTO 	ERRORHANDLER
	END


/*************************************************************************
LINKED SERVER
Get the Linked Server Info and Link the Server
Get the Prefix to append to the TableName in the rest of this sp
*************************************************************************/
exec sp_Util_AddLinkedServer_WithReturn @intEmployersID,
										@intJobsID,
										@varLSPrefix OUTPUT

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 4
		GOTO 	ERRORHANDLER
	END


/*************************************************************************
GET CAMPUS TABLES
*************************************************************************/
exec sp_get_BAFF_CampusConfigTables	@intEmployersID, 
									@intJobsID,
									@varLSPrefix,
									@intCampusEmployersID OUTPUT
IF @@ERROR != 0 
	BEGIN
		SET		@intError = 5
		GOTO 	ERRORHANDLER
	END


/*************************************************************************
GET BAFF STANDARD TABLES
Extract the BAFF Standard Tables From Campus
*************************************************************************/
exec sp_get_BAFF_Standard_Tables	@intEmployersID, 
									@intJobsID,
									@intLogLoadID,
									@varLSPrefix,
									@intNextYearMode,
									@intCampusEmployersID

--Move the Data from Campus to ...50 Tables
exec sp_get_Mapper50_Tables			@intEmployersID,
									@intJobsID

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 6
		GOTO 	ERRORHANDLER
	END

/*************************************************************************
	Consolidate Pending Coverages 
*************************************************************************/
EXEC sp_br_Consolidate_Pending_And_PersonCoverage_Tables	@intEmployersID, @intJobsID

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 7
		GOTO 	ERRORHANDLER
	END
	
	

/*************************************************************************
CLIENT SPECIFIC TABLES
Move the information to the CLIENT SPECIFIC TABLES
*************************************************************************/

--Call the Dynamic Mapper sp
EXEC sp_br_DynamicMapping	@intEmployersID, 
							@intJobsID, 
							@intLogLoadID, 
							1

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 7
		GOTO 	ERRORHANDLER
	END

	
/***********************************************************
	Update Spouse Fields
***********************************************************/

UPDATE		DO
SET			[SpouseFirstName]	=	D.[FirstName],
			[SpouseGDR]			=	D.[eeGenderID],
			[SpouseDOB]			=	D.[DateOfBirth]	
FROM		DataOutCMCC04UnumVolLifeADD DO
				INNER JOIN	Persons50 AS P	
											ON		P.[mapJobsID]	=	DO.[mapJobsID]
											AND		P.[MapperID]	=	DO.[MapperID]
				INNER JOIN	Dependents50 as D
											ON		D.[mapJobsID]	=	DO.[mapJobsID]
											AND		D.[PersonsID]	=	P.[PersonsID]
WHERE		DO.[mapJobsID]	=	@intJobsID
AND			D.[eeDependentRelationID] in (2,8)

/*************************************************************************
CONVERSION
*************************************************************************/
EXEC sp_Conversion_ForJobTables	@intEmployersID, 
								@intJobsID

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 8
		GOTO 	ERRORHANDLER
	END




/*************************************************************************
	Tobacco Use
*************************************************************************/

UPDATE	DO
SET		[Tobacco]	=	CASE WHEN OPT.[EmployerKey] = '2' THEN 'Y'
							ELSE 'N'
						END
FROM		DataOutCMCC04UnumVolLifeADD DO
				INNER JOIN	Persons50 AS P	
											ON		P.[mapJobsID]	=	DO.[mapJobsID]
											AND		P.[MapperID]	=	DO.[MapperID]
				INNER JOIN ConsolidatedPendingPersCoverage50 AS PC
											ON 		PC.[mapJobsID] 		=	P.[mapJobsID] 
											AND		PC.[EmployersID] 	=	P.[EmployersID]
											AND 	PC.[PersonsID] 		= 	P.[PersonsID]
				INNER JOIN camProducts AS PROD
											ON  	PROD.[EmployersID] 	= 	PC.[EmployersID]
											AND 	PROD.[ProductsID] 	= 	PC.[ProductsID]
											AND		PROD.[EmployerKey]	=	'14'
				INNER JOIN camOptions AS OPT
											ON  	OPT.[EmployersID] 	= 	PC.[EmployersID]
											AND 	OPT.[ProductsID] 	= 	PC.[ProductsID]
											AND 	OPT.[OptionsID] 	= 	PC.[OptionsID]							
WHERE		DO.[mapJobsID]	=	@intJobsID



/*************************************************************************
	Signature Date
		Most recent Assignment date from Products 8,10,12,14,16,18
*************************************************************************/
CREATE TABLE #tmpAssignment
(
	PersonsID int,
	AssignmentDate datetime
)

INSERT INTO #tmpAssignment
SELECT DO.[PersonsID], Max(PC.[AssignmentDate]) as MaxAssignmentDate
FROM	DataOutCMCC04UnumVolLifeADD DO
				INNER JOIN	Persons50 AS P	
											ON		P.[mapJobsID]			=	DO.[mapJobsID]
											AND		P.[MapperID]			=	DO.[MapperID]
				INNER JOIN ConsolidatedPendingPersCoverage50 AS PC
											ON 		PC.[mapJobsID] 		=	P.[mapJobsID] 
											AND		PC.[EmployersID] 		=	P.[EmployersID]
											AND 	PC.[PersonsID] 		= 	P.[PersonsID]
				INNER JOIN camProducts AS PROD
											ON  	PROD.[EmployersID]		= 	PC.[EmployersID]
											AND 	PROD.[ProductsID] 		= 	PC.[ProductsID]
											AND		PROD.[EmployerKey]		in	('8','10','12','14','16','18')
				INNER JOIN camOptions AS OPT
											ON  	OPT.[EmployersID] 		= 	PC.[EmployersID]
											AND 	OPT.[ProductsID] 		= 	PC.[ProductsID]
											AND 	OPT.[OptionsID] 		= 	PC.[OptionsID]
											AND		OPT.[OptOutFlag]		=	0
WHERE	DO.[mapJobsID]	=	@intJobsID
GROUP BY
		DO.[PersonsID]



UPDATE		DO
SET			[SignatureDate] =	t.AssignmentDate
FROM		DataOutCMCC04UnumVolLifeADD DO
				INNER JOIN	#tmpAssignment AS t	
											ON		t.[PersonsID]			=	DO.[PersonsID]
WHERE	DO.[mapJobsID]	=	@intJobsID

DROP TABLE #tmpAssignment		


/*************************************************************************
	Spouse Coverage
*************************************************************************/

UPDATE	DO
SET		[SpouseCoverage]	=	'Y'
FROM		DataOutCMCC04UnumVolLifeADD DO
				INNER JOIN	Persons50 AS P	
											ON		P.[mapJobsID]	=	DO.[mapJobsID]
											AND		P.[MapperID]	=	DO.[MapperID]
				INNER JOIN ConsolidatedPendingPersCoverage50 AS PC
											ON 		PC.[mapJobsID] 		=	P.[mapJobsID] 
											AND		PC.[EmployersID] 	=	P.[EmployersID]
											AND 	PC.[PersonsID] 		= 	P.[PersonsID]
				INNER JOIN camProducts AS PROD
											ON  	PROD.[EmployersID] 	= 	PC.[EmployersID]
											AND 	PROD.[ProductsID] 	= 	PC.[ProductsID]
											AND		PROD.[EmployerKey]	in	('10','16')
				INNER JOIN camOptions AS OPT
											ON  	OPT.[EmployersID] 	= 	PC.[EmployersID]
											AND 	OPT.[ProductsID] 	= 	PC.[ProductsID]
											AND 	OPT.[OptionsID] 	= 	PC.[OptionsID]							
											AND		OPT.[EmployerKey]	=	'1'
WHERE		DO.[mapJobsID]	=	@intJobsID

-- If there is no Option 1 for either Product 10 or 16 then set to N
UPDATE	DO
SET		[SpouseCoverage] = 'N'
FROM	DataOutCMCC04UnumVolLifeADD DO
WHERE	DO.[mapJobsID]	=	@intJobsID
AND		ISNULL([SpouseCoverage],'') = ''


/*************************************************************************
	Child Coverage
*************************************************************************/
UPDATE	DO
SET		[ChildCoverage]	=	'Y'
FROM		DataOutCMCC04UnumVolLifeADD DO
				INNER JOIN	Persons50 AS P	
											ON		P.[mapJobsID]	=	DO.[mapJobsID]
											AND		P.[MapperID]	=	DO.[MapperID]
				INNER JOIN ConsolidatedPendingPersCoverage50 AS PC
											ON 		PC.[mapJobsID] 		=	P.[mapJobsID] 
											AND		PC.[EmployersID] 	=	P.[EmployersID]
											AND 	PC.[PersonsID] 		= 	P.[PersonsID]
				INNER JOIN camProducts AS PROD
											ON  	PROD.[EmployersID] 	= 	PC.[EmployersID]
											AND 	PROD.[ProductsID] 	= 	PC.[ProductsID]
											AND		PROD.[EmployerKey]	in	('12','18')
				INNER JOIN camOptions AS OPT
											ON  	OPT.[EmployersID] 	= 	PC.[EmployersID]
											AND 	OPT.[ProductsID] 	= 	PC.[ProductsID]
											AND 	OPT.[OptionsID] 	= 	PC.[OptionsID]							
											AND		OPT.[EmployerKey]	=	'1'
WHERE		DO.[mapJobsID]	=	@intJobsID

-- If there is no Option 1 for either Product 12 or 18 then set to N
UPDATE	DO
SET		[ChildCoverage] = 'N'
FROM	DataOutCMCC04UnumVolLifeADD DO
WHERE	DO.[mapJobsID]	=	@intJobsID
AND		ISNULL([SpouseCoverage],'') = ''




/***********************************************************
	Add Type - Fill in with 'O' if this is a rehire
	Rehire is defined as having a termination record previous 
	file which has a termination date of less than 30 days from 
	the current date.
***********************************************************/
UPDATE		DO
SET			[AddType] =	'O'
FROM		DataOutCMCC04UnumVolLifeADD DO
				INNER JOIN	ArchiveDataOutCMCC04UnumVolLifeADD AS ADO	
											ON		ADO.[mapJobsID]		=		DO.[mapJobsID]
											AND		ADO.[MapperID]		=		DO.[MapperID]
WHERE		DO.[mapJobsID] = @intJobsID
AND			ADO.[TermDate] IS NOT NULL
AND			Cast(ADO.[TermDate] as datetime) >= DateAdd(d,-30,getdate())		


/***********************************************************
	Product Specific fields
	Employee Voluntary Life
	Product 14, Options 1 or 2
***********************************************************/

UPDATE	DO	
SET		[EELifeBenefitID]				=	'LM',
		[EELifePlanCode]				=	'5.0N02',
		[EELifeBenefitEffectiveDate] 	=	PC.[CoverageBeginDate],
		[EELifeBenefitQualifyingDate]	=	PC.[EventDate],
		[EELifeBenefitSignatureDate]	=	PC.[AssignmentDate],
		[EELifeBenefitTermDate]			=	PC.[CoverageEndDate],
		[EELifeBenefitSelectionAmount]	=	PC.[Volume]
FROM	DataOutCMCC04UnumVolLifeADD	DO
		INNER JOIN	Persons50 AS P	
											ON		P.[mapJobsID]	=	DO.[mapJobsID]
											AND		P.[MapperID]	=	DO.[MapperID]
		INNER JOIN ConsolidatedPendingPersCoverage50 AS PC
											ON 		PC.[mapJobsID] 		=	P.[mapJobsID] 
											AND		PC.[EmployersID] 	=	P.[EmployersID]
											AND 	PC.[PersonsID] 		= 	P.[PersonsID]
		INNER JOIN camProducts AS PROD
											ON  	PROD.[EmployersID] 	= 	PC.[EmployersID]
											AND 	PROD.[ProductsID] 	= 	PC.[ProductsID]
											AND		PROD.[EmployerKey]	in	('14')
		INNER JOIN camOptions AS OPT
											ON  	OPT.[EmployersID] 	= 	PC.[EmployersID]
											AND 	OPT.[ProductsID] 	= 	PC.[ProductsID]
											AND 	OPT.[OptionsID] 	= 	PC.[OptionsID]							
											AND		OPT.[EmployerKey]	in	('1','2')
WHERE	DO.[mapJobsID] = @intJobsID
		
		
/***********************************************************
	Spouse Voluntary Life
	Product 16, Options 1 or 2
***********************************************************/

UPDATE	DO	
SET		[SpouseLifeBenefitID]				=	'LS',
		[SpouseLifePlanCode]				=	'5.0N69',
		[SpouseLifeBenefitEffectiveDate] 	=	PC.[CoverageBeginDate],
		[SpouseLifeBenefitQualifyingDate]	=	PC.[EventDate],
		[SpouseLifeBenefitSignatureDate]	=	PC.[AssignmentDate],
		[SpouseLifeBenefitTermDate]			=	PC.[CoverageEndDate],
		[SpouseLifeBenefitSelectionAmount]	=	PC.[Volume]
FROM	DataOutCMCC04UnumVolLifeADD	DO
		INNER JOIN	Persons50 AS P	
											ON		P.[mapJobsID]	=	DO.[mapJobsID]
											AND		P.[MapperID]	=	DO.[MapperID]
		INNER JOIN ConsolidatedPendingPersCoverage50 AS PC
											ON 		PC.[mapJobsID] 		=	P.[mapJobsID] 
											AND		PC.[EmployersID] 	=	P.[EmployersID]
											AND 	PC.[PersonsID] 		= 	P.[PersonsID]
		INNER JOIN camProducts AS PROD
											ON  	PROD.[EmployersID] 	= 	PC.[EmployersID]
											AND 	PROD.[ProductsID] 	= 	PC.[ProductsID]
											AND		PROD.[EmployerKey]	in	('16')
		INNER JOIN camOptions AS OPT
											ON  	OPT.[EmployersID] 	= 	PC.[EmployersID]
											AND 	OPT.[ProductsID] 	= 	PC.[ProductsID]
											AND 	OPT.[OptionsID] 	= 	PC.[OptionsID]							
											AND		OPT.[EmployerKey]	in	('1','2')
WHERE	DO.[mapJobsID] = @intJobsID
		
/***********************************************************
	Child Voluntary Life
	Product 18, Option 1
***********************************************************/

UPDATE	DO	
SET		[ChildLifeBenefitID]				=	'LC',
		[ChildLifePlanCode]					=	'5.AN12',
		[ChildLifeBenefitEffectiveDate] 	=	PC.[CoverageBeginDate],
		[ChildLifeBenefitQualifyingDate]	=	PC.[EventDate],
		[ChildLifeBenefitSignatureDate]		=	PC.[AssignmentDate],
		[ChildLifeBenefitTermDate]			=	PC.[CoverageEndDate],
		[ChildLifeBenefitSelectionAmount]	=	PC.[Volume]
FROM	DataOutCMCC04UnumVolLifeADD	DO
		INNER JOIN	Persons50 AS P	
											ON		P.[mapJobsID]	=	DO.[mapJobsID]
											AND		P.[MapperID]	=	DO.[MapperID]
		INNER JOIN ConsolidatedPendingPersCoverage50 AS PC
											ON 		PC.[mapJobsID] 		=	P.[mapJobsID] 
											AND		PC.[EmployersID] 	=	P.[EmployersID]
											AND 	PC.[PersonsID] 		= 	P.[PersonsID]
		INNER JOIN camProducts AS PROD
											ON  	PROD.[EmployersID] 	= 	PC.[EmployersID]
											AND 	PROD.[ProductsID] 	= 	PC.[ProductsID]
											AND		PROD.[EmployerKey]	in	('18')
		INNER JOIN camOptions AS OPT
											ON  	OPT.[EmployersID] 	= 	PC.[EmployersID]
											AND 	OPT.[ProductsID] 	= 	PC.[ProductsID]
											AND 	OPT.[OptionsID] 	= 	PC.[OptionsID]							
											AND		OPT.[EmployerKey]	= '1'
WHERE	DO.[mapJobsID] = @intJobsID


/***********************************************************
	Product Specific fields
	Employee Voluntary AD&D
	Product 8, Options 1 or 2
***********************************************************/

UPDATE	DO	
SET		[EEADDBenefitID]				=	'AM',
		[EEADDPlanCode]					=	'5.0s17',
		[EEADDBenefitEffectiveDate] 	=	PC.[CoverageBeginDate],
		[EEADDBenefitQualifyingDate]	=	PC.[EventDate],
		[EEADDBenefitSignatureDate]		=	PC.[AssignmentDate],
		[EEADDBenefitTermDate]			=	PC.[CoverageEndDate],
		[EEADDBenefitSelection]			=	PC.[Volume]
FROM	DataOutCMCC04UnumVolLifeADD	DO
		INNER JOIN	Persons50 AS P	
											ON		P.[mapJobsID]	=	DO.[mapJobsID]
											AND		P.[MapperID]	=	DO.[MapperID]
		INNER JOIN ConsolidatedPendingPersCoverage50 AS PC
											ON 		PC.[mapJobsID] 		=	P.[mapJobsID] 
											AND		PC.[EmployersID] 	=	P.[EmployersID]
											AND 	PC.[PersonsID] 		= 	P.[PersonsID]
		INNER JOIN camProducts AS PROD
											ON  	PROD.[EmployersID] 	= 	PC.[EmployersID]
											AND 	PROD.[ProductsID] 	= 	PC.[ProductsID]
											AND		PROD.[EmployerKey]	in	('8')
		INNER JOIN camOptions AS OPT
											ON  	OPT.[EmployersID] 	= 	PC.[EmployersID]
											AND 	OPT.[ProductsID] 	= 	PC.[ProductsID]
											AND 	OPT.[OptionsID] 	= 	PC.[OptionsID]							
											AND		OPT.[EmployerKey]	in	('1','2')
WHERE	DO.[mapJobsID] = @intJobsID


/***********************************************************
	Spouse Voluntary AD&D
	Product 10, Options 1 or 2
***********************************************************/

UPDATE	DO	
SET		[SpouseADDBenefitID]				=	'AS',
		[SpouseADDPlanCode]					=	'5.0s37',
		[SpouseADDBenefitEffectiveDate] 	=	PC.[CoverageBeginDate],
		[SpouseADDBenefitQualifyingDate]	=	PC.[EventDate],
		[SpouseADDBenefitSignatureDate]		=	PC.[AssignmentDate],
		[SpouseADDBenefitTermDate]			=	PC.[CoverageEndDate],
		[SpouseADDBenefitSelection]			=	PC.[Volume]
FROM	DataOutCMCC04UnumVolLifeADD	DO
		INNER JOIN	Persons50 AS P	
											ON		P.[mapJobsID]	=	DO.[mapJobsID]
											AND		P.[MapperID]	=	DO.[MapperID]
		INNER JOIN ConsolidatedPendingPersCoverage50 AS PC
											ON 		PC.[mapJobsID] 		=	P.[mapJobsID] 
											AND		PC.[EmployersID] 	=	P.[EmployersID]
											AND 	PC.[PersonsID] 		= 	P.[PersonsID]
		INNER JOIN camProducts AS PROD
											ON  	PROD.[EmployersID] 	= 	PC.[EmployersID]
											AND 	PROD.[ProductsID] 	= 	PC.[ProductsID]
											AND		PROD.[EmployerKey]	in	('10')
		INNER JOIN camOptions AS OPT
											ON  	OPT.[EmployersID] 	= 	PC.[EmployersID]
											AND 	OPT.[ProductsID] 	= 	PC.[ProductsID]
											AND 	OPT.[OptionsID] 	= 	PC.[OptionsID]							
											AND		OPT.[EmployerKey]	in	('1','2')
WHERE	DO.[mapJobsID] = @intJobsID


/***********************************************************
	Child Voluntary AD&D
	Product 12, Option 1
***********************************************************/

UPDATE	DO	
SET		[ChildADDBenefitID]					=	'AC',
		[ChildADDPlanCode]					=	'5.0N78',
		[ChildADDBenefitEffectiveDate] 		=	PC.[CoverageBeginDate],
		[ChildADDBenefitQualifyingDate]		=	PC.[EventDate],
		[ChildADDBenefitSignatureDate]		=	PC.[AssignmentDate],
		[ChildADDBenefitTermDate]			=	PC.[CoverageEndDate],
		[ChildADDBenefitSelection]			=	PC.[Volume]
FROM	DataOutCMCC04UnumVolLifeADD	DO
		INNER JOIN	Persons50 AS P	
											ON		P.[mapJobsID]	=	DO.[mapJobsID]
											AND		P.[MapperID]	=	DO.[MapperID]
		INNER JOIN ConsolidatedPendingPersCoverage50 AS PC
											ON 		PC.[mapJobsID] 		=	P.[mapJobsID] 
											AND		PC.[EmployersID] 	=	P.[EmployersID]
											AND 	PC.[PersonsID] 		= 	P.[PersonsID]
		INNER JOIN camProducts AS PROD
											ON  	PROD.[EmployersID] 	= 	PC.[EmployersID]
											AND 	PROD.[ProductsID] 	= 	PC.[ProductsID]
											AND		PROD.[EmployerKey]	in	('12')
		INNER JOIN camOptions AS OPT
											ON  	OPT.[EmployersID] 	= 	PC.[EmployersID]
											AND 	OPT.[ProductsID] 	= 	PC.[ProductsID]
											AND 	OPT.[OptionsID] 	= 	PC.[OptionsID]							
											AND		OPT.[EmployerKey]	=	'1'
WHERE	DO.[mapJobsID] = @intJobsID

/*************************************************************************
BUSINESS RULE
*************************************************************************/

exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutCMCC04UnumVolLifeADD', 'DOH',				101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutCMCC04UnumVolLifeADD', 'DOB',				101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutCMCC04UnumVolLifeADD', 'EffectiveDate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutCMCC04UnumVolLifeADD', 'TermDate',			101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutCMCC04UnumVolLifeADD', 'SpouseDOB',		101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutCMCC04UnumVolLifeADD', 'SignatureDate',	101

exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutCMCC04UnumVolLifeADD', 'EELifeBenefitEffectiveDate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutCMCC04UnumVolLifeADD', 'EELifeBenefitQualifyingDate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutCMCC04UnumVolLifeADD', 'EELifeBenefitSignatureDate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutCMCC04UnumVolLifeADD', 'EELifeBenefitTermDate',	101

exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutCMCC04UnumVolLifeADD', 'SpouseLifeBenefitEffectiveDate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutCMCC04UnumVolLifeADD', 'SpouseLifeBenefitQualifyingDate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutCMCC04UnumVolLifeADD', 'SpouseLifeBenefitSignatureDate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutCMCC04UnumVolLifeADD', 'SpouseLifeBenefitTermDate',	101

exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutCMCC04UnumVolLifeADD', 'ChildLifeBenefitEffectiveDate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutCMCC04UnumVolLifeADD', 'ChildLifeBenefitQualifyingDate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutCMCC04UnumVolLifeADD', 'ChildLifeBenefitSignatureDate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutCMCC04UnumVolLifeADD', 'ChildLifeBenefitTermDate',	101

exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutCMCC04UnumVolLifeADD', 'EEADDBenefitEffectiveDate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutCMCC04UnumVolLifeADD', 'EEADDBenefitQualifyingDate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutCMCC04UnumVolLifeADD', 'EEADDBenefitSignatureDate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutCMCC04UnumVolLifeADD', 'EEADDBenefitTermDate',	101

exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutCMCC04UnumVolLifeADD', 'SpouseADDBenefitEffectiveDate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutCMCC04UnumVolLifeADD', 'SpouseADDBenefitQualifyingDate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutCMCC04UnumVolLifeADD', 'SpouseADDBenefitSignatureDate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutCMCC04UnumVolLifeADD', 'SpouseADDBenefitTermDate',	101

exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutCMCC04UnumVolLifeADD', 'ChildADDBenefitEffectiveDate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutCMCC04UnumVolLifeADD', 'ChildADDBenefitQualifyingDate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutCMCC04UnumVolLifeADD', 'ChildADDBenefitSignatureDate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutCMCC04UnumVolLifeADD', 'ChildADDBenefitTermDate',	101


/***********************************************************
UPDATE THE TERMINATION RECORDS
***********************************************************/
IF @intTrackChanges = 1 
	BEGIN
		/*********************************************
		--Flag the New Records with a N
		*********************************************/
		EXEC sp_Change_Mark_New_Records		@intEmployersID, 
											@intJobsID, 
											@vcAdditionalClause	= '',
											@intAddBackTerm		= 1,
											@intAddBackChange	= 0


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 9
				GOTO ERRORHANDLER
			END
			
		/*********************************************
			Clear Product Specific Fields for Terminated records added back
			Track changes will be done on those fields seperately.
		*********************************************/
		UPDATE	DO
		SET		[EELifeBenefitID]					=	NULL,
				[EELifePlanCode]					=	NULL,
				[EELifeBenefitEffectiveDate] 		=	NULL,
				[EELifeBenefitQualifyingDate]		=	NULL,
				[EELifeBenefitSignatureDate]		=	NULL,
				[EELifeBenefitTermDate]				=	NULL,
				[EELifeBenefitSelectionAmount]		=	NULL,
				[SpouseLifeBenefitID]				=	NULL,
				[SpouseLifePlanCode]				=	NULL,
				[SpouseLifeBenefitEffectiveDate] 	=	NULL,
				[SpouseLifeBenefitQualifyingDate]	=	NULL,
				[SpouseLifeBenefitSignatureDate]	=	NULL,
				[SpouseLifeBenefitTermDate]			=	NULL,
				[SpouseLifeBenefitSelectionAmount]	=	NULL,
				[ChildLifeBenefitID]				=	NULL,
				[ChildLifePlanCode]					=	NULL,
				[ChildLifeBenefitEffectiveDate] 	=	NULL,
				[ChildLifeBenefitQualifyingDate]	=	NULL,
				[ChildLifeBenefitSignatureDate]		=	NULL,
				[ChildLifeBenefitTermDate]			=	NULL,
				[ChildLifeBenefitSelectionAmount]	=	NULL,
				[EEADDBenefitID]					=	NULL,
				[EEADDPlanCode]						=	NULL,
				[EEADDBenefitEffectiveDate] 		=	NULL,
				[EEADDBenefitQualifyingDate]		=	NULL,
				[EEADDBenefitSignatureDate]			=	NULL,
				[EEADDBenefitTermDate]				=	NULL,
				[EEADDBenefitSelectionAmount]		=	NULL,
				[SpouseADDBenefitID]				=	NULL,
				[SpouseADDPlanCode]					=	NULL,
				[SpouseADDBenefitEffectiveDate] 	=	NULL,
				[SpouseADDBenefitQualifyingDate]	=	NULL,
				[SpouseADDBenefitSignatureDate]		=	NULL,
				[SpouseADDBenefitTermDate]			=	NULL,
				[SpouseADDBenefitSelectionAmount]	=	NULL,
				[ChildADDBenefitID]					=	NULL,
				[ChildADDPlanCode]					=	NULL,
				[ChildADDBenefitEffectiveDate] 		=	NULL,
				[ChildADDBenefitQualifyingDate]		=	NULL,
				[ChildADDBenefitSignatureDate]		=	NULL,
				[ChildADDBenefitTermDate]			=	NULL,
				[ChildADDBenefitSelectionAmount]	=	NULL
		FROM	DataOutCMCC04UnumVolLifeADD	DO
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ActionFlag] = 'T'
				
		/*********************************************
			Mark Product Specific Action Flags
		*********************************************/
		
		-- Product 8  Employee Voluntary AD&D 
		EXEC sp_Change_Mark_New_Records_Per_Product @intEmployersID, 
													@intJobsID, 
													@varActionFlagFieldName = 'ActionFlag8',		-- ActionFlag field Name
													@intCompareChangesFlag 	= 8,					-- CompareChanges 
													@intFileFormatsID		= 636,					-- mapFileFormatsID 
													@intTablesID			= 625,					-- mapTablesID	
													@intAddBackTerm			= 1
													
		-- Product 10  Spouse Voluntary AD&D 
		EXEC sp_Change_Mark_New_Records_Per_Product @intEmployersID, 
													@intJobsID, 
													@varActionFlagFieldName = 'ActionFlag10',		-- ActionFlag field Name
													@intCompareChangesFlag 	= 10,					-- CompareChanges 
													@intFileFormatsID		= 636,					-- mapFileFormatsID 
													@intTablesID			= 625,					-- mapTablesID	
													@intAddBackTerm			= 1

		-- Product 12  Child Voluntary AD&D 
		EXEC sp_Change_Mark_New_Records_Per_Product @intEmployersID, 
													@intJobsID, 
													@varActionFlagFieldName = 'ActionFlag12',		-- ActionFlag field Name
													@intCompareChangesFlag 	= 12,					-- CompareChanges 
													@intFileFormatsID		= 636,					-- mapFileFormatsID 
													@intTablesID			= 625,					-- mapTablesID	
													@intAddBackTerm			= 1
													
		-- Product 14  Employee Voluntary Life
		EXEC sp_Change_Mark_New_Records_Per_Product @intEmployersID, 
													@intJobsID, 
													@varActionFlagFieldName = 'ActionFlag14',		-- ActionFlag field Name
													@intCompareChangesFlag 	= 14,					-- CompareChanges 
													@intFileFormatsID		= 636,					-- mapFileFormatsID 
													@intTablesID			= 625,					-- mapTablesID	
													@intAddBackTerm			= 1

		-- Product 16  Spouse Voluntary Life
		EXEC sp_Change_Mark_New_Records_Per_Product @intEmployersID, 
													@intJobsID, 
													@varActionFlagFieldName = 'ActionFlag16',		-- ActionFlag field Name
													@intCompareChangesFlag 	= 16,					-- CompareChanges 
													@intFileFormatsID		= 636,					-- mapFileFormatsID 
													@intTablesID			= 625,					-- mapTablesID	
													@intAddBackTerm			= 1
													

		-- Product 18  Child Voluntary Life
		EXEC sp_Change_Mark_New_Records_Per_Product @intEmployersID, 
													@intJobsID, 
													@varActionFlagFieldName = 'ActionFlag18',		-- ActionFlag field Name
													@intCompareChangesFlag 	= 18,					-- CompareChanges 
													@intFileFormatsID		= 636,					-- mapFileFormatsID 
													@intTablesID			= 625,					-- mapTablesID	
													@intAddBackTerm			= 1				
													
		/**********************************************************************************************	
		--		Set Coverage End Date for termed records
		**********************************************************************************************/
		DECLARE	@varValue	varchar(255)
		SET		@varValue = CAST(GETDATE() as varchar)
		
		EXEC sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
									@intJobsID 				= @intJobsID,
									@varTableName			= 'DataOutCMCC04UnumVolLifeADD',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'EEADDBenefitTermDate',
									@intCoverageDate		= 1,
									@varCampusVersionTable	= '50',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= '8',
									@varDateForNulls		= @varValue,
									@intConvertDateFormat	= 101,
									@TermOnly				= 0,
									@intUseEmployerKey		= 1,
									@varDOMapperID			= 'MapperID',
									@varMapperID			= 'MapperID',
									@varActionFlagFieldName	= 'ActionFlag8',
									@intNeverUseEmployerKey = 1			
																		
		EXEC sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
									@intJobsID 				= @intJobsID,
									@varTableName			= 'DataOutCMCC04UnumVolLifeADD',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'SpouseADDBenefitTermDate',
									@intCoverageDate		= 1,
									@varCampusVersionTable	= '50',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= '10',
									@varDateForNulls		= @varValue,
									@intConvertDateFormat	= 101,
									@TermOnly				= 0,
									@intUseEmployerKey		= 1,
									@varDOMapperID			= 'MapperID',
									@varMapperID			= 'MapperID',
									@varActionFlagFieldName	= 'ActionFlag10',
									@intNeverUseEmployerKey = 1		
									
		EXEC sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
									@intJobsID 				= @intJobsID,
									@varTableName			= 'DataOutCMCC04UnumVolLifeADD',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'ChildADDBenefitTermDate',
									@intCoverageDate		= 1,
									@varCampusVersionTable	= '50',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= '12',
									@varDateForNulls		= @varValue,
									@intConvertDateFormat	= 101,
									@TermOnly				= 0,
									@intUseEmployerKey		= 1,
									@varDOMapperID			= 'MapperID',
									@varMapperID			= 'MapperID',
									@varActionFlagFieldName	= 'ActionFlag12',
									@intNeverUseEmployerKey = 1		
									
		EXEC sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
									@intJobsID 				= @intJobsID,
									@varTableName			= 'DataOutCMCC04UnumVolLifeADD',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'EELifeBenefitTermDate',
									@intCoverageDate		= 1,
									@varCampusVersionTable	= '50',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= '14',
									@varDateForNulls		= @varValue,
									@intConvertDateFormat	= 101,
									@TermOnly				= 0,
									@intUseEmployerKey		= 1,
									@varDOMapperID			= 'MapperID',
									@varMapperID			= 'MapperID',
									@varActionFlagFieldName	= 'ActionFlag14',
									@intNeverUseEmployerKey = 1			
																		
		EXEC sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
									@intJobsID 				= @intJobsID,
									@varTableName			= 'DataOutCMCC04UnumVolLifeADD',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'SpouseLifeBenefitTermDate',
									@intCoverageDate		= 1,
									@varCampusVersionTable	= '50',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= '16',
									@varDateForNulls		= @varValue,
									@intConvertDateFormat	= 101,
									@TermOnly				= 0,
									@intUseEmployerKey		= 1,
									@varDOMapperID			= 'MapperID',
									@varMapperID			= 'MapperID',
									@varActionFlagFieldName	= 'ActionFlag16',
									@intNeverUseEmployerKey = 1		
									
		EXEC sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
									@intJobsID 				= @intJobsID,
									@varTableName			= 'DataOutCMCC04UnumVolLifeADD',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'ChildLifeBenefitTermDate',
									@intCoverageDate		= 1,
									@varCampusVersionTable	= '50',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= '18',
									@varDateForNulls		= @varValue,
									@intConvertDateFormat	= 101,
									@TermOnly				= 0,
									@intUseEmployerKey		= 1,
									@varDOMapperID			= 'MapperID',
									@varMapperID			= 'MapperID',
									@varActionFlagFieldName	= 'ActionFlag18',
									@intNeverUseEmployerKey = 1			
																																							
		/**********************************************************************************************	
						Update Records added back from Archive to have most recent Demographic
						data and class
		**********************************************************************************************/
		UPDATE		DO
		SET			Class 		=	P.[eeClassID],
					FirstName	=	P.[FirstName],
					MiddleName	=	P.[MiddleName],
					LastName	=	P.[LastName],
					DOB			=	P.[DateOfBirth],
					Suffix		=	P.[NameSuffix],
					DOH			=	P.[AdjustedHireDate],
					Salary		=	PSV.[Salary2Value]
		FROM		DataOutCMCC04UnumVolLifeADD	DO
					INNER JOIN Persons50 AS P				
															ON	P.[mapJobsID]		=	DO.[mapJobsID]
															AND	P.[PersonsID]		=	DO.[PersonsID]
					INNER JOIN PersonSalaryValue50 AS PSV
															ON	PSV.[mapJobsID]		=	P.[mapJobsID]
															AND	PSV.[EmployersID]	=	P.[EmployersID]
															AND	PSV.[PersonsID]		=	P.[PersonsID]
		WHERE		DO.[mapJobsID]	=	@intJobsID
		AND			DO.[ActionFlag]	=	'T'
		
		/**********************************************************************************************	
			Spouse Records added back
		**********************************************************************************************/
		UPDATE		DO
		SET			[SpouseFirstName]	=	D.[FirstName],
					[SpouseGDR]			=	D.[eeGenderID],
					[SpouseDOB]			=	D.[DateOfBirth]	
		FROM		DataOutCMCC04UnumVolLifeADD DO
				INNER JOIN	Persons50 AS P	
											ON		P.[mapJobsID]	=	DO.[mapJobsID]
											AND		P.[MapperID]	=	DO.[MapperID]
				INNER JOIN	Dependents50 as D
											ON		D.[mapJobsID]	=	DO.[mapJobsID]
											AND		D.[PersonsID]	=	P.[PersonsID]
		WHERE		DO.[mapJobsID]	=	@intJobsID
		AND			DO.[ActionFlag]	=	'T'
		
		/*************************************************************************
			CONVERSION -- For Spouse Gender.
		*************************************************************************/
		EXEC sp_Conversion_ForJobTables	@intEmployersID, 
										@intJobsID

		
		/***********************************************************
			Populate the TermDate if all active coverages are termed
		***********************************************************/
		DECLARE @varEffectiveDateFieldNames as varchar(2000)
		DECLARE @varCoverageEndDateFieldNames as varchar(2000)
		
		SET		@varEffectiveDateFieldNames 	= 'EEADDBenefitEffectiveDate,SpouseADDBenefitEffectiveDate,ChildADDBenefitEffectiveDate,EELifeBenefitEffectiveDate,SpouseLifeBenefitEffectiveDate,ChildLifeBenefitEffectiveDate'
		SET		@varCoverageEndDateFieldNames 	= 'EEADDBenefitTermDate,SpouseADDBenefitTermDate,ChildADDBenefitTermDate,EELifeBenefitTermDate,SpouseLifeBenefitTermDate,ChildLifeBenefitTermDate'
		
		EXEC	sp_br_UpdateMultipleProductTerminations		@intEmployersID,
															@intJobsID,
															'DataOutCMCC04UnumVolLifeADD',		-- DataOut Table Name
															'TermDate',								-- Term Date Field Name
															6,										-- # of Products
															@varEffectiveDateFieldNames,			-- String array of each Field name which indicates active coverage (i.e is not null)
															@varCoverageEndDateFieldNames			-- String array of each field name of the coverage end date
															
		/**********************************************************************************************	
					Employee Terminated from Employment (PersonsStatus = 1, 13 or 16)
		**********************************************************************************************/
		-- Case #1, Employee Terminated from Employment (PersonsStatus = 1) or Death (PersonStatus = 2)
		UPDATE		DO
		SET			[TermReason]	=	'TE'
		FROM		DataOutCMCC04UnumVolLifeADD DO
						INNER JOIN	Persons50 AS P	
									ON		P.[mapJobsID]			=	DO.[mapJobsID]
									AND		P.[MapperID]			=	DO.[MapperID]
									AND		P.[eePersonStatusID]	in  (1, 13, 16)	
		WHERE		DO.[mapJobsID]	=	@intJobsID
		AND			DO.[ActionFlag] = 'T'
		AND			DO.[TermDate] IS NOT NULL
		
		
		/**********************************************************************************************	
						Update Term Reason for records added back from archive
						due to class change to from an eligible to ineligible class
						Additional Information will hold the original unmapped ClassID
		**********************************************************************************************/
		UPDATE		DO
		SET			[TermReason]	=	'CT'
		FROM		DataOutCMCC04UnumVolLifeADD DO
					INNER JOIN	ArchiveDataOutCMCC04UnumVolLifeADD AS ADO	
												ON		ADO.[mapJobsID]	=	DO.[mapJobsID]
												AND		ADO.[MapperID]	=	DO.[MapperID]
												AND		ADO.[AdditionalInformation]	in ('1','4','8','29') 	--Eligible Classes 
					INNER JOIN Persons50 AS P				
												ON		P.[mapJobsID]	=	DO.[mapJobsID]
												AND		P.[PersonsID]	=	DO.[PersonsID]							
												AND		P.[eeClassID] in (30,31)		-- Ineligible Class
		WHERE		DO.[mapJobsID]	=	@intJobsID
		AND			DO.[ActionFlag] = 'T'
		AND			DO.[TermDate] IS NOT NULL
		
		/**********************************************************************************************	
						Update Term Reason to DC
						if no class change and a term date is present and personstatus not in 1,13,16 (i.e. no term reason)
		**********************************************************************************************/
		UPDATE		DO
		SET			[TermReason]	=	'DC'
		FROM		DataOutCMCC04UnumVolLifeADD DO
		WHERE		DO.[mapJobsID]	=	@intJobsID
		AND			DO.[TermDate] IS NOT NULL	
		AND			DO.[TermReason] IS NULL											
		
		/**********************************************************************************************	
						Format records added back from Archive
		**********************************************************************************************/
		exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutCMCC04UnumVolLifeADD', 'DOH',		101
		exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutCMCC04UnumVolLifeADD', 'DOB',		101
		exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutCMCC04UnumVolLifeADD', 'SpouseDOB',101
		exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutCMCC04UnumVolLifeADD', 'TermDate',	101							
		
		/**********************************************************************************************	
		--				Do not send term
		**********************************************************************************************/
		EXEC sp_br_DoNotSendTerm	@intJobsID,
									@vcTableName	= 'DataOutCMCC04UnumVolLifeADD',
									@vcColumnName	= 'TermDate',
									@intTimeOrDays	= 1
									
									
		/**********************************************************************************************	
						Do not send "New" terms
		**********************************************************************************************/
		UPDATE	DO
		SET		[ErrorFlag] = '1'
		FROM	DataOutCMCC04UnumVolLifeADD DO
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ActionFlag] = 'N'
		AND		DO.[TermReason] IS NOT NULL
		
	END
	

	
/**********************************************************************************************	
--				Log the Changes if we are not running in Test Mode
**********************************************************************************************/
EXEC sp_br_ArchiveDataOut	@intEmployersID, 
							@intJobsID,
							@intTestMode,
							@intLogHistory	= 1,
							@intLogErrorsToArchive = 1

IF @@ERROR != 0 
	BEGIN
		SET @intError = 11

		GOTO ERRORHANDLER
	END

	
/*************************************************************************
	Populate eEnroll2 on 1st record only
*************************************************************************/

DECLARE @intRecordCount int
DECLARE @intTopRecordID int

SELECT	@intRecordCount = Count(*)
FROM	DataOutCMCC04UnumVolLifeADD DO
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ErrorFlag] IS NULL
AND		DO.[ActionFlag] IS NOT NULL

SELECT	top 1 @intTopRecordID = RecordID
FROM	DataOutCMCC04UnumVolLifeADD DO
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ErrorFlag] IS NULL
AND		DO.[ActionFlag] IS NOT NULL
ORDER BY
		DO.[MemberID]	ASC
	
			
UPDATE	DO
SET		[eEnroll2] = @intRecordCount
FROM	DataOutCMCC04UnumVolLifeADD DO
WHERE	DO.[mapJobsID] 	= 	@intJobsID
AND		DO.[RecordID]	=	@intTopRecordID	
		

/*************************************************************************
BUSINESS RULES
*************************************************************************/
--**** THIS MUST GO AFTER THE sp_br_ChangeDateFormat (If ZeroPad applies to Dates that will be changed, ZeroPad will screw up the dates royally :)
exec sp_br_ZeroPad	@intEmployersID, 
					@intJobsID

/*
--Update ErrorTableName
UPDATE 	mapErrorReport
SET 	[FileName] = CONVERT(varchar,GetDate(),112)
WHERE 	mapJobsID = @intJobsID
*/
--UPDATE FILENAME

UPDATE 	mapFileCreator
SET 	FileName = CONVERT(varchar, GetDate(), 101)
WHERE 	mapJobsID = @intJobsID

exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'mapFileCreator', 'FileName',	997


/*************************************************************************
UPDATE LOAD LOG ID
*************************************************************************/
UPDATE 	mapFileLoadLog 
SET 	CompletedDateTime = GetDate(), LoadSuccess = 1
WHERE 	mapFileLoadLogID = @intLogLoadID	


IF @@ERROR != 0 
	BEGIN
		SET @intError = 12
		GOTO ERRORHANDLER
	END


RETURN


ERRORHANDLER:
	--Get the SP Name from the SysObjects Table
	SELECT	@varSPName = Name
	FROM	SysObjects
	WHERE	ID = @@PROCID

	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a Problem with sp_get_Job_Prefs.'
			WHEN 2 THEN 'Error There was a Problem with sp_LogLoad_NoSelect.'
			WHEN 3 THEN 'Error There was a Problem with sp_br_DeleteTablesForJob.'
			WHEN 4 THEN 'Error There was a Problem with sp_Util_AddLinkedServer_WithReturn'
			WHEN 5 THEN 'Error There was a Problem with sp_get_BAFF_CampusConfigTables.'
			WHEN 6 THEN 'Error There was a Problem with sp_get_BAFF_Standard_Tables.'
			WHEN 7 THEN 'Error There was a Problem with sp_br_DynamicMapping.'
			WHEN 8 THEN 'Error There was a Problem with sp_Conversion_ForJobTables.'
			WHEN 9 THEN 'Error There was a Problem with sp_Change_Mark_New_Records.'
			WHEN 10 THEN 'Error There was a Problem with sp_TC_StampTermDate.'
			WHEN 11 THEN 'Error There was a Problem with sp_br_ArchiveDataOut.'
			WHEN 12 THEN 'Error There was a Problem with Update mapFileLoadLog.'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

GO

