CREATE PROCEDURE stage.sp_JobLogic_Sapient_C11_Life_LTD_Unum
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

Authors	:	Thuy Bui		07/26/2006
			
History:	Gopala			01/07/2008	Modified	TD #1531
							Excluded Marital Status per TD.
							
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
SET		@intJobsID 			= 923
SET		@intLogLoadID 		= -1
SET		@intTestMode 		= 1
SET		@intAuditMode		= 0
SET		@intTrackChanges	= 0


EXEC 	[dbo].[sp_JobLogic_Sapient_C11_Life_LTD_Unum]	@intEmployersID, 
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
	SET		@intJobsID 			= 923
	SET		@intLogLoadID 		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 0
*/


SET NOCOUNT ON

SET @varStoredProc = 'sp_JobLogic_Sapient_C11_Life_LTD_Unum'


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

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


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
FROM	DataOutSapientC11LifeLTDUnum AS DO
		INNER JOIN Dependents50 AS D	ON	D.[mapJobsID]				=	DO.[mapJobsID]
										AND	D.[PersonsID]				=	DO.[PersonsID]
										AND	D.[eeDependentRelationID]	=	2
WHERE	DO.[mapJobsID] = @intJobsID
	
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR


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

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


/***********************************************************
		EEMaritalStatus
***********************************************************/
/* Excluded per TD #1531
SET @varLogMsg = 'EEMaritalStatus Conversion'

UPDATE	DO	
SET		[EEMaritalStatus]		=	
			CASE
				WHEN DO.[EEMaritalStatus] = '1' THEN 'Y'
				ELSE 'N'
			END
FROM	DataOutSapientC11LifeLTDUnum AS DO
WHERE	DO.[mapJobsID] = @intJobsID
	
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
*/

/***********************************************************
		Save Coverage Begin Date for Product 6 LTD
***********************************************************/
SET @varLogMsg = 'Save Coverage Begin Date for Product 6 LTD'

UPDATE	DO	
SET		[Product6CoverageBeginDate]		=	PC.[CoverageBeginDate],
		[Product6CoverageEndDate]		=	PC.[CoverageEndDate],
		[ProductBAFFCode6]				=	PROD.[EmployerKey],
		[OptionBAFFCode6]				=	OPT.[EmployerKey]
FROM	DataOutSapientC11LifeLTDUnum AS DO
		INNER JOIN	Persons50 AS P			ON	P.[mapJobsID]		=	DO.[mapJobsID]
											AND	P.[MapperID]		=	DO.[MapperID]
		INNER JOIN PersonCoverage50 AS PC	
											ON 	PC.[mapJobsID] 		=	P.[mapJobsID] 
											AND	PC.[EmployersID] 	=	P.[EmployersID]
											AND PC.[PersonsID] 		= 	P.[PersonsID]
		INNER JOIN camProducts AS PROD		ON  PROD.[EmployersID] 	= 	PC.[EmployersID]
											AND PROD.[ProductsID] 	= 	PC.[ProductsID]
											AND	PROD.[EmployerKey]	=	'6'
		INNER JOIN camOptions AS OPT		ON  OPT.[EmployersID] 	= 	PC.[EmployersID]
											AND OPT.[ProductsID] 	= 	PC.[ProductsID]
											AND OPT.[OptionsID] 	= 	PC.[OptionsID]
											AND	OPT.[OptOutFlag]	=	0
WHERE	DO.[mapJobsID] = @intJobsID
	
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR


/***********************************************************
		Save Coverage Begin Date for Product 13 Basic Life and AD&D
***********************************************************/
SET @varLogMsg = 'Save Coverage Begin Date for Product 13 Basic Life and AD&D'

UPDATE	DO	
SET		[Product13CoverageBeginDate]	=	PC.[CoverageBeginDate],
		[Product13CoverageEndDate]		=	PC.[CoverageEndDate],
		[ProductBAFFCode13]				=	PROD.[EmployerKey],
		[OptionBAFFCode13]				=	OPT.[EmployerKey]
FROM	DataOutSapientC11LifeLTDUnum AS DO
		INNER JOIN	Persons50 AS P			ON	P.[mapJobsID]		=	DO.[mapJobsID]
											AND	P.[MapperID]		=	DO.[MapperID]
		INNER JOIN PersonCoverage50 AS PC	
											ON 	PC.[mapJobsID] 		=	P.[mapJobsID] 
											AND	PC.[EmployersID] 	=	P.[EmployersID]
											AND PC.[PersonsID] 		= 	P.[PersonsID]
		INNER JOIN camProducts AS PROD		ON  PROD.[EmployersID] 	= 	PC.[EmployersID]
											AND PROD.[ProductsID] 	= 	PC.[ProductsID]
											AND	PROD.[EmployerKey]	=	'13'
		INNER JOIN camOptions AS OPT		ON  OPT.[EmployersID] 	= 	PC.[EmployersID]
											AND OPT.[ProductsID] 	= 	PC.[ProductsID]
											AND OPT.[OptionsID] 	= 	PC.[OptionsID]
											AND	OPT.[OptOutFlag]	=	0
WHERE	DO.[mapJobsID] = @intJobsID
	
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR


/***********************************************************
		Effective Date/Effective Date of Change: 
		Set Default Value
***********************************************************/
SET @varLogMsg = 'Set Effective Date Default Value w/ Product 6 CoverageChangeDate'

UPDATE	DO
SET		[EffectiveDate] =	PC6.[CoverageChangeDate]
FROM	DataOutSapientC11LifeLTDUnum AS DO
		INNER JOIN PersonCoverage50 AS PC6	
											ON 	PC6.[mapJobsID] 		=	DO.[mapJobsID] 
											AND PC6.[PersonsID] 		= 	DO.[PersonsID]
		INNER JOIN camProducts AS PROD6		ON  PROD6.[EmployersID]		= 	PC6.[EmployersID]
											AND PROD6.[ProductsID] 		= 	PC6.[ProductsID]
											AND	PROD6.[EmployerKey]		=	'6'
		INNER JOIN camOptions AS OPT6		ON  OPT6.[EmployersID] 		= 	PC6.[EmployersID]
											AND OPT6.[ProductsID] 		= 	PC6.[ProductsID]
											AND OPT6.[OptionsID] 		= 	PC6.[OptionsID]
											AND	OPT6.[OptOutFlag]		=	0
WHERE	DO.[mapJobsID] 	= 	@intJobsID
AND		DO.[EffectiveDate] IS NULL

	
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR


SET @varLogMsg = 'Set Effective Date Default Value w/ max of Product 6 & Product 13 CoverageChangeDate'

UPDATE	DO
SET		[EffectiveDate] =	dbo.mapMaxDate(CAST(DO.[EffectiveDate] AS datetime), PC13.[CoverageChangeDate])
FROM	DataOutSapientC11LifeLTDUnum AS DO
		INNER JOIN PersonCoverage50 AS PC13	
											ON 	PC13.[mapJobsID] 		=	DO.[mapJobsID] 
											AND PC13.[PersonsID] 		= 	DO.[PersonsID]							
		INNER JOIN camProducts AS PROD13	ON  PROD13.[EmployersID]	= 	PC13.[EmployersID]
											AND PROD13.[ProductsID] 	= 	PC13.[ProductsID]
											AND	PROD13.[EmployerKey]	=	'13'
		INNER JOIN camOptions AS OPT13		ON  OPT13.[EmployersID] 	= 	PC13.[EmployersID]
											AND OPT13.[ProductsID] 		= 	PC13.[ProductsID]
											AND OPT13.[OptionsID] 		= 	PC13.[OptionsID]
											AND	OPT13.[OptOutFlag]		=	0
WHERE	DO.[mapJobsID] 	= 	@intJobsID
	
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR


/***********************************************************
		Effective Date/Effective Date of Change: 
		If Salary1Value <> Salary1Value from last file then populate this field with the date the salary changed.
***********************************************************/
SET @varLogMsg = 'Save Effective when Salary1Value changed'

UPDATE	DO	
SET		[EffectiveDate]		=	Sal.[DataChangeDate]
FROM	DataOutSapientC11LifeLTDUnum AS DO
		INNER JOIN ArchiveDataOutSapientC11LifeLTDUnum AS ADO	ON	ADO.[mapJobsID]		=	DO.[mapJobsID]
																AND	ADO.[MapperID]		=	DO.[MapperID]
																AND	ISNULL(ADO.[Salary1Value], 0)	!=	ISNULL(DO.[Salary1Value], 0)
		INNER JOIN	PersonSalaryValue50 AS Sal					ON	Sal.[mapJobsID]		=	DO.[mapJobsID]
																AND	Sal.[PersonsID]		=	DO.[PersonsID]
WHERE	DO.[mapJobsID] = @intJobsID
	
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR


/***********************************************************
		Effective Date/Effective Date of Change: 
		If Salary1Value = Salary1Value from last file then 
		populate this field with the max CoverageChangeDate of the 2 products
***********************************************************/
SET @varLogMsg = 'Set Effective Date If Salary1Value does not change (Product 6)'

UPDATE	DO
SET		[EffectiveDate] =	dbo.mapMaxDate(CAST(DO.[EffectiveDate] AS datetime), PC6.[CoverageChangeDate])
FROM	DataOutSapientC11LifeLTDUnum DO
		INNER JOIN ArchiveDataOutSapientC11LifeLTDUnum AS ADO	ON	ADO.[mapJobsID]			=	DO.[mapJobsID]
																AND	ADO.[MapperID]			=	DO.[MapperID]
																AND	ISNULL(ADO.[Salary1Value], 0)	=	ISNULL(DO.[Salary1Value], 0)
		INNER JOIN PersonCoverage50 AS PC6						ON 	PC6.[mapJobsID] 		=	DO.[mapJobsID] 
																AND PC6.[PersonsID] 		= 	DO.[PersonsID]
		INNER JOIN camProducts AS PROD6							ON  PROD6.[EmployersID]		= 	PC6.[EmployersID]
																AND PROD6.[ProductsID] 		= 	PC6.[ProductsID]
																AND	PROD6.[EmployerKey]		=	'6'
		INNER JOIN camOptions AS OPT6							ON  OPT6.[EmployersID] 		= 	PC6.[EmployersID]
																AND OPT6.[ProductsID] 		= 	PC6.[ProductsID]
																AND OPT6.[OptionsID] 		= 	PC6.[OptionsID]
																AND	OPT6.[OptOutFlag]		=	0
WHERE	DO.[mapJobsID] 	= 	@intJobsID
	
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR


SET @varLogMsg = 'Set Effective Date If Salary1Value does not change (Product 13)'

UPDATE	DO
SET		[EffectiveDate] =	dbo.mapMaxDate(CAST(DO.[EffectiveDate] AS datetime), PC13.[CoverageChangeDate])
FROM	DataOutSapientC11LifeLTDUnum DO
		INNER JOIN ArchiveDataOutSapientC11LifeLTDUnum AS ADO	ON	ADO.[mapJobsID]			=	DO.[mapJobsID]
																AND	ADO.[MapperID]			=	DO.[MapperID]
																AND	ISNULL(ADO.[Salary1Value], 0)	=	ISNULL(DO.[Salary1Value], 0)
		INNER JOIN PersonCoverage50 AS PC13						ON 	PC13.[mapJobsID] 		=	DO.[mapJobsID] 
																AND PC13.[PersonsID] 		= 	DO.[PersonsID]
		INNER JOIN camProducts AS PROD13						ON  PROD13.[EmployersID]	= 	PC13.[EmployersID]
																AND PROD13.[ProductsID] 	= 	PC13.[ProductsID]
																AND	PROD13.[EmployerKey]	=	'13'
		INNER JOIN camOptions AS OPT13							ON  OPT13.[EmployersID] 	= 	PC13.[EmployersID]
																AND OPT13.[ProductsID] 		= 	PC13.[ProductsID]
																AND OPT13.[OptionsID] 		= 	PC13.[OptionsID]
																AND	OPT13.[OptOutFlag]		=	0
WHERE	DO.[mapJobsID] 	= 	@intJobsID
	
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR


/***********************************************************
		Set SignatureDate
***********************************************************/
SET @varLogMsg = 'Set SignatureDate Product 6'

UPDATE	DO
SET		[SignatureDate] =	dbo.mapMaxDate(CAST(DO.[SignatureDate] AS datetime), PC6.[AssignmentDate])
FROM	DataOutSapientC11LifeLTDUnum AS DO
		INNER JOIN PersonCoverage50 AS PC6	
											ON 	PC6.[mapJobsID] 		=	DO.[mapJobsID] 
											AND PC6.[PersonsID] 		= 	DO.[PersonsID]
		INNER JOIN camProducts AS PROD6		ON  PROD6.[EmployersID]		= 	PC6.[EmployersID]
											AND PROD6.[ProductsID] 		= 	PC6.[ProductsID]
											AND	PROD6.[EmployerKey]		=	'6'
		INNER JOIN camOptions AS OPT6		ON  OPT6.[EmployersID] 		= 	PC6.[EmployersID]
											AND OPT6.[ProductsID] 		= 	PC6.[ProductsID]
											AND OPT6.[OptionsID] 		= 	PC6.[OptionsID]
											AND	OPT6.[OptOutFlag]		=	0
WHERE	DO.[mapJobsID] 	= 	@intJobsID
	
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR


SET @varLogMsg = 'Set SignatureDate Product 13'

UPDATE	DO
SET		[SignatureDate] =	dbo.mapMaxDate(CAST(DO.[SignatureDate] AS datetime), PC13.[AssignmentDate])
FROM	DataOutSapientC11LifeLTDUnum DO
		INNER JOIN PersonCoverage50 AS PC13	
											ON 	PC13.[mapJobsID] 		=	DO.[mapJobsID] 
											AND PC13.[PersonsID] 		= 	DO.[PersonsID]							
		INNER JOIN camProducts AS PROD13	ON  PROD13.[EmployersID]	= 	PC13.[EmployersID]
											AND PROD13.[ProductsID] 	= 	PC13.[ProductsID]
											AND	PROD13.[EmployerKey]	=	'13'
		INNER JOIN camOptions AS OPT13		ON  OPT13.[EmployersID] 	= 	PC13.[EmployersID]
											AND OPT13.[ProductsID] 		= 	PC13.[ProductsID]
											AND OPT13.[OptionsID] 		= 	PC13.[OptionsID]
											AND	OPT13.[OptOutFlag]		=	0
WHERE	DO.[mapJobsID] 	= 	@intJobsID
	
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR


/***********************************************************
		Set Class
***********************************************************/
SET @varLogMsg = 'Set Class'

UPDATE	DO	
SET		[Class]		=	
			CASE
				WHEN 	DO.[OptionBAFFCode6] 			= 	'1'		AND
						DO.[Product6CoverageEndDate] 	IS 	NULL	AND
						DO.[OptionBAFFCode13]			=	'1'		AND
						DO.[Product13CoverageEndDate] 	IS 	NULL			THEN '1001'
				WHEN 	DO.[OptionBAFFCode6] 			= 	'1'		AND
						DO.[Product6CoverageEndDate] 	IS 	NULL	AND
						(
							DO.[OptionBAFFCode13]			=	'99'	OR
							DO.[OptionBAFFCode13]			IS	NULL	OR
							DO.[Product13CoverageEndDate] 	IS 	NOT NULL		
						)													THEN '0001'
				WHEN 	DO.[OptionBAFFCode13] 			= 	'1'		AND
						DO.[Product13CoverageEndDate] 	IS 	NULL	AND
						(
							DO.[OptionBAFFCode6]			=	'99'	OR
							DO.[OptionBAFFCode6]			IS	NULL	OR
							DO.[Product6CoverageEndDate] 	IS 	NOT NULL		
						)													THEN '1000'
				ELSE	NULL
			END
FROM	DataOutSapientC11LifeLTDUnum AS DO
WHERE	DO.[mapJobsID] = @intJobsID
	
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR


/*************************************************************************
BUSINESS RULE
*************************************************************************/
SET @varLogMsg = 'Business Rules'

EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSapientC11LifeLTDUnum', 'DOH',				101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSapientC11LifeLTDUnum', 'TermDate',		101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSapientC11LifeLTDUnum', 'DOB',				101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSapientC11LifeLTDUnum', 'SpouseDOB',		101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSapientC11LifeLTDUnum', 'SignatureDate',	101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSapientC11LifeLTDUnum', 'EffectiveDate',	101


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

		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1


		/*********************************************
			For Employee Termination update TermDate with Persons TerminationDate
		*********************************************/	
		SET @varLogMsg = 'For Employee Termination update TermDate with Persons TerminationDate'
		
		UPDATE	DO
		SET		[TermDate]	=	P.[TerminationDate]
		FROM	DataOutSapientC11LifeLTDUnum DO
				INNER JOIN	Persons50 AS P	ON	P.[mapJobsID]			=	DO.[mapJobsID]
											AND	P.[MapperID]			=	DO.[MapperID]
											AND	P.[eePersonStatusID]	=  1
		WHERE	DO.[mapJobsID]	=	@intJobsID
		AND		DO.[ActionFlag] = 'T'
		AND		DO.[TermDate] IS NULL

		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
		
			
		/***********************************************************
			Save Coverage End Date for Product 6 LTD Termed records
		***********************************************************/
		SET @varLogMsg = 'Save Coverage End Date for Product 6 LTD Termed records'
		
		UPDATE	DO	
		SET		[Product6CoverageEndDate]	=	PC.[CoverageEndDate]
		FROM	DataOutSapientC11LifeLTDUnum	DO
				INNER JOIN	Persons50 AS P			ON		P.[mapJobsID]	=	DO.[mapJobsID]
													AND		P.[MapperID]	=	DO.[MapperID]
				INNER JOIN PersonCoverage50 AS PC	ON 		PC.[mapJobsID] 		=	P.[mapJobsID] 
													AND		PC.[EmployersID] 	=	P.[EmployersID]
													AND 	PC.[PersonsID] 		= 	P.[PersonsID]
				INNER JOIN camProducts AS PROD		ON  	PROD.[EmployersID] 	= 	PC.[EmployersID]
													AND 	PROD.[ProductsID] 	= 	PC.[ProductsID]
													AND		PROD.[EmployerKey]	=	'6'
				INNER JOIN camOptions AS OPT		ON  	OPT.[EmployersID] 	= 	PC.[EmployersID]
													AND 	OPT.[ProductsID] 	= 	PC.[ProductsID]
													AND 	OPT.[OptionsID] 	= 	PC.[OptionsID]							
													AND		OPT.[EmployerKey]	=	'1'
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ActionFlag] = 'T'

		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR


		/***********************************************************
			Save Coverage End Date for Product 13 Life Termed records
		***********************************************************/
		SET @varLogMsg = 'Save Coverage End Date for Product 13 Life Termed records'
		
		UPDATE	DO	
		SET		[Product6CoverageEndDate]	=	PC.[CoverageEndDate]
		FROM	DataOutSapientC11LifeLTDUnum	DO
				INNER JOIN	Persons50 AS P			ON		P.[mapJobsID]	=	DO.[mapJobsID]
													AND		P.[MapperID]	=	DO.[MapperID]
				INNER JOIN PersonCoverage50 AS PC	ON 		PC.[mapJobsID] 		=	P.[mapJobsID] 
													AND		PC.[EmployersID] 	=	P.[EmployersID]
													AND 	PC.[PersonsID] 		= 	P.[PersonsID]
				INNER JOIN camProducts AS PROD		ON  	PROD.[EmployersID] 	= 	PC.[EmployersID]
													AND 	PROD.[ProductsID] 	= 	PC.[ProductsID]
													AND		PROD.[EmployerKey]	=	'13'
				INNER JOIN camOptions AS OPT		ON  	OPT.[EmployersID] 	= 	PC.[EmployersID]
													AND 	OPT.[ProductsID] 	= 	PC.[ProductsID]
													AND 	OPT.[OptionsID] 	= 	PC.[OptionsID]							
													AND		OPT.[EmployerKey]	=	'1'
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ActionFlag] = 'T'

		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR


		/***********************************************************
			Save Coverage End Date for Product 6 LTD opt out records
		***********************************************************/
		SET @varLogMsg = 'Save Coverage End Date for Product 6 LTD opt out records'
		
		UPDATE	DO	
		SET		[Product6CoverageEndDate]	=	ISNULL(PC.[CoverageEndDate], DATEADD(d, -1, PC.[CoverageBeginDate]))
		FROM	DataOutSapientC11LifeLTDUnum	DO
				INNER JOIN	Persons50 AS P			ON		P.[mapJobsID]	=	DO.[mapJobsID]
													AND		P.[MapperID]	=	DO.[MapperID]
				INNER JOIN PersonCoverage50 AS PC	ON 		PC.[mapJobsID] 		=	P.[mapJobsID] 
													AND		PC.[EmployersID] 	=	P.[EmployersID]
													AND 	PC.[PersonsID] 		= 	P.[PersonsID]
				INNER JOIN camProducts AS PROD		ON  	PROD.[EmployersID] 	= 	PC.[EmployersID]
													AND 	PROD.[ProductsID] 	= 	PC.[ProductsID]
													AND		PROD.[EmployerKey]	=	'6'
				INNER JOIN camOptions AS OPT		ON  	OPT.[EmployersID] 	= 	PC.[EmployersID]
													AND 	OPT.[ProductsID] 	= 	PC.[ProductsID]
													AND 	OPT.[OptionsID] 	= 	PC.[OptionsID]							
													AND		OPT.[OptOutFlag]	=	1
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[OptionBAFFCode6] = '1'

		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR


		/***********************************************************
			Save Coverage End Date for Product 13 Life opt out records
		***********************************************************/
		SET @varLogMsg = 'Save Coverage End Date for Product 13 Life opt out records'
		
		UPDATE	DO	
		SET		[Product13CoverageEndDate]	=	ISNULL(PC.[CoverageEndDate], DATEADD(d, -1, PC.[CoverageBeginDate]))
		FROM	DataOutSapientC11LifeLTDUnum	DO
				INNER JOIN	Persons50 AS P			ON		P.[mapJobsID]	=	DO.[mapJobsID]
													AND		P.[MapperID]	=	DO.[MapperID]
				INNER JOIN PersonCoverage50 AS PC	ON 		PC.[mapJobsID] 		=	P.[mapJobsID] 
													AND		PC.[EmployersID] 	=	P.[EmployersID]
													AND 	PC.[PersonsID] 		= 	P.[PersonsID]
				INNER JOIN camProducts AS PROD		ON  	PROD.[EmployersID] 	= 	PC.[EmployersID]
													AND 	PROD.[ProductsID] 	= 	PC.[ProductsID]
													AND		PROD.[EmployerKey]	=	'13'
				INNER JOIN camOptions AS OPT		ON  	OPT.[EmployersID] 	= 	PC.[EmployersID]
													AND 	OPT.[ProductsID] 	= 	PC.[ProductsID]
													AND 	OPT.[OptionsID] 	= 	PC.[OptionsID]							
													AND		OPT.[OptOutFlag]	=	1
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[OptionBAFFCode13] = '1'

		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR


		/*********************************************
			Mark Product Specific Action Flags
		*********************************************/
		SET @varLogMsg = 'Mark Product Specific Action Flags'
		
		-- Product 6  LTD
		EXEC sp_Change_Mark_New_Records_Per_Product @intEmployersID, 
													@intJobsID, 
													@varActionFlagFieldName = 'ActionFlag6',		-- ActionFlag field Name
													@intCompareChangesFlag 	= 6,					-- CompareChanges 
													@intFileFormatsID		= 663,					-- mapFileFormatsID 
													@intTablesID			= 650,					-- mapTablesID	
													@intAddBackTerm			= 1

		-- Product 13  LTD
		EXEC sp_Change_Mark_New_Records_Per_Product @intEmployersID, 
													@intJobsID, 
													@varActionFlagFieldName = 'ActionFlag13',		-- ActionFlag field Name
													@intCompareChangesFlag 	= 13,					-- CompareChanges 
													@intFileFormatsID		= 663,					-- mapFileFormatsID 
													@intTablesID			= 650,					-- mapTablesID	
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
													@intFileFormatsID		= 663,					-- mapFileFormatsID 
													@intTablesID			= 650,					-- mapTablesID	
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
									@varTableName			= 'DataOutSapientC11LifeLTDUnum',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'Product6CoverageEndDate',
									@intCoverageDate		= 1,
									@varCampusVersionTable	= '50',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= '6',
									@varDateForNulls		= @varValue,
									@intConvertDateFormat	= 101,
									@TermOnly				= 0,
									@intUseEmployerKey		= 1,
									@varDOMapperID			= 'MapperID',
									@varMapperID			= 'MapperID',
									@varActionFlagFieldName	= 'ActionFlag6',
									@intNeverUseEmployerKey = 1			
									

		EXEC sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
									@intJobsID 				= @intJobsID,
									@varTableName			= 'DataOutSapientC11LifeLTDUnum',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'Product13CoverageEndDate',
									@intCoverageDate		= 1,
									@varCampusVersionTable	= '50',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= '13',
									@varDateForNulls		= @varValue,
									@intConvertDateFormat	= 101,
									@TermOnly				= 0,
									@intUseEmployerKey		= 1,
									@varDOMapperID			= 'MapperID',
									@varMapperID			= 'MapperID',
									@varActionFlagFieldName	= 'ActionFlag13',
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
		FROM	DataOutSapientC11LifeLTDUnum	DO
				INNER JOIN Persons50 AS P				ON	P.[mapJobsID]		=	DO.[mapJobsID]
														AND	P.[PersonsID]		=	DO.[PersonsID]
				INNER JOIN PersonSalaryValue50 AS PSV	ON	PSV.[mapJobsID]		=	P.[mapJobsID]
														AND	PSV.[EmployersID]	=	P.[EmployersID]
														AND	PSV.[PersonsID]		=	P.[PersonsID]
		WHERE		DO.[mapJobsID]	=	@intJobsID
		AND			DO.[ActionFlag]	=	'T'
			
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
			

		/**********************************************************************************************	
				Spouse Records added back
		**********************************************************************************************/
		UPDATE	DO
		SET		[SpouseFirstName]	=	D.[FirstName],
				[SpouseGender]		=	D.[eeGenderID],
				[SpouseDOB]			=	D.[DateOfBirth]	
		FROM	DataOutSapientC11LifeLTDUnum AS DO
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

		SET		@varEffectiveDateFieldNames 	= 'Product6CoverageBeginDate,Product13CoverageBeginDate'
		SET		@varCoverageEndDateFieldNames 	= 'Product6CoverageEndDate,Product13CoverageEndDate'

		EXEC	sp_br_UpdateMultipleProductTerminations		@intEmployersID,
															@intJobsID,
															'DataOutSapientC11LifeLTDUnum',			-- DataOut Table Name
															'TermDate',								-- Term Date Field Name
															2,										-- # of Products
															@varEffectiveDateFieldNames,			-- String array of each Field name which indicates active coverage (i.e is not null)
															@varCoverageEndDateFieldNames			-- String array of each field name of the coverage end date
		
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
		

		/**********************************************************************************************	
					Employee Terminated from Employment (PersonsStatus = 1)
		**********************************************************************************************/
		SET @varLogMsg = 'Term Reason - TE'
		
		UPDATE	DO
		SET		[TermReason]	=	'TE'
		FROM	DataOutSapientC11LifeLTDUnum DO
				INNER JOIN	Persons50 AS P	ON	P.[mapJobsID]			=	DO.[mapJobsID]
											AND	P.[MapperID]			=	DO.[MapperID]
											AND	P.[eePersonStatusID]	=  1
		WHERE	DO.[mapJobsID]	=	@intJobsID
		AND		DO.[ActionFlag] = 'T'
		AND		DO.[TermDate] IS NOT NULL

		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR


		/**********************************************************************************************	
					Employee Terminated due to Class change
		**********************************************************************************************/
		SET @varLogMsg = 'Term Reason - Class change'
		
		UPDATE	DO
		SET		[TermReason]	=	'CT'
		FROM	DataOutSapientC11LifeLTDUnum AS DO
				INNER JOIN ArchiveDataOutSapientC11LifeLTDUnum AS ADO	ON	ADO.[mapJobsID]	=	DO.[mapJobsID]
																		AND	ADO.[MapperID]	=	DO.[MapperID]
																		AND	ADO.[eeClassID]	IN	(1, 2, 4, 5, 6)
		WHERE	DO.[mapJobsID]	=	@intJobsID
		--	AND		DO.[ActionFlag] = 'T'
		AND		DO.[TermDate] IS NOT NULL
		AND		DO.[eeClassID] = 3
		
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
		

		/**********************************************************************************************	
					Employee Terminated from Employment (PersonsStatus = 1)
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
						WHEN DO.[eePersonStatusID]		= 	14 AND
								DO.[Product6CoverageEndDate] 	IS NOT NULL AND
								DO.[Product13CoverageEndDate] 	IS NOT NULL 		THEN 'DC'
						ELSE DO.[TermReason]
					END
		FROM	DataOutSapientC11LifeLTDUnum DO
				INNER JOIN ArchiveDataOutSapientC11LifeLTDUnum AS ADO	ON	ADO.[mapJobsID]	=	DO.[mapJobsID]
																		AND	ADO.[MapperID]	=	DO.[MapperID]
																		AND	ADO.[eeClassID]	=	DO.[eeClassID]	
		WHERE	DO.[mapJobsID]	=	@intJobsID
		--	AND		DO.[ActionFlag] = 'T'
		AND		DO.[TermDate] IS NOT NULL
		
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
		

		/***********************************************************
				Set SignatureDate TD #3084 (also set ActionFlag 
				so that it will be selected in the file creator)
		***********************************************************/

		SET @varLogMsg = 'Set SignatureDate - Salary Change'

		UPDATE	DO
		SET		[SignatureDate] =	NULL,
				[ActionFlag]	=	'C'
		FROM	DataOutSapientC11LifeLTDUnum AS DO
				INNER JOIN ArchiveDataOutSapientC11LifeLTDUnum AS ADO	ON	ADO.[mapJobsID]		=	DO.[mapJobsID]
													AND	ADO.[MapperID]		=	DO.[MapperID]
		WHERE	DO.[mapJobsID] 	= 	@intJobsID
		AND		DO.[ActionFlag]	IS NULL
		AND		DO.[AdditionalInformation]	= 'C'

		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

		SET @varLogMsg = 'Set SignatureDate Product 6' -- Set if New OR Volume change

		UPDATE	DO
		SET		[SignatureDate] =	dbo.mapMaxDate(CAST(DO.[SignatureDate] AS datetime), PC6.[AssignmentDate])
		FROM	DataOutSapientC11LifeLTDUnum AS DO
				INNER JOIN PersonCoverage50 AS PC6	
													ON 	PC6.[mapJobsID] 		=	DO.[mapJobsID] 
													AND PC6.[PersonsID] 		= 	DO.[PersonsID]
				INNER JOIN camProducts AS PROD6	
													ON	PROD6.[ProductsID] 	= 	PC6.[ProductsID]
													AND	PROD6.[EmployerKey]	=	'6'
				INNER JOIN camOptions AS OPT6		
													ON  OPT6.[ProductsID] 		= 	PC6.[ProductsID]
													AND OPT6.[OptionsID] 		= 	PC6.[OptionsID]
													AND	OPT6.[OptOutFlag]		=	0
				LEFT JOIN ArchiveDataOutSapientC11LifeLTDUnum AS ADO	ON	ADO.[mapJobsID]		=	DO.[mapJobsID]
													AND	ADO.[MapperID]		=	DO.[MapperID]
													AND	ISNULL(ADO.[Salary1Value], 0)	!=	ISNULL(DO.[Salary1Value], 0)
		WHERE	DO.[mapJobsID] 	= 	@intJobsID
		AND		DO.[SignatureDate] IS NOT NULL
		AND		(
					DO.[ActionFlag] = 'N' 
				OR 	(
						(DO.[ActionFlag] = 'C') AND
						(ISNULL(DO.[BenefitSelectionAmount],0) !=  ISNULL(ADO.[BenefitSelectionAmount],0))
					
					)
				
				)

		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR


		SET @varLogMsg = 'Set SignatureDate Product 13' -- Set if New OR Volume change

		UPDATE	DO
		SET		[SignatureDate] =	dbo.mapMaxDate(CAST(DO.[SignatureDate] AS datetime), PC13.[AssignmentDate])
		FROM	DataOutSapientC11LifeLTDUnum DO
				INNER JOIN PersonCoverage50 AS PC13	
													ON 	PC13.[mapJobsID] 		=	DO.[mapJobsID] 
													AND PC13.[PersonsID] 		= 	DO.[PersonsID]							
				INNER JOIN camProducts AS PROD13	
													ON  PROD13.[ProductsID] 	= 	PC13.[ProductsID]
													AND	PROD13.[EmployerKey]	=	'13'
				INNER JOIN camOptions AS OPT13		
													ON  OPT13.[ProductsID] 		= 	PC13.[ProductsID]
													AND OPT13.[OptionsID] 		= 	PC13.[OptionsID]
													AND	OPT13.[OptOutFlag]		=	0
				LEFT JOIN ArchiveDataOutSapientC11LifeLTDUnum AS ADO	ON	ADO.[mapJobsID]		=	DO.[mapJobsID]
													AND	ADO.[MapperID]		=	DO.[MapperID]
													AND	ISNULL(ADO.[Salary1Value], 0)	!=	ISNULL(DO.[Salary1Value], 0)
		WHERE	DO.[mapJobsID] 	= 	@intJobsID
		AND		DO.[SignatureDate] IS NOT NULL
		AND		(
					DO.[ActionFlag] = 'N' 
				OR 	(
						(DO.[ActionFlag] = 'C') AND
						(ISNULL(DO.[BenefitSelectionAmount],0) !=  ISNULL(ADO.[BenefitSelectionAmount],0))
					
					)
				
				)

		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

		/**********************************************************************************************	
				Do not send "New" terms
		**********************************************************************************************/
		SET @varLogMsg = 'Do not send New Terms'
		
		UPDATE	DO
		SET		[ErrorFlag] = 1
		FROM	DataOutSapientC11LifeLTDUnum DO
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ActionFlag] = 'N'
		AND		DO.[TermDate] IS NOT NULL
		
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
		
			
		/*************************************************************************
		BUSINESS RULE
		*************************************************************************/
		SET @varLogMsg = 'Business Rules'

		EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSapientC11LifeLTDUnum', 'DOH',				101
		EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSapientC11LifeLTDUnum', 'TermDate',		101
		EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSapientC11LifeLTDUnum', 'DOB',				101
		EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSapientC11LifeLTDUnum', 'SpouseDOB',		101
		EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSapientC11LifeLTDUnum', 'SignatureDate',	101
		EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSapientC11LifeLTDUnum', 'EffectiveDate',	101


		IF @@ERROR != 0 
			BEGIN
				SET		@intError = 10
				GOTO 	ERRORHANDLER
			END

		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


		/**********************************************************************************************	
				Mark record as changed if termdate changed
		**********************************************************************************************/
		SET @varLogMsg = 'Mark record as changed if termdate changed'
		
		UPDATE	DO
		SET		[ActionFlag] = 'C'
		FROM	DataOutSapientC11LifeLTDUnum DO
				INNER JOIN ArchiveDataOutSapientC11LifeLTDUnum AS ADO	ON	ADO.[mapJobsID]	=	DO.[mapJobsID]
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


		/**********************************************************************************************	
				Do not send term
		**********************************************************************************************/
		SET @varLogMsg = 'Send Terms Once'
		
		EXEC sp_br_DoNotSendTerm	@intJobsID,
									@vcTableName	= 'DataOutSapientC11LifeLTDUnum',
									@vcColumnName	= 'TermDate',
									@intTimeOrDays	= 1
		
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		
			
		IF @@ERROR != 0 
		BEGIN
			SET		@intError = 10
			GOTO 	ERRORHANDLER
		END

		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1
	END
	

/***********************************************************
		Set Class
***********************************************************/
SET @varLogMsg = 'Set Class'

UPDATE	DO	
SET		[Class]		=	
			CASE
				WHEN 	DO.[OptionBAFFCode6] 			= 	'1'		AND
						DO.[Product6CoverageEndDate] 	IS 	NULL	AND
						DO.[OptionBAFFCode13]			=	'1'		AND
						DO.[Product13CoverageEndDate] 	IS 	NULL			THEN '1001'
				WHEN 	DO.[OptionBAFFCode6] 			= 	'1'		AND
						DO.[Product6CoverageEndDate] 	IS 	NULL	AND
						(
							DO.[OptionBAFFCode13]			=	'99'	OR
							DO.[OptionBAFFCode13]			IS	NULL	OR
							DO.[Product13CoverageEndDate] 	IS 	NOT NULL		
						)													THEN '0001'
				WHEN 	DO.[OptionBAFFCode13] 			= 	'1'		AND
						DO.[Product13CoverageEndDate] 	IS 	NULL	AND
						(
							DO.[OptionBAFFCode6]			=	'99'	OR
							DO.[OptionBAFFCode6]			IS	NULL	OR
							DO.[Product6CoverageEndDate] 	IS 	NOT NULL		
						)													THEN '1000'
				ELSE	NULL
			END
FROM	DataOutSapientC11LifeLTDUnum AS DO
WHERE	DO.[mapJobsID] = @intJobsID
	
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR


/*************************************************************************
	Populate eEnroll2 on 1st record only
*************************************************************************/
SET @varLogMsg = 'Clear eEnroll2 field'

UPDATE	DO
SET		[eEnroll2] = NULL
FROM 	DataOutSapientC11LifeLTDUnum DO
WHERE	DO.[mapJobsID] = @intJobsID

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR


DECLARE @intRecordCount int
DECLARE @intTopRecordID int

SELECT	@intRecordCount = Count(*)
FROM	DataOutSapientC11LifeLTDUnum DO
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ErrorFlag] IS NULL
AND		DO.[ActionFlag] IS NOT NULL

SELECT	top 1 @intTopRecordID = RecordID
FROM	DataOutSapientC11LifeLTDUnum DO
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ErrorFlag] IS NULL
AND		DO.[ActionFlag] IS NOT NULL
ORDER BY
		DO.[MemberID]	ASC
	
SET @varLogMsg = 'Update eEnroll2 field for 1st record only'


UPDATE	DO
SET		[eEnroll2] = @intRecordCount
FROM	DataOutSapientC11LifeLTDUnum DO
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
