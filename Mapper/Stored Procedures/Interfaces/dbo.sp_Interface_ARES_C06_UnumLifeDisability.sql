CREATE PROCEDURE stage.sp_Interface_ARES_C06_UnumLifeDisability
								(
								@intEmployersID as int, 
								@intJobsID 		as int
								)


AS


/******************************************************************
Purpose :	This Proc will do a Unum Life / Disability pull for Ares Corporation

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Richard W Collins		07/05/2005

History:	Richard W Collins		07/05/2005	Created

Notes:		

Sample:

DECLARE		@intEmployersID	int
DECLARE		@intJobsID		int

SET 		@intEmployersID	= 72
SET			@intJobsID 		= 711

exec 	dbo.sp_Interface_ARES_C06_UnumLifeDisability 	@intEmployersID, @intJobsID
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
	SET 	@intEmployersID 	= x
	SET 	@intJobsID 			= x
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
Consolidate Pending Coverages for EOI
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


/************************************************************
-- 		Update OptionsID info for Products 5, 6, and 13
************************************************************/
UPDATE	DO
SET		[OptionBAFFCode5] = OPT.[EmployerKey]
FROM	DataOutARESC06UnumLifeDisability AS DO
		INNER JOIN PersonCoverage50 AS PC
			ON PC.PersonsID = DO.PersonsID
		INNER JOIN camProducts AS PROD
			ON PROD.ProductsID = PC.ProductsID
		INNER JOIN camOptions AS OPT
			ON OPT.ProductsID = PC.ProductsID
			AND OPT.OptionsID = PC.OptionsID
WHERE 	DO.[mapJobsID] = @intJobsID
AND		(CAST(PROD.EmployerKey AS int) = 5) 								-- 5	==	Short Term Disability
AND		DO.[Policy] = '524641'
	
UPDATE	DO
SET		[OptionBAFFCode6] = OPT.[EmployerKey]
FROM	DataOutARESC06UnumLifeDisability AS DO
		INNER JOIN PersonCoverage50 AS PC
			ON PC.PersonsID = DO.PersonsID
		INNER JOIN camProducts AS PROD
			ON PROD.ProductsID = PC.ProductsID
		INNER JOIN camOptions AS OPT
			ON OPT.ProductsID = PC.ProductsID
			AND OPT.OptionsID = PC.OptionsID
WHERE 	DO.[mapJobsID] = @intJobsID
AND		(CAST(PROD.EmployerKey AS int) = 6) 								-- 6	==	Long Term Disability
AND		DO.[Policy] = '524641'

	

UPDATE	DO
SET		[OptionBAFFCode13] = OPT.[EmployerKey]
FROM	DataOutARESC06UnumLifeDisability AS DO
		INNER JOIN PersonCoverage50 AS PC
			ON PC.PersonsID = DO.PersonsID
		INNER JOIN camProducts AS PROD
			ON PROD.ProductsID = PC.ProductsID
		INNER JOIN camOptions AS OPT
			ON OPT.ProductsID = PC.ProductsID
			AND OPT.OptionsID = PC.OptionsID
WHERE 	DO.[mapJobsID] = @intJobsID
AND		(CAST(PROD.EmployerKey AS int) = 13) 								-- 13	==	Group Term Life
AND		DO.[Policy] = '524641'
/************************************************************
-- 		Update OptionsID info for Products 14, 16, and 18
************************************************************/
UPDATE	DO
SET		[OptionBAFFCode14] = OPT.[EmployerKey]
FROM	DataOutARESC06UnumLifeDisability AS DO
		INNER JOIN ConsolidatedPendingPersCoverage50 AS PC
			ON PC.PersonsID = DO.PersonsID
		INNER JOIN camProducts AS PROD
			ON PROD.ProductsID = PC.ProductsID
		INNER JOIN camOptions AS OPT
			ON OPT.ProductsID = PC.ProductsID
			AND OPT.OptionsID = PC.OptionsID
WHERE 	DO.[mapJobsID] = @intJobsID
AND		(CAST(PROD.EmployerKey AS int) = 14) 								-- 14	==	Employee Supplemental Life
AND		DO.[Policy] = '599898'
	
UPDATE	DO
SET		[OptionBAFFCode16] = OPT.[EmployerKey]
FROM	DataOutARESC06UnumLifeDisability AS DO
		INNER JOIN ConsolidatedPendingPersCoverage50 AS PC
			ON PC.PersonsID = DO.PersonsID
		INNER JOIN camProducts AS PROD
			ON PROD.ProductsID = PC.ProductsID
		INNER JOIN camOptions AS OPT
			ON OPT.ProductsID = PC.ProductsID
			AND OPT.OptionsID = PC.OptionsID
WHERE 	DO.[mapJobsID] = @intJobsID
AND		(CAST(PROD.EmployerKey AS int) = 16) 								-- 16	==	Spouse Supplemental Life
AND		DO.[Policy] = '599898'
	
UPDATE	DO
SET		[OptionBAFFCode18] = OPT.[EmployerKey]
FROM	DataOutARESC06UnumLifeDisability AS DO
		INNER JOIN ConsolidatedPendingPersCoverage50 AS PC
			ON PC.PersonsID = DO.PersonsID
		INNER JOIN camProducts AS PROD
			ON PROD.ProductsID = PC.ProductsID
		INNER JOIN camOptions AS OPT
			ON OPT.ProductsID = PC.ProductsID
			AND OPT.OptionsID = PC.OptionsID
WHERE 	DO.[mapJobsID] = @intJobsID
AND	(	CAST(PROD.EmployerKey AS int) = 18) 								-- 18	==	Child(ren) Supplemental Life
AND		DO.[Policy] = '599898'

/************************************************************
-- 	Update Signature Date with Maximum of AssignmentDate from Products 14,16 and 18 not including waivers
	For Policy #599898
************************************************************/
UPDATE		DO
SET			[SignatureDate] = dbo.mapMax3Date(PC14.[AssignmentDate],PC16.[AssignmentDate],PC18.[AssignmentDate])
FROM		DataOutARESC06UnumLifeDisability 	AS DO
INNER JOIN 	ConsolidatedPendingPersCoverage50 	AS PC14	ON	PC14.[mapJobsID]		= 	DO.[mapJobsID]
														AND PC14.[PersonsID]		= 	DO.[PersonsID]
INNER JOIN 	ConsolidatedPendingPersCoverage50 	AS PC16	ON	PC16.[mapJobsID] 		= 	DO.[mapJobsID]
														AND PC16.[PersonsID] 		= 	DO.[PersonsID]
INNER JOIN 	ConsolidatedPendingPersCoverage50 	AS PC18	ON	PC18.[mapJobsID] 		= 	DO.[mapJobsID]
														AND PC18.[PersonsID] 		= 	DO.[PersonsID]
INNER JOIN 	camProducts AS PROD14						ON	PROD14.[EmployersID] 	= 	PC14.[EmployersID]
														AND PROD14.[ProductsID] 	= 	PC14.[ProductsID]
INNER JOIN 	camProducts AS PROD16						ON	PROD16.[EmployersID] 	= 	PC16.[EmployersID]
														AND PROD16.[ProductsID] 	= 	PC16.[ProductsID]
INNER JOIN 	camProducts AS PROD18						ON	PROD18.[EmployersID] 	= 	PC18.[EmployersID]
														AND PROD18.[ProductsID] 	= 	PC18.[ProductsID]
INNER JOIN 	camOptions AS OPT14							ON	OPT14.[EmployersID]		=	PC14.[EmployersID]
														AND OPT14.[ProductsID] 		= 	PC14.[ProductsID]
														AND OPT14.[OptionsID] 		= 	PC14.[OptionsID]
INNER JOIN 	camOptions AS OPT16							ON	OPT16.[EmployersID]		=	PC16.[EmployersID]
														AND OPT16.[ProductsID] 		= 	PC16.[ProductsID]
														AND OPT16.[OptionsID] 		= 	PC16.[OptionsID]
INNER JOIN 	camOptions AS OPT18							ON	OPT18.[EmployersID]		=	PC18.[EmployersID]
														AND OPT18.[ProductsID] 		= 	PC18.[ProductsID]
														AND OPT18.[OptionsID] 		= 	PC18.[OptionsID]WHERE 	DO.[mapJobsID] = @intJobsID
AND	
(
	(
		(CAST(PROD14.EmployerKey AS int) = 14) AND				-- 14	==	Employee Supplemental Life
		(CAST(OPT14.Employerkey AS int) IN (1))					-- 1	==	Employee Supplemental Term Life
	)
	OR
	(
		(CAST(PROD16.EmployerKey AS int) = 16) AND				-- 16	==	Spouse Supplemental Life
		(CAST(OPT16.Employerkey AS int) IN (1))					-- 1	==	Spouse Supplemental Term Life
	)
	OR
	(
		(CAST(PROD18.EmployerKey AS int) = 18) AND				-- 18	==	Child(ren) Supplemental Life
		(CAST(OPT18.Employerkey AS int) IN (1))				 	-- 1	==	Child(ren) Supplemental Term Life
	)
)
AND	DO.[Policy] = '599898'										-- Policy # for Life

/************************************************************
-- Update ReasonForTermination for Supplemental Life
************************************************************/
UPDATE	DO
SET		[TermReason] 	= 	CASE P.[eePersonStatusID]
								WHEN 1 THEN 'TE'
								ELSE NULL
							END
FROM	DataOutARESC06UnumLifeDisability AS DO
INNER JOIN 	Persons50 AS P								ON	P.[mapJobsID] 			= 	DO.[mapJobsID]
														AND P.[MapperID] 			= 	DO.[PersonsMapperID]
INNER JOIN 	ConsolidatedPendingPersCoverage50 AS PC		ON	PC.[mapJobsID] 			= 	P.[mapJobsID]
														AND PC.[PersonsID] 			= 	P.[PersonsID]
INNER JOIN 	camProducts AS PROD							ON	PROD.[EmployersID] 		=	PC.[EmployersID]
														AND PROD.[ProductsID] 		= 	PC.[ProductsID]
INNER JOIN camOptions AS OPT							ON	OPT.[EmployersID]		=	PROD.[EmployersID]
														AND OPT.[ProductsID] 		= 	PC.[ProductsID]
														AND OPT.[OptionsID] 		= 	PC.[OptionsID]
WHERE 	DO.[mapJobsID] = @intJobsID
AND	(	
		(CAST(PROD.EmployerKey AS int) = 5) AND					-- 5	==	Short Term Disability
		(CAST(OPT.Employerkey AS int) IN (1))					-- 1	==	Short Term Disability Opt In 
		OR
		(CAST(PROD.EmployerKey AS int) = 6) AND					-- 6	==	Long Term Disability
		(CAST(OPT.Employerkey AS int) IN (1))					-- 1	==	Long Term Disability Opt In
		OR
		(CAST(PROD.EmployerKey AS int) = 13) AND				-- 13	==	Group Term Life
		(CAST(OPT.Employerkey AS int) IN (1))					-- 1	==	Group Term Life Opt In 
		OR
		(CAST(PROD.EmployerKey AS int) = 14) AND				-- 14	==	Employee Supplemental Life
		(CAST(OPT.Employerkey AS int) IN (1))					-- 1	==	Employee Supplemental Term Life 
		OR
		(CAST(PROD.EmployerKey AS int) = 16) AND				-- 16	==	Spouse Supplemental Life
		(CAST(OPT.Employerkey AS int) IN (1))					-- 1	==	Spouse Supplemental Term Life 
		OR
		(CAST(PROD.EmployerKey AS int) = 18) AND				-- 18	==	Child Supplemental Life
		(CAST(OPT.Employerkey AS int) IN (1))					-- 1	==	Child Supplemental Term Life 
	)
AND	DO.[TermDate] IS NOT NULL

		
/************************************************************
-- Update PERSON Spouse Data 
************************************************************/
UPDATE		DO
SET			[SpouseFirstName]	= 	D.[FirstName],
			[SpouseGDR] 		= 	D.[eeGenderID],
			[SpouseDOB] 		= 	D.[DateOfBirth]
FROM		DataOutARESC06UnumLifeDisability AS DO
INNER JOIN 	Persons50 AS P							ON	P.[mapJobsID] 		= 	DO.[mapJobsID]
													AND P.[MapperID] 		= 	DO.[PersonsMapperID]
INNER JOIN 	ConsolidatedPendingPersCoverage50 AS PC	ON	PC.[mapJobsID] 		= 	P.[mapJobsID]
													AND PC.[PersonsID] 		= 	P.[PersonsID]
INNER JOIN 	camProducts AS PROD						ON	PROD.[EmployersID] 	=	PC.[EmployersID]
													AND PROD.[ProductsID] 	= 	PC.[ProductsID]
INNER JOIN 	camOptions AS OPT						ON	OPT.[EmployersID]	=	PROD.[EmployersID]
													AND OPT.[ProductsID] 	= 	PC.[ProductsID]
													AND OPT.[OptionsID] 	= 	PC.[OptionsID]
INNER JOIN 	Dependents50 AS D						ON	D.[mapJobsID]		=	P.[mapJobsID]
													AND	D.[PersonsID] 		= 	P.[PersonsID]
WHERE 	DO.[mapJobsID] = @intJobsID
AND		(CAST(PROD.EmployerKey AS int) = 16)								-- 16	==	Spouse Life Insurance
AND		(CAST(OPT.EmployerKey AS int) IN (1))								-- 1	==	Spouse Life Insurance
AND		DO.[Policy]  = '599898'												

/************************************************************
-- Update PERSON Spouse Life Coverage Data 
************************************************************/
UPDATE		DO
SET			[SpouseCoverage] 	= 	'Y'
FROM		DataOutARESC06UnumLifeDisability AS DO
INNER JOIN 	Persons50 AS P							ON	P.[mapJobsID] 		= 	DO.[mapJobsID]
													AND P.[MapperID] 		= 	DO.[PersonsMapperID]
INNER JOIN 	ConsolidatedPendingPersCoverage50 AS PC	ON	PC.[mapJobsID] 		= 	P.[mapJobsID]
													AND PC.[PersonsID] 		= 	P.[PersonsID]
INNER JOIN 	camProducts AS PROD						ON	PROD.[EmployersID] 	=	PC.[EmployersID]
													AND PROD.[ProductsID] 	= 	PC.[ProductsID]
INNER JOIN 	camOptions AS OPT						ON	OPT.[EmployersID]	=	PROD.[EmployersID]
													AND OPT.[ProductsID] 	= 	PC.[ProductsID]
													AND OPT.[OptionsID] 	= 	PC.[OptionsID]
INNER JOIN 	Dependents50 AS D						ON	D.[mapJobsID]		=	P.[mapJobsID]
													AND	D.[PersonsID] 		= 	P.[PersonsID]
WHERE 	DO.mapJobsID = @intJobsID
AND		(CAST(PROD.EmployerKey AS int) = 16)								-- 16	==	Spouse Life Insurance
AND		(CAST(OPT.EmployerKey AS int) IN (1))								-- 1	==	Spouse Life Insurance
AND		D.[eeDependentRelationID] = 2										-- 2	==	Spouse
AND		DO.[Policy]  = '599898'												

/************************************************************
-- Update PERSON Spouse Life Coverage Data 
************************************************************/
UPDATE		DO
SET			[ChildCoverage] 	= 	'Y'
FROM		DataOutARESC06UnumLifeDisability AS DO
INNER JOIN 	Persons50 AS P							ON	P.[mapJobsID] 		= 	DO.[mapJobsID]
													AND P.[MapperID] 		= 	DO.[PersonsMapperID]
INNER JOIN 	ConsolidatedPendingPersCoverage50 AS PC	ON	PC.[mapJobsID] 		= 	P.[mapJobsID]
													AND PC.[PersonsID] 		= 	P.[PersonsID]
INNER JOIN 	camProducts AS PROD						ON	PROD.[EmployersID] 	=	PC.[EmployersID]
													AND PROD.[ProductsID] 	= 	PC.[ProductsID]
INNER JOIN 	camOptions AS OPT						ON	OPT.[EmployersID]	=	PROD.[EmployersID]
													AND OPT.[ProductsID] 	= 	PC.[ProductsID]
													AND OPT.[OptionsID] 	= 	PC.[OptionsID]
INNER JOIN 	Dependents50 AS D						ON	D.[mapJobsID]		=	P.[mapJobsID]
													AND	D.[PersonsID] 		= 	P.[PersonsID]
WHERE 	DO.mapJobsID = @intJobsID
AND		(CAST(PROD.EmployerKey AS int) = 18)								-- 18	==	Child Life Insurance
AND		(CAST(OPT.EmployerKey AS int) IN (1))								-- 1	==	Spouse Life Insurance
AND		D.[eeDependentRelationID] != 2										-- Not spouse
AND		DO.[Policy]  = '599898'												

/************************************************************
-- Update PERSON Supplemental Life Coverage Data 
************************************************************/
UPDATE		DO
SET			[BenefitID1] 				= 	'LM',
			[PlanCode1] 				= 	'5.0N22',
			[BenefitEffectiveDate1] 	= 	PC.[CoverageChangeDate],
			[BenefitSignatureDate1] 	= 	PC.[AssignmentDate],
			[BenefitTermDate1]		 	= 	PC.[CoverageEndDate],
			[BenefitSelectionAmount1] 	= 	PC.[Volume],
			[ActionFlag] = 'EE'
FROM		DataOutARESC06UnumLifeDisability AS DO
INNER JOIN 	ConsolidatedPendingPersCoverage50 AS PC	ON	PC.[mapJobsID] 		= 	DO.[mapJobsID]
													AND PC.[PersonsID] 		= 	DO.[PersonsID]
INNER JOIN 	camProducts AS PROD						ON	PROD.[EmployersID] 	=	PC.[EmployersID]
													AND PROD.[ProductsID] 	= 	PC.[ProductsID]
INNER JOIN 	camOptions AS OPT						ON	OPT.[EmployersID]	=	PROD.[EmployersID]
													AND OPT.[ProductsID] 	= 	PC.[ProductsID]
													AND OPT.[OptionsID] 	= 	PC.[OptionsID]
WHERE 	DO.mapJobsID = @intJobsID
AND		DO.[BenefitID1] IS Null
AND		(CAST(PROD.EmployerKey AS int) = 14)								-- 14	==	Supplemental Life Insurance
AND		(CAST(OPT.Employerkey AS int) IN (1))								-- 1	==	Employee Supplemental Term Life
AND		DO.[Policy]  = '599898'												

/************************************************************
-- Person - BenefitSelectionAmount use Pending Volume if one exists
************************************************************/
UPDATE	DO
SET		[BenefitSelectionAmount1] = PC.[Volume]
FROM	DataOutARESC06UnumLifeDisability AS DO
INNER JOIN 	PendingPersCoverage50		 AS PC		ON	PC.[mapJobsID] 		= 	DO.[mapJobsID]
													AND PC.[PersonsID] 		= 	DO.[PersonsID]
INNER JOIN 	camProducts AS PROD						ON	PROD.[EmployersID] 	=	PC.[EmployersID]
													AND PROD.[ProductsID] 	= 	PC.[ProductsID]
INNER JOIN 	camOptions AS OPT						ON	OPT.[EmployersID]	=	PROD.[EmployersID]
													AND OPT.[ProductsID] 	= 	PC.[ProductsID]
													AND OPT.[OptionsID] 	= 	PC.[OptionsID]
WHERE 	DO.[mapJobsID] = @intJobsID
AND		(CAST(PROD.EmployerKey AS int) = 14)								-- 14	==	Supplemental Life Insurance
AND		(CAST(OPT.Employerkey AS int) IN (1))								-- 1	==	Employee Supplemental Term Life
AND		DO.[ActionFlag] = 'EE'
AND		DO.[Policy]  = '599898'												

/************************************************************
-- Update Spouse Supplemental Life Coverage Data 
************************************************************/
UPDATE		DO
SET			[BenefitID2] 				= 	'LS',
			[PlanCode2] 				= 	'5.AN27',
			[BenefitEffectiveDate2] 	= 	PC.[CoverageChangeDate],
			[BenefitSignatureDate2] 	= 	PC.[AssignmentDate],
			[BenefitTermDate2]		 	= 	PC.[CoverageEndDate],
			[BenefitSelectionAmount2] 	= 	PC.[Volume],
			[ActionFlag] = 'S1'
FROM		DataOutARESC06UnumLifeDisability AS DO
INNER JOIN 	ConsolidatedPendingPersCoverage50 AS PC	ON	PC.[mapJobsID] 		= 	DO.[mapJobsID]
													AND PC.[PersonsID] 		= 	DO.[PersonsID]
INNER JOIN 	camProducts AS PROD						ON	PROD.[EmployersID] 	=	PC.[EmployersID]
													AND PROD.[ProductsID] 	= 	PC.[ProductsID]
INNER JOIN 	camOptions AS OPT						ON	OPT.[EmployersID]	=	PROD.[EmployersID]
													AND OPT.[ProductsID] 	= 	PC.[ProductsID]
													AND OPT.[OptionsID] 	= 	PC.[OptionsID]
WHERE 	DO.[mapJobsID] = @intJobsID
AND		DO.[BenefitID2] IS NULL
AND		(CAST(PROD.EmployerKey AS int) = 16)								-- 16	==	Supplemental Life Insurance
AND		(CAST(OPT.Employerkey AS int) IN (1))								-- 1	==	Spouse Supplemental Term Life
AND		DO.[Policy]  = '599898'												

/************************************************************
-- Spouse - BenefitSelectionAmount use Pending Volume if one exists
************************************************************/
UPDATE	DO
SET		[BenefitSelectionAmount2] = PC.[Volume]
FROM	DataOutARESC06UnumLifeDisability AS DO
INNER JOIN 	PendingPersCoverage50		 AS PC		ON	PC.[mapJobsID] 		= 	DO.[mapJobsID]
													AND PC.[PersonsID] 		= 	DO.[PersonsID]
INNER JOIN 	camProducts AS PROD						ON	PROD.[EmployersID] 	=	PC.[EmployersID]
													AND PROD.[ProductsID] 	= 	PC.[ProductsID]
INNER JOIN 	camOptions AS OPT						ON	OPT.[EmployersID]	=	PROD.[EmployersID]
													AND OPT.[ProductsID] 	= 	PC.[ProductsID]
													AND OPT.[OptionsID] 	= 	PC.[OptionsID]
WHERE 	DO.mapJobsID = @intJobsID
AND		(CAST(PROD.EmployerKey AS int) = 16)								-- 16	==	Supplemental Life Insurance
AND		(CAST(OPT.Employerkey AS int) IN (1))								-- 1	==	Spouse Supplemental Term Life
AND		DO.[ActionFlag] = 'S1'
AND		DO.[Policy]  = '599898'												

/************************************************************
-- Update Child Supplemental Life Coverage Data 
************************************************************/
UPDATE		DO
SET			[BenefitID3] 				= 	'LC',
			[PlanCode3] 				= 	'5.AN12',
			[BenefitEffectiveDate3] 	= 	PC.[CoverageChangeDate],
			[BenefitSignatureDate3] 	= 	PC.[AssignmentDate],
			[BenefitTermDate3]		 	= 	PC.[CoverageEndDate],
			[BenefitSelectionAmount3] 	= 	PC.[Volume],
			[ActionFlag] = 'C1'
FROM		DataOutARESC06UnumLifeDisability AS DO
INNER JOIN 	ConsolidatedPendingPersCoverage50 AS PC	ON	PC.[mapJobsID] 		= 	DO.[mapJobsID]
													AND PC.[PersonsID] 		= 	DO.[PersonsID]
INNER JOIN 	camProducts AS PROD						ON	PROD.[EmployersID] 	=	PC.[EmployersID]
													AND PROD.[ProductsID] 	= 	PC.[ProductsID]
INNER JOIN 	camOptions AS OPT						ON	OPT.[EmployersID]	=	PROD.[EmployersID]
													AND OPT.[ProductsID] 	= 	PC.[ProductsID]
													AND OPT.[OptionsID] 	= 	PC.[OptionsID]
WHERE 	DO.[mapJobsID] = @intJobsID
AND		DO.[BenefitID3] IS NULL
AND		(CAST(PROD.EmployerKey AS int) = 18)								-- 18	==	Supplemental Life Insurance
AND		(CAST(OPT.Employerkey AS int) IN (1))								-- 1	==	Child Supplemental Term Life
AND		DO.[Policy]  = '599898'												

/************************************************************
-- Child - BenefitSelectionAmount use Pending Volume if one exists
************************************************************/
UPDATE	DO
SET		[BenefitSelectionAmount3] = PC.[Volume]
FROM	DataOutARESC06UnumLifeDisability AS DO
INNER JOIN 	PendingPersCoverage50		 AS PC		ON	PC.[mapJobsID] 		= 	DO.[mapJobsID]
													AND PC.[PersonsID] 		= 	DO.[PersonsID]
INNER JOIN 	camProducts AS PROD						ON	PROD.[EmployersID] 	=	PC.[EmployersID]
													AND PROD.[ProductsID] 	= 	PC.[ProductsID]
INNER JOIN 	camOptions AS OPT						ON	OPT.[EmployersID]	=	PROD.[EmployersID]
													AND OPT.[ProductsID] 	= 	PC.[ProductsID]
													AND OPT.[OptionsID] 	= 	PC.[OptionsID]
WHERE 	DO.mapJobsID = @intJobsID
AND		(CAST(PROD.EmployerKey AS int) = 18)								-- 18	==	Supplemental Life Insurance
AND		(CAST(OPT.Employerkey AS int) IN (1))								-- 1	==	Child Supplemental Term Life
AND		DO.[ActionFlag] = 'C1'
AND		DO.[Policy]  = '599898'												


/************************************************************
	Map Division
************************************************************/
UPDATE	DO
SET		DO.[Division] = CASE
							WHEN DO.[Division] = '6' AND DO.[Policy] = '524641' THEN '001'
							WHEN DO.[Division] != '6' AND DO.[Policy] = '524641' THEN '002'
							WHEN DO.[Policy] = '599898' THEN '001'
						END
FROM	DataOutARESC06UnumLifeDisability DO
WHERE	DO.[mapJobsID] = @intJobsID


/************************************************************
	Map Salary
************************************************************/
UPDATE	DO
SET		DO.[Salary] = PSV.[Salary1Value]
FROM	DataOutARESC06UnumLifeDisability DO
JOIN	PersonSalaryValue50 PSV ON		DO.[mapJobsID] 			= PSV.[mapJobsID]
								AND		DO.[mapEmployersID]		= PSV.[EmployersID]
								AND		DO.[PersonsID]			= PSV.[PersonsID]
WHERE	DO.[mapJobsID] = @intJobsID

/************************************************************
-- 		Update Effective date to be the earliest coverage begin date from products 5,6,13
************************************************************/
UPDATE		DO
SET			[EffectiveDate] = dbo.mapMax3Date(PC5.[CoverageBeginDate],PC6.[CoverageBeginDate],PC13.[CoverageBeginDate])
FROM		DataOutARESC06UnumLifeDisability 	AS DO
INNER JOIN 	ConsolidatedPendingPersCoverage50 	AS PC5	ON	PC5.[mapJobsID]		= 	DO.[mapJobsID]
														AND PC5.[PersonsID]		= 	DO.[PersonsID]
INNER JOIN 	ConsolidatedPendingPersCoverage50 	AS PC6	ON	PC6.[mapJobsID] 		= 	DO.[mapJobsID]
														AND PC6.[PersonsID] 		= 	DO.[PersonsID]
INNER JOIN 	ConsolidatedPendingPersCoverage50 	AS PC13	ON	PC13.[mapJobsID] 		= 	DO.[mapJobsID]
														AND PC13.[PersonsID] 		= 	DO.[PersonsID]
INNER JOIN 	camProducts AS PROD5						ON	PROD5.[EmployersID] 	= 	PC5.[EmployersID]
														AND PROD5.[ProductsID] 		= 	PC5.[ProductsID]
INNER JOIN 	camProducts AS PROD6						ON	PROD6.[EmployersID] 	= 	PC6.[EmployersID]
														AND PROD6.[ProductsID] 		= 	PC6.[ProductsID]
INNER JOIN 	camProducts AS PROD13						ON	PROD13.[EmployersID] 	= 	PC13.[EmployersID]
														AND PROD13.[ProductsID] 	= 	PC13.[ProductsID]
INNER JOIN 	camOptions AS OPT5							ON	OPT5.[EmployersID]		=	PC5.[EmployersID]
														AND OPT5.[ProductsID] 		= 	PC5.[ProductsID]
														AND OPT5.[OptionsID] 		= 	PC5.[OptionsID]
INNER JOIN 	camOptions AS OPT6							ON	OPT6.[EmployersID]		=	PC6.[EmployersID]
														AND OPT6.[ProductsID] 		= 	PC6.[ProductsID]
														AND OPT6.[OptionsID] 		= 	PC6.[OptionsID]
INNER JOIN 	camOptions AS OPT13							ON	OPT13.[EmployersID]		=	PC13.[EmployersID]
														AND OPT13.[ProductsID] 		= 	PC13.[ProductsID]
														AND OPT13.[OptionsID] 		= 	PC13.[OptionsID]
WHERE 	DO.[mapJobsID] = @intJobsID
AND	
(
	(
		(CAST(PROD5.EmployerKey AS int) = 5) AND				-- 5	==	Short Term Disability	
		(CAST(OPT5.Employerkey AS int) IN (1))					-- 1	==	Automatically enrolled	
	)
	OR
	(
		(CAST(PROD6.EmployerKey AS int) = 6) AND				-- 6	==	Long Term Disability
		(CAST(OPT6.Employerkey AS int) IN (1))					-- 1	==	Automatically enrolled
	)
	OR
	(
		(CAST(PROD13.EmployerKey AS int) = 13) AND				-- 13	==	Group Term Life
		(CAST(OPT13.Employerkey AS int) IN (1))				 	-- 1	==	Automatically enrolled
	)
)
AND	DO.[Policy] = '524641'										-- Policy # for Disability / Group Term Life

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
BUSINESS RULE
*************************************************************************/
/*
EXEC sp_br_SSN_To_AllNumeric @intEmployersID, @intJobsID, 'DataOutBorderFoodsC05Alliance401K', 'SSN'
EXEC sp_br_Chop_Field		 @intEmployersID, @intJobsID, 'DataOutBorderFoodsC05Alliance401K', 'MiddleInitial', 1

exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBorderFoodsC05Alliance401K', 'OriginalHireDate',	101
*/
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutARESC06UnumLifeDisability', 'DOH',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutARESC06UnumLifeDisability', 'TermDate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutARESC06UnumLifeDisability', 'DOB',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutARESC06UnumLifeDisability', 'SpouseDOB',	101

exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutARESC06UnumLifeDisability', 'SignatureDate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutARESC06UnumLifeDisability', 'EffectiveDate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutARESC06UnumLifeDisability', 'SpouseCoverage',	101

exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutARESC06UnumLifeDisability', 'BenefitEffectiveDate1',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutARESC06UnumLifeDisability', 'BenefitQualifyingDate1',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutARESC06UnumLifeDisability', 'BenefitSignatureDate1',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutARESC06UnumLifeDisability', 'BenefitTermDate1',	101

exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutARESC06UnumLifeDisability', 'BenefitEffectiveDate2',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutARESC06UnumLifeDisability', 'BenefitQualifyingDate2',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutARESC06UnumLifeDisability', 'BenefitSignatureDate2',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutARESC06UnumLifeDisability', 'BenefitTermDate2',	101

exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutARESC06UnumLifeDisability', 'BenefitEffectiveDate3',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutARESC06UnumLifeDisability', 'BenefitQualifyingDate3',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutARESC06UnumLifeDisability', 'BenefitSignatureDate3',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutARESC06UnumLifeDisability', 'BenefitTermDate3',	101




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
											@vcAdditionalClause	= ' AND A.[Policy] = B.[Policy]',
											@intAddBackTerm		= 1,
											@intAddBackChange	= 0


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 9
				GOTO ERRORHANDLER
			END


		/**********************************************************************************************	
		--		Set Coverage End Date for termed records
		**********************************************************************************************/
		/*
		DECLARE	@varValue	varchar(255)
		SET		@varValue = CAST(GETDATE() as varchar)
		
		EXEC sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
									@intJobsID 				= @intJobsID,
									@varTableName			= '',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'xxxxDate',
									@intCoverageDate		= 1,
									@varCampusVersionTable	= '50',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= 'xx',
									@varDateForNulls		= @varValue,
									@intConvertDateFormat	= 101


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 10
				GOTO ERRORHANDLER
			END
		*/
		/**********************************************************************************************	
		--				Do not send terms more than once
		**********************************************************************************************/
		
		EXEC sp_br_DoNotSendTerm	@intJobsID,
									@vcTableName	= 'DataOutARESC06UnumLifeDisability',
									@vcColumnName	= 'TermDate',
									@intTimeOrDays	= 1
		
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
	
	

-- Add eEnroll Count to the 1st record of the file only.  Only add to the top record.
-- If no records for products 5,6,13 exist find the top record from products 14,16,18 and 
-- populate the eRnroll count in that record.

DECLARE @varSSN as varchar(20)
DECLARE @intRecCount as int

IF EXISTS (SELECT TOP 1 * FROM DataOutARESC06UnumLifeDisability DO WHERE DO.[mapJobsID] = @intJobsID AND DO.[Policy] = '524641' AND DO.[ErrorFlag] IS NULL AND DO.[ACTIONFLAG] IS NOT NULL)
	BEGIN
		SELECT TOP 1 @varSSN = [MemberID]
		FROM DataOutARESC06UnumLifeDisability DO 
		WHERE DO.[mapJobsID] = @intJobsID
		AND DO.[Policy] = '524641'
		AND DO.[ErrorFlag] IS NULL
		AND DO.[ActionFlag] IS NOT NULL
		ORDER BY MemberID ASC
		
		SELECT 	@intRecCount = Count(*)
		FROM	DataOutARESC06UnumLifeDisability DO
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ErrorFlag] IS NULL
				
		UPDATE	DO
		SET		DO.[eEnroll2] = Ltrim(RTrim(Cast(@intRecCount as varchar)))
		FROM	DataOutARESC06UnumLifeDisability DO
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[MemberID] = @varSSN
		AND		DO.[Policy] = '524641'
		
	END
ELSE
	BEGIN
		SELECT TOP 1 @varSSN = [MemberID]
		FROM DataOutARESC06UnumLifeDisability DO 
		WHERE DO.[mapJobsID] = @intJobsID
		AND DO.[Policy] = '599898'
		AND DO.[ErrorFlag] IS NULL
		AND DO.[ActionFlag] IS NOT NULL
		ORDER BY MemberID ASC
		
		SELECT 	@intRecCount = Count(*)
		FROM	DataOutARESC06UnumLifeDisability DO
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ErrorFlag] IS NULL
				
		UPDATE	DO
		SET		DO.[eEnroll2] = Ltrim(RTrim(Cast(@intRecCount as varchar)))
		FROM	DataOutARESC06UnumLifeDisability DO
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[MemberID] = @varSSN
		AND		DO.[Policy] = '599898'
		
	END	
	




/*************************************************************************
HEADER / TRAILER
*************************************************************************/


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

EXEC sp_br_ChangeDateFormat @intEmployersID, @intJobsID, 'mapFileCreator','FileName', 997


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
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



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

go
dba.stagetodbo
go
