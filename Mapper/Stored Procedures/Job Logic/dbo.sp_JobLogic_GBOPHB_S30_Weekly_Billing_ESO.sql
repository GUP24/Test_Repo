CREATE PROCEDURE [STAGE].[sp_JobLogic_GBOPHB_S30_Weekly_Billing_ESO]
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
Purpose :	This Proc will run Job specific logic for the 
			eEnroll2 formatted Weekly Billing for GBOPHB to ESO

Inputs  :   EmployersID
			JobID
			LoadLogID
			TestMode
			AuditMode
			TrackChanges
		
Returns :   None

Authors	:	Richard W Collins		11/12/2008	TD#3206 (BAEDI) and ITG #93529

			Gopala					12/16/2008	Continued Richard's coding.

			
History:	Richard W Collins		01/16/2009	TD#3372 (BAEDI) and ITG #96835
			Fixed mapping issue for Class 2000
			
			Richard W Collins		01/20/2009	TD#3375 (BAEDI) and ITG #96835
			Removed join to Dependents for Child coverages
			
			Anthony Bowman			02/03/2009	TD#3395 (BAEDI) 
			GBOP S30 eEnroll2 Weekly Bill file to ESO - Added logic to read from
			Registry file to only send Terms once.
			
			Gopala					02/26/2009	TD #3401
			Added additional logic for Class mapping, effective date and MemberID
			
			Gopala					05/18/2009	TD #3480
			Updated Term date logic for Term reason = IN.
			
			Gopala					06/02/2009	TD #3494
			Added logic to use eeDependentRelationID=2 (for spouse information)
			
			Gopala					03/16/2010	QC #3790
			Added logic for new column ChangeFlag. Also added logic for Term Date and Term Reason
			Modified logic for Effective Date
			
			Bobby Viall				03/30/2010	QC #3807
			Added Division Change Logic back that was accidentally removed.
			
			Anthony Bowman			07/29/2010  QC #96246
			Fix Change Type and Effective Date Issue
			
			Richard W Collins		08/05/2010	QC #96246 - RWC
			Fixed issue on Change Logic on TERM for RT 
			
Notes:		

Sample:

DECLARE	@intEmployersID		int
DECLARE	@intJobsID			int
DECLARE	@intLogLoadID		int
DECLARE	@intTestMode		int
DECLARE	@intAuditMode		int
DECLARE	@intTrackChanges	int

SET 	@intEmployersID		= 119
SET		@intJobsID 			= 1283
SET		@intLogLoadID 		= -1
SET		@intTestMode 		= 1
SET		@intAuditMode		= 0
SET		@intTrackChanges	= 1


EXEC 	[dbo].[sp_JobLogic_GBOPHB_S30_Weekly_Billing_ESO]	@intEmployersID, 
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
DECLARE	@vcRegValue				varchar(255)


/*
	DECLARE	@intEmployersID		int
	DECLARE	@intJobsID			int
	DECLARE	@intLogLoadID		int
	DECLARE	@intTestMode		int
	DECLARE	@intAuditMode		int
	DECLARE	@intTrackChanges	int

	SET 	@intEmployersID		= 119
	SET		@intJobsID 			= 1283
	SET		@intLogLoadID 		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 1
*/


SET NOCOUNT ON

SET @varStoredProc = 'sp_JobLogic_GBOPHB_S30_Weekly_Billing_ESO'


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

SET @varLogMsg = 'Product 6 Mapping'

UPDATE	DO
SET		ProductBAFFCode6 = OPT.[EmployerKey],
		[CoverageBeginDate6] = PC.[CoverageBeginDate],
		[CoverageEndDate6] = PC.[CoverageEndDate]
FROM	DataOutGBOPHBS30eEnroll2ESO DO
	 	INNER JOIN PersonCoverage50 AS PC		
			ON 	PC.[mapJobsID]		=	DO.[mapJobsID]
			AND	PC.[PersonsID]		= 	DO.[PersonsID]
		INNER JOIN camProducts AS PROD		
			ON  PROD.[ProductsID] 	= 	PC.[ProductsID]
			AND	PROD.[EmployerKey]	=	'6'
		INNER JOIN camOptions AS OPT			
			ON  OPT.[ProductsID] 	= 	PC.[ProductsID]
			AND OPT.[OptionsID] 	= 	PC.[OptionsID]
			AND	OPT.[OptOutFlag]	=	0
WHERE	DO.[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR				


SET @varLogMsg = 'Product 13 Mapping'

UPDATE	DO
SET		ProductBAFFCode13 = OPT.[EmployerKey],
		[CoverageBeginDate13] = PC.[CoverageBeginDate],
		[CoverageEndDate13] = PC.[CoverageEndDate]
FROM	DataOutGBOPHBS30eEnroll2ESO DO
	 	INNER JOIN PersonCoverage50 AS PC		
			ON 	PC.[mapJobsID]		=	DO.[mapJobsID]
			AND	PC.[PersonsID]		= 	DO.[PersonsID]
		INNER JOIN camProducts AS PROD		
			ON  PROD.[ProductsID] 	= 	PC.[ProductsID]
			AND	PROD.[EmployerKey]	=	'13'
		INNER JOIN camOptions AS OPT			
			ON  OPT.[ProductsID] 	= 	PC.[ProductsID]
			AND OPT.[OptionsID] 	= 	PC.[OptionsID]
			AND	OPT.[OptOutFlag]	=	0
WHERE	DO.[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR				

SET @varLogMsg = 'Product 15 Mapping'

UPDATE	DO
SET		ProductBAFFCode15 = OPT.[EmployerKey],
		[CoverageBeginDate15] = PC.[CoverageBeginDate],
		[CoverageEndDate15] = PC.[CoverageEndDate]
FROM	DataOutGBOPHBS30eEnroll2ESO DO
	 	INNER JOIN PersonCoverage50 AS PC		
			ON 	PC.[mapJobsID]		=	DO.[mapJobsID]
			AND	PC.[PersonsID]		= 	DO.[PersonsID]
		INNER JOIN camProducts AS PROD		
			ON  PROD.[ProductsID] 	= 	PC.[ProductsID]
			AND	PROD.[EmployerKey]	=	'15'
		INNER JOIN camOptions AS OPT			
			ON  OPT.[ProductsID] 	= 	PC.[ProductsID]
			AND OPT.[OptionsID] 	= 	PC.[OptionsID]
			AND	OPT.[OptOutFlag]	=	0
WHERE	DO.[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR				

SET @varLogMsg = 'Product 17 Mapping'

UPDATE	DO
SET		ProductBAFFCode17 = OPT.[EmployerKey],
		[CoverageBeginDate17] = PC.[CoverageBeginDate],
		[CoverageEndDate17] = PC.[CoverageEndDate]
FROM	DataOutGBOPHBS30eEnroll2ESO DO
	 	INNER JOIN PersonCoverage50 AS PC		
			ON 	PC.[mapJobsID]		=	DO.[mapJobsID]
			AND	PC.[PersonsID]		= 	DO.[PersonsID]
		INNER JOIN camProducts AS PROD		
			ON  PROD.[ProductsID] 	= 	PC.[ProductsID]
			AND	PROD.[EmployerKey]	=	'17'
		INNER JOIN camOptions AS OPT			
			ON  OPT.[ProductsID] 	= 	PC.[ProductsID]
			AND OPT.[OptionsID] 	= 	PC.[OptionsID]
			AND	OPT.[OptOutFlag]	=	0
WHERE	DO.[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR				

SET @varLogMsg = 'Product 68 Mapping'

UPDATE	DO
SET		ProductBAFFCode68 = OPT.[EmployerKey],		
		[CoverageBeginDate68] = PC.[CoverageBeginDate],
		[CoverageEndDate68] = PC.[CoverageEndDate]
FROM	DataOutGBOPHBS30eEnroll2ESO DO
	 	INNER JOIN PersonCoverage50 AS PC		
			ON 	PC.[mapJobsID]		=	DO.[mapJobsID]
			AND	PC.[PersonsID]		= 	DO.[PersonsID]
		INNER JOIN camProducts AS PROD		
			ON  PROD.[ProductsID] 	= 	PC.[ProductsID]
			AND	PROD.[EmployerKey]	=	'68'
		INNER JOIN camOptions AS OPT			
			ON  OPT.[ProductsID] 	= 	PC.[ProductsID]
			AND OPT.[OptionsID] 	= 	PC.[OptionsID]
			AND	OPT.[OptOutFlag]	=	0
WHERE	DO.[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR				

SET @varLogMsg = 'Product 77 Mapping'

UPDATE	DO
SET		ProductBAFFCode77 = OPT.[EmployerKey],
		[CoverageBeginDate77] = PC.[CoverageBeginDate],
		[CoverageEndDate77] = PC.[CoverageEndDate]
FROM	DataOutGBOPHBS30eEnroll2ESO DO
	 	INNER JOIN PersonCoverage50 AS PC		
			ON 	PC.[mapJobsID]		=	DO.[mapJobsID]
			AND	PC.[PersonsID]		= 	DO.[PersonsID]
		INNER JOIN camProducts AS PROD		
			ON  PROD.[ProductsID] 	= 	PC.[ProductsID]
			AND	PROD.[EmployerKey]	=	'77'
		INNER JOIN camOptions AS OPT			
			ON  OPT.[ProductsID] 	= 	PC.[ProductsID]
			AND OPT.[OptionsID] 	= 	PC.[OptionsID]
			AND	OPT.[OptOutFlag]	=	0
WHERE	DO.[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		


/*************************************************************************
		Mapping for Class --TD #3401
*************************************************************************/
SET @varLogMsg = 'Mapping for Class'

/*************** 2000 *****************/
UPDATE	DO
SET		Class = '2000'
FROM	DataOutGBOPHBS30eEnroll2ESO DO
		INNER JOIN PersonInfoValue50 PIV50 
			ON PIV50.mapJobsID = DO.mapJobsID
			AND PIV50.PersonsID = DO.PersonsID
			-- TD #3372
			--AND PIV50.InfoField2 = 'Clergy'
			AND PIV50.InfoField2 = 'Lay'
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ProductBAFFCode77] IS NOT NULL
AND		DO.[CoverageEndDate77] IS NULL


/*************** 3000 *****************/
UPDATE	DO
SET		Class = '3000'
FROM	DataOutGBOPHBS30eEnroll2ESO DO
		INNER JOIN PersonInfoValue50 PIV50 
			ON PIV50.mapJobsID = DO.mapJobsID
			AND PIV50.PersonsID = DO.PersonsID
			AND PIV50.InfoField2 = 'Clergy'
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ProductBAFFCode77] IS NOT NULL
AND		DO.[CoverageEndDate77] IS NULL

/*************** 1000 *****************/
UPDATE	DO
SET		Class = '1000'
FROM	DataOutGBOPHBS30eEnroll2ESO DO
WHERE	DO.[mapJobsID] = @intJobsID
AND		((DO.[ProductBAFFCode13] IS NOT NULL) AND (DO.[CoverageEndDate13] IS NULL))
AND		((DO.[ProductBAFFCode6] IS NULL)  OR (DO.[CoverageEndDate6] IS NOT NULL))
AND     ((DO.[ProductBAFFCode68] IS NULL)  OR (DO.[CoverageEndDate68] IS NOT NULL))
AND		((DO.[ProductBAFFCode77] IS NULL) OR (DO.[CoverageEndDate77] IS NOT NULL))

/*************** 1001 *****************/
UPDATE	DO
SET		Class = '1001'
FROM	DataOutGBOPHBS30eEnroll2ESO DO
WHERE	DO.[mapJobsID] = @intJobsID
AND		((DO.[ProductBAFFCode13] IS NOT NULL) AND (DO.[CoverageEndDate13] IS NULL))
AND		(
			((DO.[ProductBAFFCode6] IS NOT NULL) AND (DO.[CoverageEndDate6] IS NULL))
OR      
			((DO.[ProductBAFFCode68] IS NOT NULL) AND (DO.[CoverageEndDate68] IS NULL))
		)
AND		((DO.[ProductBAFFCode77] IS NULL) OR (DO.[CoverageEndDate77] IS NOT NULL))

/*************** 0001 *****************/
UPDATE	DO
SET		Class = '0001'
FROM	DataOutGBOPHBS30eEnroll2ESO DO
WHERE	DO.[mapJobsID] = @intJobsID
AND		(
			((DO.[ProductBAFFCode13] IS NOT NULL) AND (DO.[CoverageEndDate13] IS NOT NULL))
OR
			(DO.[ProductBAFFCode13] IS NULL) 
		)		
AND		(
			((DO.[ProductBAFFCode6] IS NOT NULL) AND (DO.[CoverageEndDate6] IS NULL))
OR      
			((DO.[ProductBAFFCode68] IS NOT NULL) AND (DO.[CoverageEndDate68] IS NULL))
		)

AND		((DO.[ProductBAFFCode77] IS NULL) OR (DO.[ProductBAFFCode77] IS NOT NULL AND DO.[CoverageEndDate77] IS NOT NULL))

	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		

/*************************************************************************
		Mapping for Effective Date
*************************************************************************/
SET @varLogMsg = 'Mapping for Effective Date'

UPDATE	DO
SET		EffectiveDate = PC.[CoverageBeginDate]
FROM	DataOutGBOPHBS30eEnroll2ESO DO
	 	INNER JOIN PersonCoverage50 AS PC		
			ON 	PC.[mapJobsID]		=	DO.[mapJobsID]
			AND	PC.[PersonsID]		= 	DO.[PersonsID]
		INNER JOIN camProducts AS PROD		
			ON  PROD.[ProductsID] 	= 	PC.[ProductsID]
			AND	PROD.[EmployerKey]	=	'13'
		INNER JOIN camOptions AS OPT			
			ON  OPT.[ProductsID] 	= 	PC.[ProductsID]
			AND OPT.[OptionsID] 	= 	PC.[OptionsID]
			AND	OPT.[OptOutFlag]	=	0
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[Class] = '1000'

	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		

/*************************************************************************
		Spouse Product Mapping
*************************************************************************/
SET @varLogMsg = 'Spouse Product Mapping'


UPDATE	DO
SET		[SpouseFirstName] = D.[FirstName],
		[SpouseGDR] = D.[eeGenderID],
		[SpouseDOB] = D.[DateOfBirth],
		[SpouseCoverage] = 'Y'
FROM	DataOutGBOPHBS30eEnroll2ESO DO
	 	INNER JOIN PersonCoverage50 AS PC		
			ON 	PC.[mapJobsID]		=	DO.[mapJobsID]
			AND	PC.[PersonsID]		= 	DO.[PersonsID]
			AND PC.[CoverageEndDate] IS NULL
		INNER JOIN camProducts AS PROD		
			ON  PROD.[ProductsID] 	= 	PC.[ProductsID]
			AND	PROD.[EmployerKey]	=	'15'
		INNER JOIN camOptions AS OPT			
			ON  OPT.[ProductsID] 	= 	PC.[ProductsID]
			AND OPT.[OptionsID] 	= 	PC.[OptionsID]
			AND	OPT.[OptOutFlag]	=	0
		INNER JOIN Dependents50 D
			ON	D.[PersonsID] 		=	DO.[PersonsID]
			AND	D.[eeDependentRelationID]	=	2 --Spouse only TD #3494
WHERE	DO.[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		
	
/*************************************************************************
		Child Product Mapping
*************************************************************************/
SET @varLogMsg = 'Child Product Mapping'


UPDATE	DO
SET		[ChildCoverage] = 'Y'
FROM	DataOutGBOPHBS30eEnroll2ESO DO
	 	INNER JOIN PersonCoverage50 AS PC		
			ON 	PC.[mapJobsID]		=	DO.[mapJobsID]
			AND	PC.[PersonsID]		= 	DO.[PersonsID]
			AND PC.[CoverageEndDate] IS NULL
		INNER JOIN camProducts AS PROD		
			ON  PROD.[ProductsID] 	= 	PC.[ProductsID]
			AND	PROD.[EmployerKey]	=	'17'
		INNER JOIN camOptions AS OPT			
			ON  OPT.[ProductsID] 	= 	PC.[ProductsID]
			AND OPT.[OptionsID] 	= 	PC.[OptionsID]
			AND	OPT.[OptOutFlag]	=	0
		-- TD #3375
		--INNER JOIN Dependents50 D
		--	ON	D.[PersonsID] 		=	DO.[PersonsID]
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


/*************************************************************************
BUSINESS RULE
*************************************************************************/

SET @varLogMsg = 'Business Rules'

--EXEC sp_br_ReplaceField 		@intEmployersID, @intJobsID, 'DataOutActivisionC09ADPFSAEI', 'SocialSecurity', '-', '', 0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutGBOPHBS30eEnroll2ESO', 'DOH',	101, 	0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutGBOPHBS30eEnroll2ESO', 'SignatureDate',	101, 	0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutGBOPHBS30eEnroll2ESO', 'EffectiveDate',	101, 	0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutGBOPHBS30eEnroll2ESO', 'PayrollDeductionStartDate',	101, 	0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutGBOPHBS30eEnroll2ESO', 'TobaccoChangeDate',	101, 	0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutGBOPHBS30eEnroll2ESO', 'DOB',	101, 	0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutGBOPHBS30eEnroll2ESO', 'SpouseDOB',	101, 	0

EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutGBOPHBS30eEnroll2ESO', 'CoverageBeginDate6',	101, 	0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutGBOPHBS30eEnroll2ESO', 'CoverageBeginDate13',	101, 	0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutGBOPHBS30eEnroll2ESO', 'CoverageBeginDate15',	101, 	0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutGBOPHBS30eEnroll2ESO', 'CoverageBeginDate17',	101, 	0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutGBOPHBS30eEnroll2ESO', 'CoverageBeginDate68',	101, 	0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutGBOPHBS30eEnroll2ESO', 'CoverageBeginDate77',	101, 	0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutGBOPHBS30eEnroll2ESO', 'CoverageEndDate6',	101, 	0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutGBOPHBS30eEnroll2ESO', 'CoverageEndDate13',	101, 	0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutGBOPHBS30eEnroll2ESO', 'CoverageEndDate15',	101, 	0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutGBOPHBS30eEnroll2ESO', 'CoverageEndDate17',	101, 	0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutGBOPHBS30eEnroll2ESO', 'CoverageEndDate68',	101, 	0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutGBOPHBS30eEnroll2ESO', 'CoverageEndDate77',	101, 	0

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

		/*************************************************************************
				Termination Date and Term Reason Logic 
		*************************************************************************/	
		
		/*************************************************************************
				Send Term Date when eePersonStatusID = 1
		*************************************************************************/	
		SET @varLogMsg = 'Send Term Date when eePersonStatusID = 1'

		UPDATE	DO
		SET		[TermDate]		=	 P.[TerminationDate],
				[TermReason]	=	'TE'
		FROM	DataOutGBOPHBS30eEnroll2ESO DO
				INNER JOIN Persons50 AS P		
					ON 	P.[mapJobsID]		=	DO.[mapJobsID]
					AND	P.[PersonsID]		= 	DO.[PersonsID]
					AND P.[eePersonStatusID]=	'1'
					AND ISNULL(DO.[ActionFlag],'') = 'T'
		WHERE	DO.[mapJobsID] = @intJobsID
	
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1
		
		/*************************************************************************
				Send Term Date when eePersonStatusID = 2
		*************************************************************************/	
		SET @varLogMsg = 'Send Term Date when eePersonStatusID = 2'

		UPDATE	DO
		SET		[TermDate] = P.[DeathDate],
				[TermReason]	=	'DT'
		FROM	DataOutGBOPHBS30eEnroll2ESO DO
				INNER JOIN Persons50 AS P		
					ON 	P.[mapJobsID]		=	DO.[mapJobsID]
					AND	P.[PersonsID]		= 	DO.[PersonsID]
					AND P.[eePersonStatusID]=	'2'
					AND ISNULL(DO.[ActionFlag],'') = 'T'
		WHERE	DO.[mapJobsID] = @intJobsID
	
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1
		
		/*************************************************************************
				Send Term Date when eePersonStatusID = 14 and eeClassID = 12
				TD #3480 - use max date of 6, 13, 68
		*************************************************************************/	
		SET @varLogMsg = 'Send Term Date when eePersonStatusID = 14 and eeClassID = 12'

		UPDATE	DO
		SET		[termdate] = PC.[CoverageEndDate],
				[TermReason]	=	'IN'
		FROM	DataOutGBOPHBS30eEnroll2ESO DO
				INNER JOIN Persons50 AS P		
					ON 	P.[mapJobsID]		=	DO.[mapJobsID]
					AND	P.[PersonsID]		= 	DO.[PersonsID]
					AND P.[eePersonStatusID]	IN ('4','20','14')  --TD #3790
					AND P.[eeClassID]		=	'12'
				INNER JOIN PersonCoverage50 AS PC		
					ON 	PC.[mapJobsID]		=	DO.[mapJobsID]
					AND	PC.[PersonsID]		= 	DO.[PersonsID]
					AND PC.[CoverageEndDate] IS NOT NULL
				INNER JOIN camProducts AS PROD		
					ON  PROD.[ProductsID] 	= 	PC.[ProductsID]
					AND	PROD.[EmployerKey]	=	'13'
		WHERE	DO.[mapJobsID] = @intJobsID
				AND ISNULL(DO.[ActionFlag],'') IS NOT NULL
				AND DO.[TermDate] IS NULL

		UPDATE	DO
		SET		[TermDate] = --PC.[CoverageEndDate],
				dbo.mapMaxDate(DO.[TermDate], PC.[CoverageEndDate]),
				[TermReason]	=	'IN'
		FROM	DataOutGBOPHBS30eEnroll2ESO DO
				INNER JOIN Persons50 AS P		
					ON 	P.[mapJobsID]		=	DO.[mapJobsID]
					AND	P.[PersonsID]		= 	DO.[PersonsID]
					AND P.[eePersonStatusID]	IN ('4','20','14')    --TD #3790
					AND P.[eeClassID]		=	'12'
				INNER JOIN PersonCoverage50 AS PC		
					ON 	PC.[mapJobsID]		=	DO.[mapJobsID]
					AND	PC.[PersonsID]		= 	DO.[PersonsID]
					AND PC.[CoverageEndDate] IS NOT NULL
				INNER JOIN camProducts AS PROD		
					ON  PROD.[ProductsID] 	= 	PC.[ProductsID]
					AND	PROD.[EmployerKey]	=	'6'
		WHERE	DO.[mapJobsID] = @intJobsID
				AND ISNULL(DO.[ActionFlag],'')  IS NOT NULL
				AND DO.[TermDate] IS NULL
	
		UPDATE	DO
		SET		[TermDate] = --PC.[CoverageEndDate],
				dbo.mapMaxDate(DO.[TermDate], PC.[CoverageEndDate]),
				[TermReason]	=	'IN'
		FROM	DataOutGBOPHBS30eEnroll2ESO DO
				INNER JOIN Persons50 AS P		
					ON 	P.[mapJobsID]		=	DO.[mapJobsID]
					AND	P.[PersonsID]		= 	DO.[PersonsID]
					AND P.[eePersonStatusID]	IN ('4','20','14')    --TD #3790
					AND P.[eeClassID]		=	'12'
				INNER JOIN PersonCoverage50 AS PC		
					ON 	PC.[mapJobsID]		=	DO.[mapJobsID]
					AND	PC.[PersonsID]		= 	DO.[PersonsID]
					AND PC.[CoverageEndDate] IS NOT NULL
				INNER JOIN camProducts AS PROD		
					ON  PROD.[ProductsID] 	= 	PC.[ProductsID]
					AND	PROD.[EmployerKey]	=	'68'
		WHERE	DO.[mapJobsID] = @intJobsID
				AND ISNULL(DO.[ActionFlag],'')  IS NOT NULL
				AND DO.[TermDate] IS NULL
	
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1
		
		/*************************************************************************
				Send Term Date when eePersonStatusID = 2 - TD #3401 Retired
		*************************************************************************/	
		SET @varLogMsg = 'Send Term Date when eePersonStatusID = 3 RT'

		UPDATE	DO
		SET		[TermDate] = P.[RetirementDate],
				[TermReason]	=	'RT'
		FROM	DataOutGBOPHBS30eEnroll2ESO DO
				INNER JOIN Persons50 AS P		
					ON 	P.[mapJobsID]		=	DO.[mapJobsID]
					AND	P.[PersonsID]		= 	DO.[PersonsID]
					AND P.[eePersonStatusID]=	'3'
					AND P.[eeClassID]		NOT IN ('31','34')
					AND ISNULL(DO.[ActionFlag],'') = 'T'
		WHERE	DO.[mapJobsID] = @intJobsID
	
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1
		
		
		/*************************************************************************
									Format Term Date 
		*************************************************************************/				
		
		EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutGBOPHBS30eEnroll2ESO', 'TermDate',	101, 	0
		

		/*************************************************************************
				Change Type QC #3790
		*************************************************************************/
		SET @varLogMsg = 'Change Type'

		UPDATE	DO
		SET		[ChangeType] = 'SALARY'
		FROM	DataOutGBOPHBS30eEnroll2ESO DO
				INNER JOIN ArchiveDataOutGBOPHBS30eEnroll2ESO AS ADO		
					ON 	ADO.[mapJobsID]		=	DO.[mapJobsID]
					AND	ADO.[PersonsID]		= 	DO.[PersonsID]
					AND	ADO.[Salary]		<>	DO.[Salary]
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ActionFlag] = 'C'

		UPDATE	DO
		SET		[ChangeType] = 'DEP COVERAGE'
		FROM	DataOutGBOPHBS30eEnroll2ESO DO
				INNER JOIN ArchiveDataOutGBOPHBS30eEnroll2ESO AS ADO		
					ON 	ADO.[mapJobsID]		=	DO.[mapJobsID]
					AND	ADO.[PersonsID]		= 	DO.[PersonsID]
					AND	((ADO.[SpouseCoverage]			<>	DO.[SpouseCoverage]) OR 
						(ADO.[ChildCoverage]			<>	DO.[ChildCoverage]))
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ActionFlag] = 'C'

		UPDATE	DO
		SET		[ChangeType] = 'CLASS'
		FROM	DataOutGBOPHBS30eEnroll2ESO DO
				INNER JOIN ArchiveDataOutGBOPHBS30eEnroll2ESO AS ADO		
					ON 	ADO.[mapJobsID]		=	DO.[mapJobsID]
					AND	ADO.[PersonsID]		= 	DO.[PersonsID]
					AND	ADO.[Class]			<>	DO.[Class]
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ActionFlag] = 'C'

		UPDATE	DO
		SET		[ChangeType] = 'NEW'
		FROM	DataOutGBOPHBS30eEnroll2ESO DO
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ActionFlag] = 'N'

		UPDATE	DO
		SET		[ChangeType] = 'TERM'
		FROM	DataOutGBOPHBS30eEnroll2ESO DO
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ActionFlag] = 'T'
		--AND		DO.[TermReason] IN('TE','TR','DT')  -- QC #96246 - TAB	
		AND		DO.[TermReason] IN('TE','RT','DT')  -- QC #96246 - RWC (Changed 'TR' to 'RT')

		UPDATE	DO
		SET		[ChangeType] = 'INELIGIBLE'
		FROM	DataOutGBOPHBS30eEnroll2ESO DO
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[TermReason] = 'IN'
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		

		/*************************************************************************
				Effective Date Logic - New records
		*************************************************************************/
		SET @varLogMsg = 'Effective Date Logic - New records - Class = 1000'


		UPDATE	DO
		SET		[EffectiveDate] = PC.[CoverageBeginDate]
		FROM	DataOutGBOPHBS30eEnroll2ESO DO
				INNER JOIN PersonCoverage50 AS PC		
					ON 	PC.[mapJobsID]		=	DO.[mapJobsID]
					AND	PC.[PersonsID]		= 	DO.[PersonsID]
				INNER JOIN camProducts AS PROD		
					ON  PROD.[ProductsID] 	= 	PC.[ProductsID]
					AND	PROD.[EmployerKey]	=	'13'
				INNER JOIN camOptions AS OPT			
					ON  OPT.[ProductsID] 	= 	PC.[ProductsID]
					AND OPT.[OptionsID] 	= 	PC.[OptionsID]
					AND	OPT.[OptOutFlag]	=	0
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[Class] = '1000'
		AND		DO.[ActionFlag] = 'N'
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		


		SET @varLogMsg = 'Effective Date Logic - New records - Class = 1001'

		CREATE TABLE #tmpCBD
			(
				PersonsID			int,
				CoverageBeginDate	smalldatetime
			)
		
		INSERT INTO #tmpCBD
		SELECT 	DO.PersonsID, max(PC.[CoverageBeginDate])
		FROM	DataOutGBOPHBS30eEnroll2ESO DO
				INNER JOIN PersonCoverage50 AS PC		
					ON 	PC.[mapJobsID]		=	DO.[mapJobsID]
					AND	PC.[PersonsID]		= 	DO.[PersonsID]
				INNER JOIN camProducts AS PROD		
					ON  PROD.[ProductsID] 	= 	PC.[ProductsID]
					AND	PROD.[EmployerKey]	in ('13','6','68')
				INNER JOIN camOptions AS OPT			
					ON  OPT.[ProductsID] 	= 	PC.[ProductsID]
					AND OPT.[OptionsID] 	= 	PC.[OptionsID]
					AND	OPT.[OptOutFlag]	=	0
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[Class] = '1001'
		AND		DO.[ActionFlag] = 'N'
		GROUP BY DO.PersonsID

		UPDATE DO
		SET		[EffectiveDate] = tPC.[CoverageBeginDate]
		FROM	DataOutGBOPHBS30eEnroll2ESO DO
				INNER JOIN #tmpCBD tPC		
					ON	tPC.[PersonsID]		= 	DO.[PersonsID]
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[Class] = '1001'
		AND		DO.[ActionFlag] = 'N'

		DROP TABLE #tmpCBD


		SET @varLogMsg = 'Effective Date Logic - New records - Class = 0001'

		CREATE TABLE #tmpCBD1
			(
				PersonsID			int,
				CoverageBeginDate	smalldatetime
			)
		
		INSERT INTO #tmpCBD1
		SELECT 	DO.PersonsID, max(PC.[CoverageBeginDate])
		FROM	DataOutGBOPHBS30eEnroll2ESO DO
				INNER JOIN PersonCoverage50 AS PC		
					ON 	PC.[mapJobsID]		=	DO.[mapJobsID]
					AND	PC.[PersonsID]		= 	DO.[PersonsID]
				INNER JOIN camProducts AS PROD		
					ON  PROD.[ProductsID] 	= 	PC.[ProductsID]
					AND	PROD.[EmployerKey]	in ('6','68')
				INNER JOIN camOptions AS OPT			
					ON  OPT.[ProductsID] 	= 	PC.[ProductsID]
					AND OPT.[OptionsID] 	= 	PC.[OptionsID]
					AND	OPT.[OptOutFlag]	=	0
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[Class] = '0001'
		AND		DO.[ActionFlag] = 'N'
		GROUP BY DO.PersonsID
		
		UPDATE DO
		SET		[EffectiveDate] = tPC.[CoverageBeginDate]
		FROM	DataOutGBOPHBS30eEnroll2ESO DO
				INNER JOIN #tmpCBD1 tPC		
					ON	tPC.[PersonsID]		= 	DO.[PersonsID]
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[Class] = '0001'
		AND		DO.[ActionFlag] = 'N'

		DROP TABLE #tmpCBD1

			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		

		SET @varLogMsg = 'Effective Date Logic - New records - Class = 2000 or 3000'

		UPDATE	DO
		SET		[EffectiveDate] = PC.[CoverageBeginDate]
		FROM	DataOutGBOPHBS30eEnroll2ESO DO
				INNER JOIN PersonCoverage50 AS PC		
					ON 	PC.[mapJobsID]		=	DO.[mapJobsID]
					AND	PC.[PersonsID]		= 	DO.[PersonsID]
				INNER JOIN camProducts AS PROD		
					ON  PROD.[ProductsID] 	= 	PC.[ProductsID]
					AND	PROD.[EmployerKey]	= '77'
				INNER JOIN camOptions AS OPT			
					ON  OPT.[ProductsID] 	= 	PC.[ProductsID]
					AND OPT.[OptionsID] 	= 	PC.[OptionsID]
					AND	OPT.[OptOutFlag]	=	0
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[Class] in ('2000','3000')
		AND		DO.[ActionFlag] = 'N'
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		


		/*************************************************************************
				Effective Date Logic - Term records 
		*************************************************************************/

		SET @varLogMsg = 'Effective Date Logic - TERM'
			UPDATE	DO
			SET		[EffectiveDate] = CASE P.[eePersonStatusID] 
											WHEN '1' THEN P.[TerminationDate]
											WHEN '2' THEN P.[DeathDate]
											WHEN '3' THEN P.[RetirementDate]
									  END
			FROM	DataOutGBOPHBS30eEnroll2ESO DO
				INNER JOIN Persons50 AS P		
					ON 	P.[mapJobsID]		=	DO.[mapJobsID]
					AND	P.[PersonsID]		= 	DO.[PersonsID]
					AND P.[eePersonStatusID]	IN ('1','2','3') 
			WHERE	DO.[mapJobsID] = @intJobsID
			AND		DO.[ActionFlag] = 'T'
			AND		DO.[ChangeType] = 'TERM'

			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		
	

		/*************************************************************************
				Effective Date Logic - Ineligible records 
		*************************************************************************/

		SET @varLogMsg = 'Effective Date Logic - INELIGIBLE'

		CREATE TABLE #tmpCBD2
			(
				PersonsID			int,
				CoverageEndDate	smalldatetime
			)
		
		INSERT INTO #tmpCBD2
		SELECT 	DO.PersonsID, max(PC.[CoverageEndDate])
		FROM	DataOutGBOPHBS30eEnroll2ESO DO
				INNER JOIN PersonCoverage50 AS PC		
					ON 	PC.[mapJobsID]		=	DO.[mapJobsID]
					AND	PC.[PersonsID]		= 	DO.[PersonsID]
				INNER JOIN camProducts AS PROD		
					ON  PROD.[ProductsID] 	= 	PC.[ProductsID]
					AND	PROD.[EmployerKey]	in ('13','6','68','77')
				INNER JOIN camOptions AS OPT			
					ON  OPT.[ProductsID] 	= 	PC.[ProductsID]
					AND OPT.[OptionsID] 	= 	PC.[OptionsID]
--					AND	OPT.[OptOutFlag]	=	0
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ChangeType] = 'INELIGIBLE'
		AND		DO.[ActionFlag] = 'C'
		GROUP BY DO.PersonsID

		UPDATE DO
		SET		[EffectiveDate] = tPC.[CoverageEndDate]
		FROM	DataOutGBOPHBS30eEnroll2ESO DO
				INNER JOIN #tmpCBD2 tPC		
					ON	tPC.[PersonsID]		= 	DO.[PersonsID]
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ChangeType] = 'INELIGIBLE'
		AND		DO.[ActionFlag] = 'C'

		DROP TABLE #tmpCBD2
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		

		/*************************************************************************
				Effective Date Logic - Class records 
		*************************************************************************/

		SET @varLogMsg = 'Effective Date Logic - CLASS'
		CREATE TABLE #tmpCBD3
			(
				PersonsID			int,
				CoverageBeginDate	smalldatetime
			)
		
		INSERT INTO #tmpCBD3
		SELECT 	DO.PersonsID, max(PC.[CoverageBeginDate])
		FROM	DataOutGBOPHBS30eEnroll2ESO DO
				INNER JOIN PersonCoverage50 AS PC		
					ON 	PC.[mapJobsID]		=	DO.[mapJobsID]
					AND	PC.[PersonsID]		= 	DO.[PersonsID]
				INNER JOIN camProducts AS PROD		
					ON  PROD.[ProductsID] 	= 	PC.[ProductsID]
					AND	PROD.[EmployerKey]	in ('13','6','68','77')
				INNER JOIN camOptions AS OPT			
					ON  OPT.[ProductsID] 	= 	PC.[ProductsID]
					AND OPT.[OptionsID] 	= 	PC.[OptionsID]
--					AND	OPT.[OptOutFlag]	=	0
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ChangeType] = 'CLASS'
		AND		DO.[ActionFlag] = 'C'
		GROUP BY DO.PersonsID

		UPDATE DO
		SET		[EffectiveDate] = tPC.[CoverageBeginDate]
		FROM	DataOutGBOPHBS30eEnroll2ESO DO
				INNER JOIN #tmpCBD3 tPC		
					ON	tPC.[PersonsID]		= 	DO.[PersonsID]
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ChangeType] = 'CLASS'
		AND		DO.[ActionFlag] = 'C'

		DROP TABLE #tmpCBD3
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		

		/*************************************************************************
				Effective Date Logic - Dep Coverage records 
		*************************************************************************/

		SET @varLogMsg = 'Effective Date Logic - DEP COVERAGE'
		CREATE TABLE #tmpCBD4
			(
				PersonsID			int,
				CoverageBeginDate	smalldatetime
			)
			
		-- QC #96246 - TAB	
		CREATE TABLE #tmpCBD41
			(
				PersonsID			int,
				CoverageBeginDate	smalldatetime
			)
		
		INSERT INTO #tmpCBD4
		SELECT 	DO.PersonsID, max(PC.[CoverageBeginDate])
		FROM	DataOutGBOPHBS30eEnroll2ESO DO
				INNER JOIN PersonCoverage50 AS PC		
					ON 	PC.[mapJobsID]		=	DO.[mapJobsID]
					AND	PC.[PersonsID]		= 	DO.[PersonsID]
				INNER JOIN camProducts AS PROD		
					ON  PROD.[ProductsID] 	= 	PC.[ProductsID]
					AND	PROD.[EmployerKey]	in ('15','17')
				INNER JOIN camOptions AS OPT			
					ON  OPT.[ProductsID] 	= 	PC.[ProductsID]
					AND OPT.[OptionsID] 	= 	PC.[OptionsID]
--					AND	OPT.[OptOutFlag]	=	0
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ChangeType] = 'DEP COVERAGE'
		AND		DO.[ActionFlag] = 'C'
		GROUP BY DO.PersonsID
		UNION ALL
		SELECT 	DO.PersonsID, max(PC.[CoverageEndDate])
		FROM	DataOutGBOPHBS30eEnroll2ESO DO
				INNER JOIN PersonCoverage50 AS PC		
					ON 	PC.[mapJobsID]		=	DO.[mapJobsID]
					AND	PC.[PersonsID]		= 	DO.[PersonsID]
				INNER JOIN camProducts AS PROD		
					ON  PROD.[ProductsID] 	= 	PC.[ProductsID]
					AND	PROD.[EmployerKey]	in ('15','17')
				INNER JOIN camOptions AS OPT			
					ON  OPT.[ProductsID] 	= 	PC.[ProductsID]
					AND OPT.[OptionsID] 	= 	PC.[OptionsID]
--					AND	OPT.[OptOutFlag]	=	0
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ChangeType] = 'DEP COVERAGE'
		AND		DO.[ActionFlag] = 'C'
		GROUP BY DO.PersonsID
		
		-- QC #96246 - TAB
		
		INSERT INTO #tmpCBD41
		select PersonsID, max(CoverageBeginDate) From #tmpCBD4 Group By PersonsID Order By PersonsID

		UPDATE DO
		SET		[EffectiveDate] = tPC.[CoverageBeginDate]
		FROM	DataOutGBOPHBS30eEnroll2ESO DO
				INNER JOIN #tmpCBD41 tPC		
					ON	tPC.[PersonsID]		= 	DO.[PersonsID]
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ChangeType] = 'DEP COVERAGE'
		AND		DO.[ActionFlag] = 'C'
		
		


		DROP TABLE #tmpCBD4
		DROP TABLE #tmpCBD41
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		

		/*************************************************************************
				Effective Date Logic - Salary 
		*************************************************************************/

		SET @varLogMsg = 'Effective Date Logic - SALARY'
			UPDATE	DO
			SET		[EffectiveDate] = 
						CASE 	WHEN CAST(PSV.[DataChangeDate] AS DATETIME) > CAST(DO.[EffectiveDate] AS DATETIME) THEN PSV.[DataChangeDate] 
								ELSE DO.[EffectiveDate]
						END
			FROM	DataOutGBOPHBS30eEnroll2ESO DO
				INNER JOIN Persons50 AS P		
					ON 	P.[mapJobsID]		=	DO.[mapJobsID]
					AND	P.[PersonsID]		= 	DO.[PersonsID]
				INNER JOIN PersonSalaryValue50 AS PSV
					ON 	PSV.[mapJobsID]		=	DO.[mapJobsID]
					AND	PSV.[PersonsID]		= 	DO.[PersonsID]
			WHERE	DO.[mapJobsID] = @intJobsID
			AND		DO.[ActionFlag] = 'C'
			AND		DO.[ChangeType] = 'SALARY'

			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		

		/*************************************************************************
				Effective Date Logic - Other records 
		*************************************************************************/

		SET @varLogMsg = 'Effective Date Logic - OTHER'
			UPDATE	DO
			SET		[EffectiveDate] = 
						CASE 	WHEN CAST(P.[DataChangeDate] AS DATETIME) > CAST(DO.[EffectiveDate] AS DATETIME) THEN P.[DataChangeDate] 
								ELSE DO.[EffectiveDate]
						END
			FROM	DataOutGBOPHBS30eEnroll2ESO DO
				INNER JOIN Persons50 AS P		
					ON 	P.[mapJobsID]		=	DO.[mapJobsID]
					AND	P.[PersonsID]		= 	DO.[PersonsID]
			WHERE	DO.[mapJobsID] = @intJobsID
			AND		DO.[ActionFlag] = 'C'
			AND		DO.[ChangeType] = 'OTHER'

			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		

		/*************************************************************************
				EFFECTIVE DATE
				Dependent Coverage changes - RWC MODS 3/23/2009
		*************************************************************************/
				

		/*************************************************************************
				Division Change Logic - Division 
		*************************************************************************/				

		SET @varLogMsg = 'Division Change Logic - Division'

		UPDATE	DO
		SET		[PriDiv] = ADO.[Division]
		FROM	DataOutGBOPHBS30eEnroll2ESO DO
				INNER JOIN ArchiveDataOutGBOPHBS30eEnroll2ESO AS ADO		
					ON 	ADO.[mapJobsID]		=	DO.[mapJobsID]
					AND	ADO.[PersonsID]		= 	DO.[PersonsID]
					AND	ADO.[Division]		<>	DO.[Division]
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ActionFlag] = 'C'

			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
				

		/*************************************************************************
			TD #3372
			All Remaining demographic changes - use file run date for effective date
		*************************************************************************/
		SET @varLogMsg = 'All Remaining demographic changes - use file run date for effective date'

		UPDATE	DO
		SET		[EffectiveDate] = getdate()
		FROM	DataOutGBOPHBS30eEnroll2ESO DO
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[EffectiveDate] IS NULL
		AND		DO.[ActionFlag] = 'C'
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	
			


		/*************************************************************************
				SSN Change TD #3401
		*************************************************************************/

		SET @varLogMsg = 'SSN Change Logic '

		UPDATE	DO
		SET		[NewMemberID] = DO.[MemberID]
		FROM	DataOutGBOPHBS30eEnroll2ESO DO
				INNER JOIN ArchiveDataOutGBOPHBS30eEnroll2ESO AS ADO		
					ON 	ADO.[mapJobsID]		=	DO.[mapJobsID]
					AND	ADO.[PersonsID]		= 	DO.[PersonsID]
					AND	ADO.[MemberID]		<>	DO.[MemberID]
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ActionFlag] = 'C'

		UPDATE	DO
		SET		[MemberID] = ADO.[MemberID]
		FROM	DataOutGBOPHBS30eEnroll2ESO DO
				INNER JOIN ArchiveDataOutGBOPHBS30eEnroll2ESO AS ADO		
					ON 	ADO.[mapJobsID]		=	DO.[mapJobsID]
					AND	ADO.[PersonsID]		= 	DO.[PersonsID]
					AND	ADO.[MemberID]		<>	DO.[MemberID]
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ActionFlag] = 'C'

			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		
		/*************************************************************************
			Get Job Registry Key Value for SendTermsOnce	- TD #3395
		*************************************************************************/
	
		EXEC	sp_mapGetDBRegValue @intEmployersID, 
									@intJobsID, 
									'SendTermsOnce',
									@vcRegValue OUTPUT
		
		IF(@vcRegValue = '1')
		BEGIN
			SET @varLogMsg = 'Error #99 - Error records sent previously'

			UPDATE	DO
			SET		DO.[ErrorFlag] = '99'
			FROM	DataOutGBOPHBS30eEnroll2ESO DO
					INNER JOIN ArchiveDataOutGBOPHBS30eEnroll2ESO ADO
						ON 	DO.[mapJobsID] 	= ADO.[mapJobsID]
						AND DO.[PersonsID] 	= ADO.[PersonsID]
			WHERE	DO.[mapJobsID] = 1283
			AND		DO.[ErrorFlag] IS NULL
			AND ISNULL(DO.[ActionFlag],'') = 'T'
			AND ISNULL(ADO.[ActionFlag],'') = 'T'
				EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		

		END	

		/**********************************************************************************************	
				Set Coverage End Date for termed records
		**********************************************************************************************/
		/*
		DECLARE	@varValue	varchar(255)
		SET		@varValue = CAST(GETDATE() as varchar)
		
		EXEC sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
									@intJobsID 				= @intJobsID,
									@varTableName			= 'DataOutActivisionC09ADPFSAED',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'HealthCareIneligibleDate',
									@intCoverageDate		= 1,
									@varCampusVersionTable	= '50',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= '19',
									@varDateForNulls		= @varValue,
									@intConvertDateFormat	= 999

		*/
		/**********************************************************************************************	
				Update Demographic Information from Campus for Records added back
				from the Archive data table.
		**********************************************************************************************/
		
		/*
		
		
		UPDATE	DO
		SET		[LastName] = P.[LastName],
				[FirstName] = P.[FirstName]
				.
				.
				.
		FROM	DataOutXXX DO
				INNER JOIN Persons P
					ON P.[mapJobsID] = DO.[mapJobsID]
					ON P.[PersonsID] = DO.[PersonsID]
		WHERE	DO.[mapJobsID] = @intJobsID
		
		
		
		*/
		
		
		/**********************************************************************************************	
				Do not send term
		**********************************************************************************************/
			
		/*
		EXEC sp_br_DoNotSendTerm	@intJobsID,
									@vcTableName	= 'DataOUTxxx',
									@vcColumnName	= 'Fieldxxx',
									@intTimeOrDays	= 0
		*/
		
		IF @@ERROR != 0 
		BEGIN
			SET		@intError = 10
			GOTO 	ERRORHANDLER
		END
		
		SET @varLogMsg = 'Track Changes Logic'

		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1

	END
	

/*************************************************************************
	Date Formatting for Terms added back (if needed)
*************************************************************************/
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutGBOPHBS30eEnroll2ESO', 'EffectiveDate',	101, 	0

/*
SET @varLogMsg = 'Term add-back Formatting'

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Term add-back Formatting'
*/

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