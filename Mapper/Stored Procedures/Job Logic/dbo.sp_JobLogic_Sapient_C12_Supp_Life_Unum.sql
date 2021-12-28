CREATE PROCEDURE stage.sp_JobLogic_Sapient_C12_Supp_Life_Unum
	( 
		@intEmployersID  	as int, 
		@intJobsID    		as int, 
		@intLogLoadID  		as int, 
		@intTestMode  		as int, 
		@intAuditMode  		as int, 
		@intTrackChanges	as int 
	) 

AS

/******************************************************************
Purpose :	This Proc will run Job specific logic for the Proprietary data feed from **Employer** to **Carrier**

Inputs  :   EmployersID
			JobID
			LoadLogID
			TestMode
			AuditMode
			TrackChanges
		
Returns :   None

Authors	:	Thuy Bui		07/28/2006

History:	Gopala			01/07/2008		TD #1532
							Send NULLS for MaritalStatus, Spouse Coverage and Dependent Coverage
							
			Gopala			08/26/2008		TD #3084
							Send Nulls for Signature Date if only salary change.
							Also, Signature Date logic if PayperiodCost or Volume change
							

Notes:		

Sample:

DECLARE	@intEmployersID		int
DECLARE	@intJobsID			int
DECLARE	@intLogLoadID		int
DECLARE	@intTestMode		int
DECLARE	@intAuditMode		int
DECLARE	@intTrackChanges	int

SET 	@intEmployersID		= 18
SET		@intJobsID 			= 924
SET		@intLogLoadID 		= -1
SET		@intTestMode 		= 1
SET		@intAuditMode		= 0
SET		@intTrackChanges	= 0


EXEC 	[dbo].[sp_JobLogic_Sapient_C12_Supp_Life_Unum]	@intEmployersID, 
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

	SET 	@intEmployersID		= 18
	SET		@intJobsID 			= 924
	SET		@intLogLoadID 		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 0
*/


SET NOCOUNT ON

SET @varStoredProc = 'sp_JobLogic_Sapient_C12_Supp_Life_Unum'


/*************************************************************************
CLIENT SPECIFIC TABLES
Move the information to the CLIENT SPECIFIC TABLES
*************************************************************************/
SET @varLogMsg = 'Dynamic Mapping'

EXEC sp_br_DynamicMapping	@intEmployersID, 
							@intJobsID, 
							@intLogLoadID, 
							1


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR


/*************************************************************************
		Additional Mapping (if any)
*************************************************************************/
/***********************************************************
		Set Spouse Information
***********************************************************/
SET @varLogMsg = 'Set Spouse Information'

UPDATE	DO	
SET		[DependentsMapperID]	=	D.[MapperID],
		[SpouseFirstName]		=	D.[FirstName],
		[SpouseGender]			=	D.[eeGenderID],
		[SpouseDOB]				=	D.[DateOfBirth]
FROM	DataOutSapientC12SuppLifeUnum AS DO
		INNER JOIN Dependents50 AS D	ON	D.[mapJobsID]				=	DO.[mapJobsID]
										AND	D.[PersonsID]				=	DO.[PersonsID]
										AND	D.[eeDependentRelationID]	=	2
WHERE	DO.[mapJobsID] = @intJobsID
	
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR


/***********************************************************
		EEMaritalStatus
***********************************************************/
/* TD #1532
SET @varLogMsg = 'EEMaritalStatus Conversion'

UPDATE	DO	
SET		[EEMaritalStatus]		=	
			CASE
				WHEN DO.[EEMaritalStatus] = '1' THEN 'Y'
				ELSE 'N'
			END
FROM	DataOutSapientC12SuppLifeUnum AS DO
WHERE	DO.[mapJobsID] = @intJobsID
	
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
*/

/***********************************************************
		Save Coverage Begin Date for Product 14 Supplemental Life Insurance
***********************************************************/
SET @varLogMsg = 'Save Coverage Begin Date for Product 14 Supplemental Life Insurance'

UPDATE	DO	
SET		[EEBenefitID]					=	PROD.[EmployerKey],
		[EEBenefitPlanCode]				=	PROD.[EmployerKey],
		[EEBenefitEffectiveDate]		=	PC.[CoverageChangeDate],
		[EEBenefitQualifyingDate]		=	
			CASE
				WHEN PC.[eeEventID] 	= 10 THEN PC.[EventDate]
				ELSE NULL
			END,
		[EEBenefitSignatureDate]		=	PC.[AssignmentDate],
		[EEBenefitTermDate]				=	PC.[CoverageEndDate],
		[EEBenefitSelectionAmount]		=	
			CASE
				WHEN OPT.[EmployerKey] = '1' THEN PC.[Volume]
				ELSE NULL
			END,
		[Product14CoverageBeginDate]	=	PC.[CoverageBeginDate],
		[Product14CoverageEndDate]		=	PC.[CoverageEndDate],
		[ProductBAFFCode14]				=	PROD.[EmployerKey],
		[OptionBAFFCode14]				=	OPT.[EmployerKey],
		[eeEventID14]					=	PC.[eeEventID],
		[EventDate14]					=	PC.[EventDate]
FROM	DataOutSapientC12SuppLifeUnum AS DO
		INNER JOIN	Persons50 AS P			ON	P.[mapJobsID]		=	DO.[mapJobsID]
											AND	P.[MapperID]		=	DO.[PersonsMapperID]
		INNER JOIN ConsolidatedPendingPersCoverage50 AS PC	
											ON 	PC.[mapJobsID] 		=	P.[mapJobsID] 
											AND PC.[PersonsID] 		= 	P.[PersonsID]
		INNER JOIN camProducts AS PROD		
											ON  PROD.[ProductsID] 	= 	PC.[ProductsID]
											AND	PROD.[EmployerKey]	=	'14'
		INNER JOIN camOptions AS OPT		
											ON  OPT.[ProductsID] 	= 	PC.[ProductsID]
											AND OPT.[OptionsID] 	= 	PC.[OptionsID]
											AND	OPT.[OptOutFlag]	=	0
WHERE	DO.[mapJobsID] = @intJobsID
	
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR


/***********************************************************
		Save Coverage Begin Date for Product 16 Spouse Life Insurance
***********************************************************/
SET @varLogMsg = 'Save Coverage Begin Date for Product 16 Spouse Life Insurance'

UPDATE	DO	
SET		[SpouseBenefitID]					=	PROD.[EmployerKey],
		[SpouseBenefitPlanCode]				=	PROD.[EmployerKey],
-- TD #1532		[SpouseCoverage]					=	OPT.[EmployerKey],
		[SpouseBenefitEffectiveDate]		=	PC.[CoverageChangeDate],
		[SpouseBenefitQualifyingDate]		=	
			CASE
				WHEN PC.[eeEventID] = 10 THEN PC.[EventDate]
				ELSE NULL
			END,
		[SpouseBenefitSignatureDate]		=	PC.[AssignmentDate],
		[SpouseBenefitTermDate]				=	PC.[CoverageEndDate],
		[SpouseBenefitSelectionAmount]		=	
			CASE
				WHEN OPT.[EmployerKey] = '1' THEN PC.[Volume]
				ELSE NULL
			END,
		[Product16CoverageBeginDate]	=	PC.[CoverageBeginDate],
		[Product16CoverageEndDate]		=	PC.[CoverageEndDate],
		[ProductBAFFCode16]				=	PROD.[EmployerKey],
		[OptionBAFFCode16]				=	OPT.[EmployerKey],
		[eeEventID16]					=	PC.[eeEventID],
		[EventDate16]					=	PC.[EventDate]
FROM	DataOutSapientC12SuppLifeUnum AS DO
		INNER JOIN	Persons50 AS P			ON	P.[mapJobsID]		=	DO.[mapJobsID]
											AND	P.[MapperID]		=	DO.[PersonsMapperID]
		INNER JOIN ConsolidatedPendingPersCoverage50 AS PC	
											ON 	PC.[mapJobsID] 		=	P.[mapJobsID] 
											AND PC.[PersonsID] 		= 	P.[PersonsID]
		INNER JOIN camProducts AS PROD		
											ON  PROD.[ProductsID] 	= 	PC.[ProductsID]
											AND	PROD.[EmployerKey]	=	'16'
		INNER JOIN camOptions AS OPT		
											ON  OPT.[ProductsID] 	= 	PC.[ProductsID]
											AND OPT.[OptionsID] 	= 	PC.[OptionsID]
											AND	OPT.[OptOutFlag]	=	0
WHERE	DO.[mapJobsID] = @intJobsID
	
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR


/***********************************************************
		Save Coverage Begin Date for Product 18 Child Life Insurance
***********************************************************/
SET @varLogMsg = 'Save Coverage Begin Date for Product 18 Child Life Insurance'

UPDATE	DO	
SET		[ChildBenefitID]				=	PROD.[EmployerKey],
		[ChildBenefitPlanCode]			=	PROD.[EmployerKey],
-- TD #1532		[ChildCoverage]					=	OPT.[EmployerKey],
		[ChildBenefitEffectiveDate]		=	PC.[CoverageChangeDate],
		[ChildBenefitQualifyingDate]	=	
			CASE
				WHEN PC.[eeEventID] = 10 THEN PC.[EventDate]
				ELSE NULL
			END,
		[ChildBenefitSignatureDate]		=	PC.[AssignmentDate],
		[ChildBenefitTermDate]			=	PC.[CoverageEndDate],
		[ChildBenefitSelectionAmount]	=	
			CASE
				WHEN OPT.[EmployerKey] = '1' THEN PC.[Volume]
				ELSE NULL
			END,
		[Product18CoverageBeginDate]	=	PC.[CoverageBeginDate],
		[Product18CoverageEndDate]		=	PC.[CoverageEndDate],
		[ProductBAFFCode18]				=	PROD.[EmployerKey],
		[OptionBAFFCode18]				=	OPT.[EmployerKey],
		[eeEventID18]					=	PC.[eeEventID],
		[EventDate18]					=	PC.[EventDate]
FROM	DataOutSapientC12SuppLifeUnum AS DO
		INNER JOIN	Persons50 AS P			ON	P.[mapJobsID]		=	DO.[mapJobsID]
											AND	P.[MapperID]		=	DO.[PersonsMapperID]
		INNER JOIN ConsolidatedPendingPersCoverage50 AS PC	
											ON 	PC.[mapJobsID] 		=	P.[mapJobsID] 
											AND PC.[PersonsID] 		= 	P.[PersonsID]
		INNER JOIN camProducts AS PROD		
											ON  PROD.[ProductsID] 	= 	PC.[ProductsID]
											AND	PROD.[EmployerKey]	=	'18'
		INNER JOIN camOptions AS OPT		
											ON  OPT.[ProductsID] 	= 	PC.[ProductsID]
											AND OPT.[OptionsID] 	= 	PC.[OptionsID]
											AND	OPT.[OptOutFlag]	=	0
WHERE	DO.[mapJobsID] = @intJobsID
	
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR


/***********************************************************
		Effective Date/Effective Date of Change: 
		Set Default Value
***********************************************************/
SET @varLogMsg = 'Set Effective Date Default Value w/ Product 14 CoverageChangeDate'

UPDATE	DO
SET		[EffectiveDate] =	PC14.[CoverageChangeDate]
FROM	DataOutSapientC12SuppLifeUnum AS DO
		INNER JOIN ConsolidatedPendingPersCoverage50 AS PC14	
											ON 	PC14.[mapJobsID] 		=	DO.[mapJobsID] 
											AND PC14.[PersonsID] 		= 	DO.[PersonsID]
		INNER JOIN camProducts AS PROD14	
											ON  PROD14.[ProductsID] 	= 	PC14.[ProductsID]
											AND	PROD14.[EmployerKey]	=	'14'
		INNER JOIN camOptions AS OPT14		
											ON  OPT14.[ProductsID] 		= 	PC14.[ProductsID]
											AND OPT14.[OptionsID] 		= 	PC14.[OptionsID]
											AND	OPT14.[OptOutFlag]		=	0
WHERE	DO.[mapJobsID] 	= 	@intJobsID
AND		DO.[EffectiveDate] IS NULL

	
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR


SET @varLogMsg = 'Set Effective Date Default Value w/ max of Product 14 & Product 16 CoverageChangeDate'

UPDATE	DO
SET		[EffectiveDate] =	dbo.mapMaxDate(CAST(DO.[EffectiveDate] AS datetime), PC16.[CoverageChangeDate])
FROM	DataOutSapientC12SuppLifeUnum AS DO
		INNER JOIN ConsolidatedPendingPersCoverage50 AS PC16	
											ON 	PC16.[mapJobsID] 		=	DO.[mapJobsID] 
											AND PC16.[PersonsID] 		= 	DO.[PersonsID]							
		INNER JOIN camProducts AS PROD16	
											ON  PROD16.[ProductsID] 	= 	PC16.[ProductsID]
											AND	PROD16.[EmployerKey]	=	'16'
		INNER JOIN camOptions AS OPT16		
											ON  OPT16.[ProductsID] 		= 	PC16.[ProductsID]
											AND OPT16.[OptionsID] 		= 	PC16.[OptionsID]
											AND	OPT16.[OptOutFlag]		=	0
WHERE	DO.[mapJobsID] 	= 	@intJobsID
	
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR


SET @varLogMsg = 'Set Effective Date Default Value w/ max of Product 14, 16, & 18 CoverageChangeDate'

UPDATE	DO
SET		[EffectiveDate] =	dbo.mapMaxDate(CAST(DO.[EffectiveDate] AS datetime), PC18.[CoverageChangeDate])
FROM	DataOutSapientC12SuppLifeUnum AS DO
		INNER JOIN ConsolidatedPendingPersCoverage50 AS PC18	
											ON 	PC18.[mapJobsID] 		=	DO.[mapJobsID] 
											AND PC18.[PersonsID] 		= 	DO.[PersonsID]							
		INNER JOIN camProducts AS PROD18	
											ON  PROD18.[ProductsID] 	= 	PC18.[ProductsID]
											AND	PROD18.[EmployerKey]	=	'18'
		INNER JOIN camOptions AS OPT18		
											ON  OPT18.[ProductsID] 		= 	PC18.[ProductsID]
											AND OPT18.[OptionsID] 		= 	PC18.[OptionsID]
											AND	OPT18.[OptOutFlag]		=	0
WHERE	DO.[mapJobsID] 	= 	@intJobsID
	
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR


/***********************************************************
		Effective Date/Effective Date of Change: 
		If Salary1Value <> Salary1Value from last file then populate this field with the date the salary changed.
***********************************************************/
SET @varLogMsg = 'Save Effective when Salary1Value changed'
/*
UPDATE	DO	
SET		[EffectiveDate]		=	Sal.[DataChangeDate]
FROM	DataOutSapientC12SuppLifeUnum AS DO
		INNER JOIN ArchiveDataOutSapientC12SuppLifeUnum AS ADO	ON	ADO.[mapJobsID]		=	DO.[mapJobsID]
																AND	ADO.[MapperID]		=	DO.[MapperID]
																AND	ISNULL(ADO.[Salary1Value], 0)	!=	ISNULL(DO.[Salary1Value], 0)
		INNER JOIN	PersonSalaryValue50 AS Sal					ON	Sal.[mapJobsID]		=	DO.[mapJobsID]
																AND	Sal.[PersonsID]		=	DO.[PersonsID]
WHERE	DO.[mapJobsID] = @intJobsID
	
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
*/

/***********************************************************
		Effective Date/Effective Date of Change: 
		If Salary1Value = Salary1Value from last file then 
		populate this field with the max CoverageChangeDate of the 3 products
***********************************************************/
SET @varLogMsg = 'Set Effective Date If Salary1Value does not change (Product 14)'

UPDATE	DO
SET		[EffectiveDate] =	dbo.mapMaxDate(CAST(DO.[EffectiveDate] AS datetime), PC14.[CoverageChangeDate])
FROM	DataOutSapientC12SuppLifeUnum DO
		INNER JOIN ArchiveDataOutSapientC12SuppLifeUnum AS ADO	ON	ADO.[mapJobsID]			=	DO.[mapJobsID]
																AND	ADO.[MapperID]			=	DO.[MapperID]
																AND	ISNULL(ADO.[Salary1Value], 0)	=	ISNULL(DO.[Salary1Value], 0)
		INNER JOIN ConsolidatedPendingPersCoverage50 AS PC14	ON 	PC14.[mapJobsID] 		=	DO.[mapJobsID] 
																AND PC14.[PersonsID] 		= 	DO.[PersonsID]
		INNER JOIN camProducts AS PROD14						
																ON  PROD14.[ProductsID] 	= 	PC14.[ProductsID]
																AND	PROD14.[EmployerKey]	=	'14'
		INNER JOIN camOptions AS OPT14							
																ON  OPT14.[ProductsID] 		= 	PC14.[ProductsID]
																AND OPT14.[OptionsID] 		= 	PC14.[OptionsID]
																AND	OPT14.[OptOutFlag]		=	0
WHERE	DO.[mapJobsID] 	= 	@intJobsID
	
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR


SET @varLogMsg = 'Set Effective Date If Salary1Value does not change (Product 16)'

UPDATE	DO
SET		[EffectiveDate] =	dbo.mapMaxDate(CAST(DO.[EffectiveDate] AS datetime), PC16.[CoverageChangeDate])
FROM	DataOutSapientC12SuppLifeUnum DO
		INNER JOIN ArchiveDataOutSapientC12SuppLifeUnum AS ADO	ON	ADO.[mapJobsID]			=	DO.[mapJobsID]
																AND	ADO.[MapperID]			=	DO.[MapperID]
																AND	ISNULL(ADO.[Salary1Value], 0)	=	ISNULL(DO.[Salary1Value], 0)
		INNER JOIN ConsolidatedPendingPersCoverage50 AS PC16	ON 	PC16.[mapJobsID] 		=	DO.[mapJobsID] 
																AND PC16.[PersonsID] 		= 	DO.[PersonsID]
		INNER JOIN camProducts AS PROD16						
																ON  PROD16.[ProductsID] 	= 	PC16.[ProductsID]
																AND	PROD16.[EmployerKey]	=	'16'
		INNER JOIN camOptions AS OPT16							
																ON  OPT16.[ProductsID] 		= 	PC16.[ProductsID]
																AND OPT16.[OptionsID] 		= 	PC16.[OptionsID]
																AND	OPT16.[OptOutFlag]		=	0
WHERE	DO.[mapJobsID] 	= 	@intJobsID
	
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR


SET @varLogMsg = 'Set Effective Date If Salary1Value does not change (Product 18)'

UPDATE	DO
SET		[EffectiveDate] =	dbo.mapMaxDate(CAST(DO.[EffectiveDate] AS datetime), PC18.[CoverageChangeDate])
FROM	DataOutSapientC12SuppLifeUnum DO
		INNER JOIN ArchiveDataOutSapientC12SuppLifeUnum AS ADO	ON	ADO.[mapJobsID]			=	DO.[mapJobsID]
																AND	ADO.[MapperID]			=	DO.[MapperID]
																AND	ISNULL(ADO.[Salary1Value], 0)	=	ISNULL(DO.[Salary1Value], 0)
		INNER JOIN ConsolidatedPendingPersCoverage50 AS PC18	ON 	PC18.[mapJobsID] 		=	DO.[mapJobsID] 
																AND PC18.[PersonsID] 		= 	DO.[PersonsID]
		INNER JOIN camProducts AS PROD18						
																ON  PROD18.[ProductsID] 	= 	PC18.[ProductsID]
																AND	PROD18.[EmployerKey]	=	'18'
		INNER JOIN camOptions AS OPT18							
																ON  OPT18.[ProductsID] 		= 	PC18.[ProductsID]
																AND OPT18.[OptionsID] 		= 	PC18.[OptionsID]
																AND	OPT18.[OptOutFlag]		=	0
WHERE	DO.[mapJobsID] 	= 	@intJobsID
	
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR


/***********************************************************
		Set SignatureDate
***********************************************************/
SET @varLogMsg = 'Set SignatureDate Product 14'

UPDATE	DO
SET		[SignatureDate] =	dbo.mapMaxDate(CAST(DO.[SignatureDate] AS datetime), PC14.[AssignmentDate])
FROM	DataOutSapientC12SuppLifeUnum AS DO
		INNER JOIN ConsolidatedPendingPersCoverage50 AS PC14	
											ON 	PC14.[mapJobsID] 		=	DO.[mapJobsID] 
											AND PC14.[PersonsID] 		= 	DO.[PersonsID]
		INNER JOIN camProducts AS PROD14	
											ON  PROD14.[ProductsID] 	= 	PC14.[ProductsID]
											AND	PROD14.[EmployerKey]	=	'14'
		INNER JOIN camOptions AS OPT14		
											ON  OPT14.[ProductsID] 		= 	PC14.[ProductsID]
											AND OPT14.[OptionsID] 		= 	PC14.[OptionsID]
											AND	OPT14.[OptOutFlag]		=	0
WHERE	DO.[mapJobsID] 	= 	@intJobsID
	
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR


SET @varLogMsg = 'Set SignatureDate Product 16'

UPDATE	DO
SET		[SignatureDate] =	dbo.mapMaxDate(CAST(DO.[SignatureDate] AS datetime), PC16.[AssignmentDate])
FROM	DataOutSapientC12SuppLifeUnum DO
		INNER JOIN ConsolidatedPendingPersCoverage50 AS PC16	
											ON 	PC16.[mapJobsID] 		=	DO.[mapJobsID] 
											AND PC16.[PersonsID] 		= 	DO.[PersonsID]							
		INNER JOIN camProducts AS PROD16	
											ON  PROD16.[ProductsID] 	= 	PC16.[ProductsID]
											AND	PROD16.[EmployerKey]	=	'16'
		INNER JOIN camOptions AS OPT16		
											ON  OPT16.[ProductsID] 		= 	PC16.[ProductsID]
											AND OPT16.[OptionsID] 		= 	PC16.[OptionsID]
											AND	OPT16.[OptOutFlag]		=	0
WHERE	DO.[mapJobsID] 	= 	@intJobsID
	
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR


SET @varLogMsg = 'Set SignatureDate Product 18'

UPDATE	DO
SET		[SignatureDate] =	dbo.mapMaxDate(CAST(DO.[SignatureDate] AS datetime), PC18.[AssignmentDate])
FROM	DataOutSapientC12SuppLifeUnum DO
		INNER JOIN ConsolidatedPendingPersCoverage50 AS PC18	
											ON 	PC18.[mapJobsID] 		=	DO.[mapJobsID] 
											AND PC18.[PersonsID] 		= 	DO.[PersonsID]							
		INNER JOIN camProducts AS PROD18	
											ON  PROD18.[ProductsID] 	= 	PC18.[ProductsID]
											AND	PROD18.[EmployerKey]	=	'18'
		INNER JOIN camOptions AS OPT18		
											ON  OPT18.[ProductsID] 		= 	PC18.[ProductsID]
											AND OPT18.[OptionsID] 		= 	PC18.[OptionsID]
											AND	OPT18.[OptOutFlag]		=	0
WHERE	DO.[mapJobsID] 	= 	@intJobsID
	
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR


/***********************************************************
		Set EEBenefitSignatureDate, SpouseBenefitSignatureDate, ChildBenefitSignatureDate
***********************************************************/
SET @varLogMsg = 'Set EEBenefitSignatureDate'

UPDATE	DO
SET		[EEBenefitSignatureDate] 	=	
			CASE
				WHEN 	ISNULL([EEBenefitSignatureDate], '') 		= 	ISNULL([SpouseBenefitSignatureDate], '') 	AND
						ISNULL([SpouseBenefitSignatureDate], '') 	= 	ISNULL([ChildBenefitSignatureDate], '')			THEN NULL
				ELSE	DO.[EEBenefitSignatureDate]
			END,
		[SpouseBenefitSignatureDate] 	=	
			CASE
				WHEN 	ISNULL([EEBenefitSignatureDate], '') 		= 	ISNULL([SpouseBenefitSignatureDate], '') 	AND
						ISNULL([SpouseBenefitSignatureDate], '') 	= 	ISNULL([ChildBenefitSignatureDate], '')			THEN NULL
				ELSE	DO.[SpouseBenefitSignatureDate]
			END,
		[ChildBenefitSignatureDate] 	=	
			CASE
				WHEN 	ISNULL(DO.[EEBenefitSignatureDate], '') 		= 	ISNULL(DO.[SpouseBenefitSignatureDate], '') 	AND
						ISNULL(DO.[SpouseBenefitSignatureDate], '') 	= 	ISNULL(DO.[ChildBenefitSignatureDate], '')			THEN NULL
				ELSE	DO.[ChildBenefitSignatureDate]
			END
FROM	DataOutSapientC12SuppLifeUnum AS DO
WHERE	DO.[mapJobsID] 	= 	@intJobsID
	
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR


/***********************************************************
		Set SpouseCoverage
***********************************************************/
/* TD #1532
SET @varLogMsg = 'Set SpouseCoverage'

UPDATE	DO
SET		[SpouseCoverage] 	=	
			CASE
				WHEN 	ISNULL(DO.[OptionBAFFCode16], '') 	= 	'1' THEN 'Y'
				ELSE	'N'
			END
FROM	DataOutSapientC12SuppLifeUnum AS DO
WHERE	DO.[mapJobsID] 	= 	@intJobsID
	
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
*/

/***********************************************************
		Set ChildCoverage
***********************************************************/
/* TD #1532
SET @varLogMsg = 'Set ChildCoverage'

UPDATE	DO
SET		[ChildCoverage] 	=	
			CASE
				WHEN 	ISNULL(DO.[OptionBAFFCode18], '') 	IN ('1', '2', '3', '4', '5') THEN 'Y'
				ELSE	'N'
			END
FROM	DataOutSapientC12SuppLifeUnum AS DO
WHERE	DO.[mapJobsID] 	= 	@intJobsID
	
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
*/

/*************************************************************************
CONVERSION
*************************************************************************/
SET @varLogMsg = 'Conversions'

EXEC sp_Conversion_ForJobTables	@intEmployersID, 
								@intJobsID

							
IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR


/*************************************************************************
BUSINESS RULE
*************************************************************************/
SET @varLogMsg = 'Business Rules'

EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSapientC12SuppLifeUnum', 'DOH',						101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSapientC12SuppLifeUnum', 'TermDate',					101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSapientC12SuppLifeUnum', 'DOB',						101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSapientC12SuppLifeUnum', 'SpouseDOB',					101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSapientC12SuppLifeUnum', 'SignatureDate',				101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSapientC12SuppLifeUnum', 'EffectiveDate',				101

EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSapientC12SuppLifeUnum', 'EEBenefitEffectiveDate',		101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSapientC12SuppLifeUnum', 'EEBenefitQualifyingDate',	101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSapientC12SuppLifeUnum', 'EEBenefitSignatureDate',		101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSapientC12SuppLifeUnum', 'EEBenefitTermDate',			101

EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSapientC12SuppLifeUnum', 'SpouseBenefitEffectiveDate',		101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSapientC12SuppLifeUnum', 'SpouseBenefitQualifyingDate',	101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSapientC12SuppLifeUnum', 'SpouseBenefitSignatureDate',		101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSapientC12SuppLifeUnum', 'SpouseBenefitTermDate',			101

EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSapientC12SuppLifeUnum', 'ChildBenefitEffectiveDate',		101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSapientC12SuppLifeUnum', 'ChildBenefitQualifyingDate',	101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSapientC12SuppLifeUnum', 'ChildBenefitSignatureDate',		101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSapientC12SuppLifeUnum', 'ChildBenefitTermDate',			101

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR


/***********************************************************
UPDATE THE TERMINATION RECORDS
***********************************************************/
IF @intTrackChanges = 1 
	BEGIN
		/*********************************************
				Flag the New Records with a N
		*********************************************/
		SET @varLogMsg = 'sp_Change_Mark_New_Records'
		
		EXEC sp_Change_Mark_New_Records		@intEmployersID, 
											@intJobsID, 
											@vcAdditionalClause	= '',
											@intAddBackTerm		= 1,
											@intAddBackChange	= 0

											
		IF @@ERROR != 0 
			BEGIN
				SET @intError = 10
				GOTO ERRORHANDLER
			END

		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR


		/*********************************************
			For Employee Termination update TermDate with Persons TerminationDate
		*********************************************/	
		SET @varLogMsg = 'For Employee Termination update TermDate with Persons TerminationDate'
		
		UPDATE	DO
		SET		[TermDate]	=	P.[TerminationDate]
		FROM	DataOutSapientC12SuppLifeUnum DO
				INNER JOIN	Persons50 AS P	ON	P.[mapJobsID]			=	DO.[mapJobsID]
											AND	P.[MapperID]			=	DO.[MapperID]
											AND	P.[eePersonStatusID]	=  1
		WHERE	DO.[mapJobsID]	=	@intJobsID
		AND		DO.[ActionFlag] = 'T'
		AND		DO.[TermDate] IS NULL

		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
		
			
		/***********************************************************
			Save Coverage End Date for Product 14 Termed records
		***********************************************************/
		SET @varLogMsg = 'Save Coverage End Date for Product 14 Termed records'
		
		UPDATE	DO	
		SET		[Product14CoverageEndDate]	=	PC.[CoverageEndDate]
		FROM	DataOutSapientC12SuppLifeUnum	DO
				INNER JOIN	Persons50 AS P			ON		P.[mapJobsID]	=	DO.[mapJobsID]
													AND		P.[MapperID]	=	DO.[MapperID]
				INNER JOIN PersonCoverage50 AS PC	ON 		PC.[mapJobsID] 		=	P.[mapJobsID] 
													AND 	PC.[PersonsID] 		= 	P.[PersonsID]
				INNER JOIN camProducts AS PROD		
													ON   	PROD.[ProductsID] 	= 	PC.[ProductsID]
													AND		PROD.[EmployerKey]	=	'14'
				INNER JOIN camOptions AS OPT		
													ON	 	OPT.[ProductsID] 	= 	PC.[ProductsID]
													AND 	OPT.[OptionsID] 	= 	PC.[OptionsID]							
													AND		OPT.[EmployerKey]	=	'1'
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ActionFlag] = 'T'

		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR


		/***********************************************************
			Save Coverage End Date for Product 16 Termed records
		***********************************************************/
		SET @varLogMsg = 'Save Coverage End Date for Product 16 Termed records'
		
		UPDATE	DO	
		SET		[Product16CoverageEndDate]	=	PC.[CoverageEndDate]
		FROM	DataOutSapientC12SuppLifeUnum	DO
				INNER JOIN	Persons50 AS P			ON		P.[mapJobsID]	=	DO.[mapJobsID]
													AND		P.[MapperID]	=	DO.[MapperID]
				INNER JOIN PersonCoverage50 AS PC	ON 		PC.[mapJobsID] 		=	P.[mapJobsID] 
													AND 	PC.[PersonsID] 		= 	P.[PersonsID]
				INNER JOIN camProducts AS PROD		
													ON	 	PROD.[ProductsID] 	= 	PC.[ProductsID]
													AND		PROD.[EmployerKey]	=	'16'
				INNER JOIN camOptions AS OPT		
													ON	 	OPT.[ProductsID] 	= 	PC.[ProductsID]
													AND 	OPT.[OptionsID] 	= 	PC.[OptionsID]							
													AND		OPT.[EmployerKey]	=	'1'
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ActionFlag] = 'T'

		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR


		/***********************************************************
			Save Coverage End Date for Product 18 Termed records
		***********************************************************/
		SET @varLogMsg = 'Save Coverage End Date for Product 18 Termed records'
		
		UPDATE	DO	
		SET		[Product18CoverageEndDate]	=	PC.[CoverageEndDate]
		FROM	DataOutSapientC12SuppLifeUnum	DO
				INNER JOIN	Persons50 AS P			ON		P.[mapJobsID]	=	DO.[mapJobsID]
													AND		P.[MapperID]	=	DO.[MapperID]
				INNER JOIN PersonCoverage50 AS PC	ON 		PC.[mapJobsID] 		=	P.[mapJobsID] 
													AND 	PC.[PersonsID] 		= 	P.[PersonsID]
				INNER JOIN camProducts AS PROD		
													ON 		PROD.[ProductsID] 	= 	PC.[ProductsID]
													AND		PROD.[EmployerKey]	=	'18'
				INNER JOIN camOptions AS OPT		
													ON	 	OPT.[ProductsID] 	= 	PC.[ProductsID]
													AND 	OPT.[OptionsID] 	= 	PC.[OptionsID]							
													AND		OPT.[EmployerKey]	=	'1'
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ActionFlag] = 'T'

		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR


		/***********************************************************
			Save Coverage End Date for Product 14 opt out records
		***********************************************************/
		SET @varLogMsg = 'Save Coverage End Date for Product 14 opt out records'
		
		UPDATE	DO	
		SET		[Product14CoverageEndDate]	=	ISNULL(PC.[CoverageEndDate], DATEADD(d, -1, PC.[CoverageBeginDate]))
		FROM	DataOutSapientC12SuppLifeUnum	DO
				INNER JOIN	Persons50 AS P			ON		P.[mapJobsID]	=	DO.[mapJobsID]
													AND		P.[MapperID]	=	DO.[MapperID]
				INNER JOIN PersonCoverage50 AS PC	ON 		PC.[mapJobsID] 		=	P.[mapJobsID] 
													AND 	PC.[PersonsID] 		= 	P.[PersonsID]
				INNER JOIN camProducts AS PROD		
													ON	 	PROD.[ProductsID] 	= 	PC.[ProductsID]
													AND		PROD.[EmployerKey]	=	'14'
				INNER JOIN camOptions AS OPT		
													ON	 	OPT.[ProductsID] 	= 	PC.[ProductsID]
													AND 	OPT.[OptionsID] 	= 	PC.[OptionsID]							
													AND		OPT.[OptOutFlag]	=	1
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[OptionBAFFCode14] = '1'

		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR


		/***********************************************************
			Save Coverage End Date for Product 16 opt out records
		***********************************************************/
		SET @varLogMsg = 'Save Coverage End Date for Product 16 opt out records'
		
		UPDATE	DO	
		SET		[Product16CoverageEndDate]	=	ISNULL(PC.[CoverageEndDate], DATEADD(d, -1, PC.[CoverageBeginDate]))
		FROM	DataOutSapientC12SuppLifeUnum	DO
				INNER JOIN	Persons50 AS P			ON		P.[mapJobsID]	=	DO.[mapJobsID]
													AND		P.[MapperID]	=	DO.[MapperID]
				INNER JOIN PersonCoverage50 AS PC	ON 		PC.[mapJobsID] 		=	P.[mapJobsID] 
													AND 	PC.[PersonsID] 		= 	P.[PersonsID]
				INNER JOIN camProducts AS PROD		
													ON		PROD.[ProductsID] 	= 	PC.[ProductsID]
													AND		PROD.[EmployerKey]	=	'16'
				INNER JOIN camOptions AS OPT		
													ON	 	OPT.[ProductsID] 	= 	PC.[ProductsID]
													AND 	OPT.[OptionsID] 	= 	PC.[OptionsID]							
													AND		OPT.[OptOutFlag]	=	1
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[OptionBAFFCode16] = '1'

		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR


		/***********************************************************
			Save Coverage End Date for Product 18 opt out records
		***********************************************************/
		SET @varLogMsg = 'Save Coverage End Date for Product 18 opt out records'
		
		UPDATE	DO	
		SET		[Product18CoverageEndDate]	=	ISNULL(PC.[CoverageEndDate], DATEADD(d, -1, PC.[CoverageBeginDate]))
		FROM	DataOutSapientC12SuppLifeUnum	DO
				INNER JOIN	Persons50 AS P			ON		P.[mapJobsID]	=	DO.[mapJobsID]
													AND		P.[MapperID]	=	DO.[MapperID]
				INNER JOIN PersonCoverage50 AS PC	ON 		PC.[mapJobsID] 		=	P.[mapJobsID] 
													AND 	PC.[PersonsID] 		= 	P.[PersonsID]
				INNER JOIN camProducts AS PROD		
													ON	 	PROD.[ProductsID] 	= 	PC.[ProductsID]
													AND		PROD.[EmployerKey]	=	'18'
				INNER JOIN camOptions AS OPT		
													ON	 	OPT.[ProductsID] 	= 	PC.[ProductsID]
													AND 	OPT.[OptionsID] 	= 	PC.[OptionsID]							
													AND		OPT.[OptOutFlag]	=	1
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[OptionBAFFCode18] = '1'

		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR


		/*********************************************
			Clear Product Specific Fields for Terminated records added back
			Track changes will be done on those fields seperately.
		*********************************************/
		SET @varLogMsg = 'Clear Product Specific Fields for Terminated records added back'
		
		UPDATE	DO
		SET		[EEBenefitID]					=	NULL,
				[EEBenefitPlanCode]				=	NULL,
				[EEBenefitEffectiveDate] 		=	NULL,
				[EEBenefitQualifyingDate]		=	NULL,
				[EEBenefitSignatureDate]		=	NULL,
				[EEBenefitTermDate]				=	NULL,
				[EEBenefitSelectionAmount]		=	NULL,
				[SpouseBenefitID]				=	NULL,
				[SpouseBenefitPlanCode]			=	NULL,
				[SpouseBenefitEffectiveDate] 	=	NULL,
				[SpouseBenefitQualifyingDate]	=	NULL,
				[SpouseBenefitSignatureDate]	=	NULL,
				[SpouseBenefitTermDate]			=	NULL,
				[SpouseBenefitSelectionAmount]	=	NULL,
				[ChildBenefitID]				=	NULL,
				[ChildBenefitPlanCode]			=	NULL,
				[ChildBenefitEffectiveDate] 	=	NULL,
				[ChildBenefitQualifyingDate]	=	NULL,
				[ChildBenefitSignatureDate]		=	NULL,
				[ChildBenefitTermDate]			=	NULL,
				[ChildBenefitSelectionAmount]	=	NULL
		FROM	DataOutSapientC12SuppLifeUnum	DO
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		ISNULL(DO.[ActionFlag], '') = 'T'


		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
			

		/*********************************************
			Mark Product Specific Action Flags
		*********************************************/
		SET @varLogMsg = 'Mark Product Specific Action Flags'
		
		-- Product 14  Supplemental Life
		EXEC sp_Change_Mark_New_Records_Per_Product @intEmployersID, 
													@intJobsID, 
													@varActionFlagFieldName = 'ActionFlag14',		-- ActionFlag field Name
													@intCompareChangesFlag 	= 14,					-- CompareChanges 
													@intFileFormatsID		= 665,					-- mapFileFormatsID 
													@intTablesID			= 652,					-- mapTablesID	
													@intAddBackTerm			= 1

		-- Product 16  Spouse Life
		EXEC sp_Change_Mark_New_Records_Per_Product @intEmployersID, 
													@intJobsID, 
													@varActionFlagFieldName = 'ActionFlag16',		-- ActionFlag field Name
													@intCompareChangesFlag 	= 16,					-- CompareChanges 
													@intFileFormatsID		= 665,					-- mapFileFormatsID 
													@intTablesID			= 652,					-- mapTablesID	
													@intAddBackTerm			= 1							
													
		-- Product 18  Child Life
		EXEC sp_Change_Mark_New_Records_Per_Product @intEmployersID, 
													@intJobsID, 
													@varActionFlagFieldName = 'ActionFlag18',		-- ActionFlag field Name
													@intCompareChangesFlag 	= 18,					-- CompareChanges 
													@intFileFormatsID		= 665,					-- mapFileFormatsID 
													@intTablesID			= 652,					-- mapTablesID	
													@intAddBackTerm			= 1							
													
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR


		/*********************************************
			Mark Additional Information if Salary1Value
			Changes. TD #3084
		*********************************************/
		SET @varLogMsg = 'Mark Salary1Value Action Flags'

		EXEC sp_Change_Mark_New_Records_Per_Product @intEmployersID, 
													@intJobsID, 
													@varActionFlagFieldName = 'AdditionalInformation',		-- ActionFlag field Name
													@intCompareChangesFlag 	= 5,					-- CompareChanges 
													@intFileFormatsID		= 665,					-- mapFileFormatsID 
													@intTablesID			= 652,					-- mapTablesID	
													@intAddBackTerm			= 0

		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

		/**********************************************************************************************	
				Set Coverage End Date for termed records
		**********************************************************************************************/
		SET @varLogMsg = 'Set Coverage End Date for termed records'
		
		DECLARE	@varValue	varchar(255)
		SET		@varValue = CAST(GETDATE() as varchar)

		EXEC sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
									@intJobsID 				= @intJobsID,
									@varTableName			= 'DataOutSapientC12SuppLifeUnum',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'Product14CoverageEndDate',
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
									@varTableName			= 'DataOutSapientC12SuppLifeUnum',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'Product16CoverageEndDate',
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
									@varTableName			= 'DataOutSapientC12SuppLifeUnum',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'Product18CoverageEndDate',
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


		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR


		/**********************************************************************************************	
				Update Records added back from Archive to have most recent Demographic
				data and class
		**********************************************************************************************/
		SET @varLogMsg = 'Update Records added back from Archive to have most recent Demographic Data'
		
		UPDATE	DO
		SET		FirstName		=	P.[FirstName],
				MiddleName		=	P.[MiddleName],
				LastName		=	P.[LastName],
				DOB				=	P.[DateOfBirth],
				Suffix			=	P.[NameSuffix],
				DOH				=	P.[AdjustedHireDate],
				Salary			=	PSV.[Salary1Value],
				Salary1Value	=	PSV.[Salary1Value]
		FROM	DataOutSapientC12SuppLifeUnum AS DO
				INNER JOIN Persons50 AS P				ON	P.[mapJobsID]		=	DO.[mapJobsID]
														AND	P.[MapperID]		=	DO.[MapperID]
				INNER JOIN PersonSalaryValue50 AS PSV	ON	PSV.[mapJobsID]		=	DO.[mapJobsID]
														AND	PSV.[PersonsID]		=	DO.[PersonsID]
		WHERE		DO.[mapJobsID]	=	@intJobsID
		AND		ISNULL(DO.[ActionFlag], '') = 'T'
			
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
			

		/**********************************************************************************************	
				Spouse Records added back
		**********************************************************************************************/
		UPDATE	DO
		SET		[SpouseFirstName]	=	D.[FirstName],
				[SpouseGender]		=	D.[eeGenderID],
				[SpouseDOB]			=	D.[DateOfBirth]	
		FROM	DataOutSapientC12SuppLifeUnum AS DO
				INNER JOIN	Dependents50 as D	ON	D.[mapJobsID]	=	DO.[mapJobsID]
												AND	D.[PersonsID]	=	DO.[PersonsID]
												AND	D.[MapperID]	=	DO.[DependentsMapperID]
		WHERE	DO.[mapJobsID]	=	@intJobsID
		AND		ISNULL(DO.[ActionFlag], '')	=	'T'
		
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Spouse Records added back', 1, -1, @@ERROR
		
			
		/*************************************************************************
			CONVERSION -- For Spouse Gender.
		*************************************************************************/
		EXEC sp_Conversion_ForJobTables	@intEmployersID, 
										@intJobsID
										

		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'CONVERSION -- For Spouse Gender', 1, -1, @@ERROR
		
			
		/***********************************************************
			Populate the TermDate if all active coverages are termed
		***********************************************************/
		SET @varLogMsg = 'Populate the TermDate if all active coverages are termed'
		
		DECLARE @varEffectiveDateFieldNames 	as varchar(2000)
		DECLARE @varCoverageEndDateFieldNames 	as varchar(2000)

		SET		@varEffectiveDateFieldNames 	= 'Product14CoverageBeginDate,Product16CoverageBeginDate,Product18CoverageBeginDate'
		SET		@varCoverageEndDateFieldNames 	= 'Product14CoverageEndDate,Product16CoverageEndDate,Product18CoverageEndDate'

		EXEC	sp_br_UpdateMultipleProductTerminations		@intEmployersID,
															@intJobsID,
															'DataOutSapientC12SuppLifeUnum',		-- DataOut Table Name
															'TermDate',								-- Term Date Field Name
															3,										-- # of Products
															@varEffectiveDateFieldNames,			-- String array of each Field name which indicates active coverage (i.e is not null)
															@varCoverageEndDateFieldNames			-- String array of each field name of the coverage end date
		
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
		

		/**********************************************************************************************	
					Employee Terminated due to Class change
		**********************************************************************************************/
		SET @varLogMsg = 'Term Reason - Class change'
		
		UPDATE	DO
		SET		[TermReason]	=	'CT'
		FROM	DataOutSapientC12SuppLifeUnum AS DO
				INNER JOIN ArchiveDataOutSapientC12SuppLifeUnum AS ADO	ON	ADO.[mapJobsID]	=	DO.[mapJobsID]
																		AND	ADO.[MapperID]	=	DO.[MapperID]
																		AND	ADO.[eeClassID]	IN	(1, 2, 4, 5, 6)
		WHERE	DO.[mapJobsID]	=	@intJobsID
		AND		DO.[TermDate] IS NOT NULL
		AND		DO.[eeClassID] = 3
		
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
		

		/**********************************************************************************************	
					Employee Terminated base on eePersonStatusID
		**********************************************************************************************/
		SET @varLogMsg = 'Term Reason - eePersonStatusID'
		
		UPDATE	DO
		SET		[TermReason]	=	
					CASE
						WHEN DO.[eePersonStatusID]		= 	1 						THEN 'TE'
						WHEN DO.[eePersonStatusID]		= 	2 						THEN 'DT'
						WHEN DO.[eePersonStatusID]		= 	3 						THEN 'RT'
						WHEN DO.[eePersonStatusID]		IN (4, 5, 10, 18, 19, 20) 	THEN 'LO'
						WHEN DO.[eePersonStatusID]		= 	17 						THEN 'DS'
						ELSE DO.[TermReason]
					END
		FROM	DataOutSapientC12SuppLifeUnum DO
				INNER JOIN ArchiveDataOutSapientC12SuppLifeUnum AS ADO	ON	ADO.[mapJobsID]	=	DO.[mapJobsID]
																		AND	ADO.[MapperID]	=	DO.[MapperID]
																		AND	ADO.[eeClassID]	=	DO.[eeClassID]
		WHERE	DO.[mapJobsID]	=	@intJobsID
		AND		DO.[TermDate] IS NOT NULL
		
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
		

		/**********************************************************************************************	
					Employee Terminated base on eePersonStatusID - DC
		**********************************************************************************************/
		SET @varLogMsg = 'Term Reason - eePersonStatusID'
		
		UPDATE	DO
		SET		[TermReason]	=	'DC'
		FROM	DataOutSapientC12SuppLifeUnum DO
		WHERE	DO.[mapJobsID]	=	@intJobsID
		AND		DO.[TermDate] IS NOT NULL
		AND		DO.[TermReason] IS NULL
		
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
		

		/**********************************************************************************************	
					Set ActionFlag for term records
		**********************************************************************************************/
		SET @varLogMsg = 'Term Reason - eePersonStatusID'
		
		UPDATE	DO
		SET		[ActionFlag]	=	'T'
		FROM	DataOutSapientC12SuppLifeUnum DO
		WHERE	DO.[mapJobsID]	=	@intJobsID
		AND		DO.[TermDate] IS NOT NULL
		AND		DO.[ActionFlag] IS NULL
		
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
		

		/***********************************************************
				Set SignatureDate TD #3084 (also set ActionFlag 
				so that it will be selected in the file creator)
		***********************************************************/

		SET @varLogMsg = 'Set SignatureDate - Salary Change'

		UPDATE	DO
		SET		[SignatureDate] =	NULL,
				[ActionFlag]	=	'C'
		FROM	DataOutSapientC12SuppLifeUnum AS DO
				INNER JOIN ArchiveDataOutSapientC12SuppLifeUnum AS ADO	ON	ADO.[mapJobsID]		=	DO.[mapJobsID]
													AND	ADO.[MapperID]		=	DO.[MapperID]
		WHERE	DO.[mapJobsID] 	= 	@intJobsID
		AND		DO.[ActionFlag]	IS NULL
		AND		DO.[AdditionalInformation]	= 'C'

		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

		SET @varLogMsg = 'Set SignatureDate Product 14' -- Set if New OR Volume change

		UPDATE	DO
		SET		[SignatureDate] =	dbo.mapMaxDate(CAST(DO.[SignatureDate] AS datetime), PC14.[AssignmentDate])
		FROM	DataOutSapientC12SuppLifeUnum AS DO
				INNER JOIN ConsolidatedPendingPersCoverage50 AS PC14	
													ON 	PC14.[mapJobsID] 		=	DO.[mapJobsID] 
													AND PC14.[PersonsID] 		= 	DO.[PersonsID]
				INNER JOIN camProducts AS PROD14	
													ON	PROD14.[ProductsID] 	= 	PC14.[ProductsID]
													AND	PROD14.[EmployerKey]	=	'14'
				INNER JOIN camOptions AS OPT14		
													ON  OPT14.[ProductsID] 		= 	PC14.[ProductsID]
													AND OPT14.[OptionsID] 		= 	PC14.[OptionsID]
													AND	OPT14.[OptOutFlag]		=	0
				LEFT JOIN ArchiveDataOutSapientC12SuppLifeUnum AS ADO	ON	ADO.[mapJobsID]		=	DO.[mapJobsID]
													AND	ADO.[MapperID]		=	DO.[MapperID]
													AND	ISNULL(ADO.[Salary1Value], 0)	!=	ISNULL(DO.[Salary1Value], 0)
		WHERE	DO.[mapJobsID] 	= 	@intJobsID
		AND		DO.[SignatureDate] IS NOT NULL
		AND		(
					DO.[ActionFlag] = 'N' 
				OR 	(
						(DO.[ActionFlag] = 'C') AND
						(ISNULL(DO.[EEBenefitSelectionAmount],0) !=  ISNULL(ADO.[EEBenefitSelectionAmount],0))
					
					)
				
				)

		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR


		SET @varLogMsg = 'Set SignatureDate Product 16' -- Set if New OR Volume change

		UPDATE	DO
		SET		[SignatureDate] =	dbo.mapMaxDate(CAST(DO.[SignatureDate] AS datetime), PC16.[AssignmentDate])
		FROM	DataOutSapientC12SuppLifeUnum DO
				INNER JOIN ConsolidatedPendingPersCoverage50 AS PC16	
													ON 	PC16.[mapJobsID] 		=	DO.[mapJobsID] 
													AND PC16.[PersonsID] 		= 	DO.[PersonsID]							
				INNER JOIN camProducts AS PROD16	
													ON  PROD16.[ProductsID] 	= 	PC16.[ProductsID]
													AND	PROD16.[EmployerKey]	=	'16'
				INNER JOIN camOptions AS OPT16		
													ON  OPT16.[ProductsID] 		= 	PC16.[ProductsID]
													AND OPT16.[OptionsID] 		= 	PC16.[OptionsID]
													AND	OPT16.[OptOutFlag]		=	0
				LEFT JOIN ArchiveDataOutSapientC12SuppLifeUnum AS ADO	ON	ADO.[mapJobsID]		=	DO.[mapJobsID]
													AND	ADO.[MapperID]		=	DO.[MapperID]
													AND	ISNULL(ADO.[Salary1Value], 0)	!=	ISNULL(DO.[Salary1Value], 0)
		WHERE	DO.[mapJobsID] 	= 	@intJobsID
		AND		DO.[SignatureDate] IS NOT NULL
		AND		(
					DO.[ActionFlag] = 'N' 
				OR 	(
						(DO.[ActionFlag] = 'C') AND
						(ISNULL(DO.[EEBenefitSelectionAmount],0) !=  ISNULL(ADO.[EEBenefitSelectionAmount],0))
					
					)
				
				)

		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR


		SET @varLogMsg = 'Set SignatureDate Product 18' -- Set if New OR Volume change

		UPDATE	DO
		SET		[SignatureDate] =	dbo.mapMaxDate(CAST(DO.[SignatureDate] AS datetime), PC18.[AssignmentDate])
		FROM	DataOutSapientC12SuppLifeUnum DO
				INNER JOIN ConsolidatedPendingPersCoverage50 AS PC18	
													ON 	PC18.[mapJobsID] 		=	DO.[mapJobsID] 
													AND PC18.[PersonsID] 		= 	DO.[PersonsID]							
				INNER JOIN camProducts AS PROD18	
													ON  PROD18.[ProductsID] 	= 	PC18.[ProductsID]
													AND	PROD18.[EmployerKey]	=	'18'
				INNER JOIN camOptions AS OPT18		
													ON  OPT18.[ProductsID] 		= 	PC18.[ProductsID]
													AND OPT18.[OptionsID] 		= 	PC18.[OptionsID]
													AND	OPT18.[OptOutFlag]		=	0
				LEFT JOIN ArchiveDataOutSapientC12SuppLifeUnum AS ADO	ON	ADO.[mapJobsID]		=	DO.[mapJobsID]
													AND	ADO.[MapperID]		=	DO.[MapperID]
													AND	ISNULL(ADO.[Salary1Value], 0)	!=	ISNULL(DO.[Salary1Value], 0)
		WHERE	DO.[mapJobsID] 	= 	@intJobsID
		AND		DO.[SignatureDate] IS NOT NULL
		AND		(
					DO.[ActionFlag] = 'N' 
				OR 	(
						(DO.[ActionFlag] = 'C') AND
						(ISNULL(DO.[EEBenefitSelectionAmount],0) !=  ISNULL(ADO.[EEBenefitSelectionAmount],0))
					
					)
				
				)

		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR


		/**********************************************************************************************	
				Do not send "New" terms
		**********************************************************************************************/
		SET @varLogMsg = 'Do not send New Terms'
		
		UPDATE	DO
		SET		[ErrorFlag] = 1
		FROM	DataOutSapientC12SuppLifeUnum DO
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		ISNULL(DO.[ActionFlag], '') = 'N'
		AND		(
					(DO.[TermDate] IS NOT NULL) OR
					(
						ISNULL(DO.[OptionBAFFCode14], '') = '99'	AND
						ISNULL(DO.[OptionBAFFCode16], '') = '99'	AND
						ISNULL(DO.[OptionBAFFCode18], '') = '99'	
					) OR
					(
						DO.[Product14CoverageEndDate] IS NOT NULL	AND
						DO.[Product14CoverageEndDate] IS NOT NULL	AND
						DO.[Product14CoverageEndDate] IS NOT NULL	
					) 
				)
		
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
		
			
		/**********************************************************************************************	
				Do not send term
		**********************************************************************************************/
		SET @varLogMsg = 'Send Terms Once'
		
		UPDATE	DO
		SET		[ErrorFlag] = 98
		FROM	DataOutSapientC12SuppLifeUnum AS DO
				INNER JOIN ArchiveDataOutSapientC12SuppLifeUnum AS ADO
					ON 	ADO.[mapJobsID] 	= 	DO.[mapJobsID]
					AND	ADO.[MapperID] 		= 	DO.[MapperID]
					AND	DATEDIFF(d, CAST(DO.[TermDate] AS datetime), CAST(ADO.[TermDate] AS datetime)) = 0
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ErrorFlag] IS NULL
		AND		DO.[TermDate] IS NOT NULL

		
		IF @@ERROR != 0 
		BEGIN
			SET		@intError = 10
			GOTO 	ERRORHANDLER
		END

		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
	END
	

/*************************************************************************
BUSINESS RULE
*************************************************************************/
SET @varLogMsg = 'Business Rules'

EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSapientC12SuppLifeUnum', 'DOH',						101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSapientC12SuppLifeUnum', 'TermDate',					101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSapientC12SuppLifeUnum', 'DOB',						101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSapientC12SuppLifeUnum', 'SpouseDOB',					101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSapientC12SuppLifeUnum', 'SignatureDate',				101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSapientC12SuppLifeUnum', 'EffectiveDate',				101

EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSapientC12SuppLifeUnum', 'EEBenefitEffectiveDate',		101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSapientC12SuppLifeUnum', 'EEBenefitQualifyingDate',	101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSapientC12SuppLifeUnum', 'EEBenefitSignatureDate',		101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSapientC12SuppLifeUnum', 'EEBenefitTermDate',			101

EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSapientC12SuppLifeUnum', 'SpouseBenefitEffectiveDate',		101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSapientC12SuppLifeUnum', 'SpouseBenefitQualifyingDate',	101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSapientC12SuppLifeUnum', 'SpouseBenefitSignatureDate',		101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSapientC12SuppLifeUnum', 'SpouseBenefitTermDate',			101

EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSapientC12SuppLifeUnum', 'ChildBenefitEffectiveDate',		101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSapientC12SuppLifeUnum', 'ChildBenefitQualifyingDate',	101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSapientC12SuppLifeUnum', 'ChildBenefitSignatureDate',		101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSapientC12SuppLifeUnum', 'ChildBenefitTermDate',			101

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR


/**********************************************************************************************	
		Mark record as changed if termdate changed
**********************************************************************************************/
SET @varLogMsg = 'Mark record as changed if termdate changed'

UPDATE	DO
SET		[ActionFlag] = 'C'
FROM	DataOutSapientC12SuppLifeUnum DO
		INNER JOIN ArchiveDataOutSapientC12SuppLifeUnum AS ADO	ON	ADO.[mapJobsID]	=	DO.[mapJobsID]
																AND	ADO.[MapperID]	=	DO.[MapperID]
																AND	ISNULL(ADO.[TermDate], '') != ISNULL(ADO.[TermDate], '')
WHERE	DO.[mapJobsID]	=	@intJobsID
AND		DO.[ActionFlag] IS NULL


EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		

IF @@ERROR != 0 
BEGIN
	SET		@intError = 10
	GOTO 	ERRORHANDLER
END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1


/*************************************************************************
	Populate eEnroll2 on 1st record only
*************************************************************************/
SET @varLogMsg = 'Clear eEnroll2 field'

UPDATE	DO
SET		[eEnroll2] = NULL
FROM 	DataOutSapientC12SuppLifeUnum DO
WHERE	DO.[mapJobsID] = @intJobsID

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR


DECLARE @intRecordCount int
DECLARE @intTopRecordID int

SELECT	@intRecordCount = Count(*)
FROM	DataOutSapientC12SuppLifeUnum DO
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ErrorFlag] IS NULL
AND		DO.[ActionFlag] IS NOT NULL

SELECT	top 1 @intTopRecordID = RecordID
FROM	DataOutSapientC12SuppLifeUnum DO
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ErrorFlag] IS NULL
AND		DO.[ActionFlag] IS NOT NULL
ORDER BY
		DO.[MemberID]	ASC
	
SET @varLogMsg = 'Update eEnroll2 field for 1st record only'


UPDATE	DO
SET		[eEnroll2] = @intRecordCount
FROM	DataOutSapientC12SuppLifeUnum DO
WHERE	DO.[mapJobsID] 	= 	@intJobsID
AND		DO.[RecordID]	=	@intTopRecordID	


EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR


/*************************************************************************
	 HEADER / TRAILER
*************************************************************************/
/*
SET @varLogMsg = 'HEADER / TRAILER'	



IF @@ERROR != 0 
			BEGIN
				SET		@intError = 10
				GOTO 	ERRORHANDLER
		END
	

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg

*/


RETURN


ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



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

go
dba.stagetodbo
go
