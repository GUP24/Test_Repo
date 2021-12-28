CREATE PROCEDURE [Stage].[sp_JobLogic_Tomasello_DBA_CMC_C04_Unum_Voluntary_Life_ADD]
        (  
		        @intEmployersID  as int,   
		        @intJobsID    as int,  
		        @intLogLoadID  as int,  
		        @intTestMode  as int,  
		        @intAuditMode  as int,  
		        @intTrackChanges  as int  
        )  


AS


/******************************************************************
Purpose :	This Proc will run Job specific logic for the Proprietary data feed
			for CMC from Campus Voluntary Life and AD&D CMC to Unum iServices

Inputs  :   EmployersID
			JobID
			LoadLogID
			TestMode
			AuditMode
			TrackChanges
		
Returns :   None

Authors	:	Richard W Collins		02/28/2006		Created		TD #1067 (BAEDI) and ITG #37427

History:	Richard W Collins		05/17/2006		Modified	
			Updated to use DP.NET prior to production deployment
			
			Richard W Collins		07/24/2006	Modified	TD #922 (BAEDI) 
			Removed call to ZeroPad, fixed potential bug in term add back with eEnroll2 count
				

Notes:		

Sample:

DECLARE	@intEmployersID		int
DECLARE	@intJobsID			int
DECLARE	@intLogLoadID		int
DECLARE	@intTestMode		int
DECLARE	@intAuditMode		int
DECLARE	@intTrackChanges	int

SET 	@intEmployersID		= 85
SET		@intJobsID 			= 857
SET		@intLogLoadID 		= -1
SET		@intTestMode 		= 1
SET		@intAuditMode		= 0
SET		@intTrackChanges	= 0


EXEC 	[dbo].[sp_JobLogic_Tomasello_DBA_CMC_C04_Unum_Voluntary_Life_ADD]	@intEmployersID, 
																			@intJobsID,
																			@intLogLoadID,
																			@intTestMode,
																			@intAuditMode,
																			@intTrackChanges
*******************************************************************/

DECLARE	@intError				int
DECLARE	@varMessage				varchar(255)
DECLARE	@varSPName				varchar(50)
DECLARE @varStoredProc			varchar(200)
DECLARE @varLogMsg				varchar(200)


/*
	DECLARE	@intEmployersID		int
	DECLARE	@intJobsID			int
	DECLARE	@intLogLoadID		int
	DECLARE	@intTestMode		int
	DECLARE	@intAuditMode		int
	DECLARE	@intTrackChanges	int

	SET 	@intEmployersID		= 85
	SET		@intJobsID 			= 857
	SET		@intLogLoadID 		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 0
*/


SET NOCOUNT ON

SET @varStoredProc = 'sp_JobLogic_Tomasello_DBA_CMC_C04_Unum_Voluntary_Life_ADD'


/*************************************************************************
CLIENT SPECIFIC TABLES
Move the information to the CLIENT SPECIFIC TABLES
*************************************************************************/
EXEC sp_br_DynamicMapping	@intEmployersID, 
							@intJobsID, 
							@intLogLoadID, 
							1
							
SET @varLogMsg = 'Dynamic Mapping'

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


/*************************************************************************
		Additional Mapping (if any)
*************************************************************************/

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
								
	
SET @varLogMsg = 'Conversions'
							
IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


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
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Tobacco Use', 1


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

	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Signature Date - #tmpAssignment Insert', 1

UPDATE		DO
SET			[SignatureDate] =	t.AssignmentDate
FROM		DataOutCMCC04UnumVolLifeADD DO
				INNER JOIN	#tmpAssignment AS t	
											ON		t.[PersonsID]			=	DO.[PersonsID]
WHERE	DO.[mapJobsID]	=	@intJobsID

DROP TABLE #tmpAssignment		
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Signature Date - Update', 1

/*************************************************************************
	Spouse Coverage Product 10, Option 1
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
											AND		OPT.[OptOutFlag]	=	0
WHERE		DO.[mapJobsID]	=	@intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Spouse Coverage - Y', 1

-- If there is no Option 1 for either Product 10 or 16 then set to N
UPDATE	DO
SET		[SpouseCoverage] = 'N'
FROM	DataOutCMCC04UnumVolLifeADD DO
WHERE	DO.[mapJobsID]	=	@intJobsID
AND		ISNULL([SpouseCoverage],'') = ''
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Spouse Coverage - N', 1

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
											AND		OPT.[OptOutFlag]	=	0
WHERE		DO.[mapJobsID]	=	@intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Child Coverage - Y', 1
	
-- If there is no Option 1 for either Product 12 or 18 then set to N
UPDATE	DO
SET		[ChildCoverage] = 'N'
FROM	DataOutCMCC04UnumVolLifeADD DO
WHERE	DO.[mapJobsID]	=	@intJobsID
AND		ISNULL([ChildCoverage],'') = ''
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Child Coverage - N', 1



/***********************************************************
	Add Type - Fill in with 'O' if this is a rehire
	Rehire is defined as having a termination record previous 
	file which has a termination date of less than 31 days from 
	the hire date.
***********************************************************/
UPDATE		DO
SET			[AddType] =	'O'
FROM		DataOutCMCC04UnumVolLifeADD DO
				INNER JOIN	ArchiveDataOutCMCC04UnumVolLifeADD AS ADO	
											ON		ADO.[mapJobsID]		=		DO.[mapJobsID]
											AND		ADO.[MapperID]		=		DO.[MapperID]
				INNER JOIN	Persons50	P
											ON		P.[mapJobsID]		=		DO.[mapJobsID]
											AND		P.[PersonsID]		=		DO.[PersonsID]
WHERE		DO.[mapJobsID] = @intJobsID
AND			ADO.[TermDate] IS NOT NULL
AND			Cast(ADO.[TermDate] as datetime) >= DateAdd(d,-31,P.[HireDate])		
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Add Type', 1
	
	

/***********************************************************
	Product Specific fields
	Employee Voluntary Life
	Product 14, Non Opt Out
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
											AND		OPT.[OptOutFlag]	= 	0
WHERE	DO.[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Product 14 Updates to DO', 1
		
/***********************************************************
	Spouse Voluntary Life
	Product 16, Non Opt Out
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
											AND		OPT.[OptOutFlag]	= 	0
WHERE	DO.[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Product 16 Updates to DO', 1	
	
/***********************************************************
	Child Voluntary Life
	Product 18, Non Opt Out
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
											AND		OPT.[OptOutFlag]	= 	0
WHERE	DO.[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Product 18 Updates to DO', 1

/***********************************************************
	Product Specific fields
	Employee Voluntary AD&D
	Product 8, Non Opt Out
***********************************************************/

UPDATE	DO	
SET		[EEADDBenefitID]				=	'AM',
		[EEADDPlanCode]					=	'5.0s17',
		[EEADDBenefitEffectiveDate] 	=	PC.[CoverageBeginDate],
		[EEADDBenefitQualifyingDate]	=	PC.[EventDate],		[EEADDBenefitSignatureDate]		=	PC.[AssignmentDate],
		[EEADDBenefitTermDate]			=	PC.[CoverageEndDate],
		[EEADDBenefitSelectionAmount]	=	PC.[Volume]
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
											AND		OPT.[OptOutFlag]	= 	0
WHERE	DO.[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Product 8 Updates to DO', 1

/***********************************************************
	Spouse Voluntary AD&D
	Product 10, Non Opt Out
***********************************************************/

UPDATE	DO	
SET		[SpouseADDBenefitID]				=	'AS',
		[SpouseADDPlanCode]					=	'5.0s37',
		[SpouseADDBenefitEffectiveDate] 	=	PC.[CoverageBeginDate],
		[SpouseADDBenefitQualifyingDate]	=	PC.[EventDate],
		[SpouseADDBenefitSignatureDate]		=	PC.[AssignmentDate],
		[SpouseADDBenefitTermDate]			=	PC.[CoverageEndDate],
		[SpouseADDBenefitSelectionAmount]	=	PC.[Volume]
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
											AND		OPT.[OptOutFlag]	= 	0
WHERE	DO.[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Product 8 Updates to DO', 1

/***********************************************************
	Child Voluntary AD&D
	Product 12, Non Opt Out
***********************************************************/

UPDATE	DO	
SET		[ChildADDBenefitID]					=	'AC',
		[ChildADDPlanCode]					=	'5.0N78',
		[ChildADDBenefitEffectiveDate] 		=	PC.[CoverageBeginDate],
		[ChildADDBenefitQualifyingDate]		=	PC.[EventDate],
		[ChildADDBenefitSignatureDate]		=	PC.[AssignmentDate],
		[ChildADDBenefitTermDate]			=	PC.[CoverageEndDate],
		[ChildADDBenefitSelectionAmount]	=	PC.[Volume]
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
											AND		OPT.[OptOutFlag]	= 	0
WHERE	DO.[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Product 12 Updates to DO', 1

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

SET @varLogMsg = 'Business Rules'

IF @@ERROR != 0 
	BEGIN
	
		SET		@intError = 10
		
		GOTO 	ERRORHANDLER
		
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


/***********************************************************
UPDATE THE TERMINATION RECORDS
***********************************************************/
IF @intTrackChanges = 1 
	BEGIN
		/*********************************************
				Flag the New Records with a N
		*********************************************/
		EXEC sp_Change_Mark_New_Records		@intEmployersID, 
											@intJobsID, 
											@vcAdditionalClause	= '',
											@intAddBackTerm		= 1,
											@intAddBackChange	= 0


		SET @varLogMsg = 'sp_Change_Mark_New_Records'
											
		IF @@ERROR != 0 
			BEGIN
				SET @intError = 10
				GOTO ERRORHANDLER
			END

		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1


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
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Clear Product Specific Fields for Terminated records added back', 1																	
			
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
		
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Mark Product Specific Action Flags', 1																	
			
			

			
		/**********************************************************************************************	
				Set Coverage End Date for termed records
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
																																							
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Set Coverage End Date for termed records', 1
			
		/**********************************************************************************************	
						Update Records added back from Archive to have most
						recent Demographic	data 
		**********************************************************************************************/
		UPDATE		DO
		SET			FirstName	=	P.[FirstName],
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
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Update Records added back from Archive to have most recent Demographic data', 1
			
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
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Spouse Records added back', 1
			
		/*************************************************************************
			CONVERSION -- For Spouse Gender.
		*************************************************************************/
		EXEC sp_Conversion_ForJobTables	@intEmployersID, 
										@intJobsID

			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'CONVERSION -- For Spouse Gender', 1
			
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
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Populate the TermDate if all active coverages are termed', 1
						
		/**********************************************************************************************	
					Employee Terminated from Employment (PersonsStatus = 1, 13 or 16)
		**********************************************************************************************/
		-- Case #1, Employee Terminated from Employment (PersonsStatus = 1) or Death (PersonStatus = 2)
		UPDATE		DO
		SET			[TermReason]	=	'TE',
					[ActionFlag]	=	'T'
		FROM		DataOutCMCC04UnumVolLifeADD DO
						INNER JOIN	Persons50 AS P	
									ON		P.[mapJobsID]			=	DO.[mapJobsID]
									AND		P.[MapperID]			=	DO.[MapperID]
									AND		P.[eePersonStatusID]	in  (1, 13, 16)	
		WHERE		DO.[mapJobsID]	=	@intJobsID
		AND			DO.[TermDate] IS NOT NULL
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Determine the Termination Reason Case #1 - TE', 1																
		
		/**********************************************************************************************	
						Update Term Reason for records added back from archive
						due to class change to from an eligible to ineligible class
						Additional Information will hold the original unmapped ClassID
		**********************************************************************************************/
		UPDATE		DO
		SET			[TermReason]	=	'CT',
					[ActionFlag]	= 	'T'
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
		AND			DO.[TermDate] IS NOT NULL
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Determine the Termination Reason Case #2 - CT', 1																
			
		/**********************************************************************************************	
						Update Term Reason to DC
						if no class change and a term date is present and personstatus not in 1,13,16 (i.e. no term reason)
		**********************************************************************************************/
		UPDATE		DO
		SET			[TermReason]	=	'DC',
					[ActionFlag]	=	'T'
		FROM		DataOutCMCC04UnumVolLifeADD DO
		WHERE		DO.[mapJobsID]	=	@intJobsID
		AND			DO.[TermDate] IS NOT NULL	
		AND			DO.[TermReason] IS NULL	
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Determine the Termination Reason Case #3 - DC', 1																
			
		/**********************************************************************************************	
						Format records added back from Archive
		**********************************************************************************************/
		EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutCMCC04UnumVolLifeADD', 'DOH',		101
		EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutCMCC04UnumVolLifeADD', 'DOB',		101
		EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutCMCC04UnumVolLifeADD', 'SpouseDOB',101
		EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutCMCC04UnumVolLifeADD', 'TermDate',	101							
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Format records added back from Archive', 1
		
		/**********************************************************************************************	
		--				Do not send term
		**********************************************************************************************/
		EXEC sp_br_DoNotSendTerm	@intJobsID,
									@vcTableName	= 'DataOutCMCC04UnumVolLifeADD',
									@vcColumnName	= 'TermDate',
									@intTimeOrDays	= 1
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Do not send terms', 1									
									
		/**********************************************************************************************	
						Do not send "New" terms
		**********************************************************************************************/
		UPDATE	DO
		SET		[ErrorFlag] = '1'
		FROM	DataOutCMCC04UnumVolLifeADD DO
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ActionFlag] = 'N'
		AND		DO.[TermReason] IS NOT NULL
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Do not send new terms', 1												
	
		/**********************************************************************************************	
					Send EE Coverage Records regardless of whether or not they change
					Product 14
		**********************************************************************************************/		
			
		UPDATE	DO
		SET		DO.[ActionFlag14] = 'C'
		FROM	DataOutCMCC04UnumVolLifeADD DO
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ActionFlag14] IS NULL
		AND		DO.[ActionFlag] IS NOT NULL
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Send EE Coverage Records regardless of whether or not they change - Product #14', 1																
		
		/**********************************************************************************************	
					Send EE Coverage Records regardless of whether or not they change
					Product 8
		**********************************************************************************************/		
			
		UPDATE	DO
		SET		DO.[ActionFlag8] = 'C'
		FROM	DataOutCMCC04UnumVolLifeADD DO
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ActionFlag8] IS NULL
		AND		DO.[ActionFlag] IS NOT NULL
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Send EE Coverage Records regardless of whether or not they change - Product #8', 1																


		/**********************************************************************************************	
				For Termed Records, Add any Changed coverage +  from above
		**********************************************************************************************/
		
		UPDATE	DO
		SET		[EELifeBenefitID]					=	ADO.[EELifeBenefitID],
				[EELifePlanCode]					=	ADO.[EELifePlanCode],
				[EELifeBenefitEffectiveDate] 		=	ADO.[EELifeBenefitEffectiveDate],
				[EELifeBenefitQualifyingDate]		=	ADO.[EELifeBenefitQualifyingDate],
				[EELifeBenefitSignatureDate]		=	ADO.[EELifeBenefitSignatureDate],
				[EELifeBenefitSelectionAmount]		=	ADO.[EELifeBenefitSelectionAmount],
				[EEADDBenefitID]					=	ADO.[EEADDBenefitID],
				[EEADDPlanCode]						=	ADO.[EEADDPlanCode],
				[EEADDBenefitEffectiveDate] 		=	ADO.[EEADDBenefitEffectiveDate],
				[EEADDBenefitQualifyingDate]		=	ADO.[EEADDBenefitQualifyingDate],
				[EEADDBenefitSignatureDate]			=	ADO.[EEADDBenefitSignatureDate],
				[EEADDBenefitSelectionAmount]		=	ADO.[EEADDBenefitSelectionAmount]
		FROM	DataOutCMCC04UnumVolLifeADD	DO
				INNER JOIN ArchiveDataOutCMCC04UnumVolLifeADD ADO
					ON	DO.[mapJobsID] = ADO.[mapJobsID]
					AND	DO.[PersonsID] = ADO.[PersonsID]
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		ISNULL(DO.[ActionFlag], '') = 'T'
		AND		ISNULL(ADO.[ActionFlag],'') != 'T'
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'For Termed Records, Add any Changed coverage', 1																

		/**********************************************************************************************	
				For Termed Records, Add any Changed coverage +  from above
				for opt-outs
				
				Product 14
		**********************************************************************************************/

		UPDATE	DO
		SET		[EELifeBenefitTermDate]		=	CASE WHEN OPT.[OptOutFlag] = 1 
													THEN Dateadd(d,-1,PC.[CoverageBeginDate])
													ELSE PC.[CoverageEndDate]
												END	
		FROM	DataOutCMCC04UnumVolLifeADD	DO
				INNER JOIN ArchiveDataOutCMCC04UnumVolLifeADD ADO
									ON		DO.[mapJobsID] 		= 	ADO.[mapJobsID]
									AND		DO.[PersonsID] 		= 	ADO.[PersonsID]
				INNER JOIN	Persons50 AS P	
									ON		P.[mapJobsID]		=	DO.[mapJobsID]
									AND		P.[MapperID]		=	DO.[MapperID]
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
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		ISNULL(DO.[ActionFlag], '') = 'T'
		AND		ISNULL(ADO.[ActionFlag],'') != 'T'
		AND		DO.[EELifeBenefitEffectiveDate] IS NOT NULL

		/**********************************************************************************************	
				For Termed Records, Add any Changed coverage +  from above
				for opt-outs
				
				Product 8
		**********************************************************************************************/

		UPDATE	DO
		SET		[EEADDBenefitTermDate]		=	CASE WHEN OPT.[OptOutFlag] = 1 
													THEN Dateadd(d,-1,PC.[CoverageBeginDate])
													ELSE PC.[CoverageEndDate]
												END
		FROM	DataOutCMCC04UnumVolLifeADD	DO
				INNER JOIN ArchiveDataOutCMCC04UnumVolLifeADD ADO
									ON		DO.[mapJobsID] 		= 	ADO.[mapJobsID]
									AND		DO.[PersonsID] 		= 	ADO.[PersonsID]
				INNER JOIN	Persons50 AS P	
									ON		P.[mapJobsID]		=	DO.[mapJobsID]
									AND		P.[MapperID]		=	DO.[MapperID]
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
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		ISNULL(DO.[ActionFlag], '') = 'T'
		AND		ISNULL(ADO.[ActionFlag],'') != 'T'
		AND		DO.[EEADDBenefitEffectiveDate] IS NOT NULL
		
		
		
	
		SET @varLogMsg = 'Track Changes Logic'
		
		IF @@ERROR != 0 
		BEGIN
			SET		@intError = 10
			GOTO 	ERRORHANDLER
		END

		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1

	END
	

/*************************************************************************
	Date Formatting for Terms added back (if needed)
*************************************************************************/
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutCMCC04UnumVolLifeADD', 'EELifeBenefitTermDate',	101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutCMCC04UnumVolLifeADD', 'EEADDBenefitTermDate',		101


SET @varLogMsg = 'Term add-back Formatting'

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Term add-back Formatting'

/*************************************************************************
HEADER / TRAILER
*************************************************************************/

/*************************************************************************
	Populate eEnroll2 on 1st record only
*************************************************************************/

UPDATE	DO
SET		[eEnroll2] = NULL
FROM	DataOutCMCC04UnumVolLifeADD DO
WHERE	DO.[mapJobsID] = @intJobsID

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


RETURN


ERRORHANDLER:
	--Get the SP Name
	Select @varSPName = OBJECT_NAME(@@PROCID)
	
	

	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 10 THEN 'Error at ' + @varLogMsg
			ELSE 'General Error at #' + Cast(@intError as varchar)
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	
	/*************************************************************************
		Log Error and Conclude Job Logging to mapDataProcessorMonitor
	*************************************************************************/
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, 'Error', @varMessage, 0 ,0
	
	
	RAISERROR(@varMessage, 16, 1)

	RETURN