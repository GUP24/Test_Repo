CREATE PROCEDURE [Stage].[sp_JobLogic_Sapient_C04_Monthly_LifeLTD_Unum_AUDIT]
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
Purpose :	This Proc will run Job specific logic for the Proprietary data
			feed from Sapient to Unum 

Inputs  :   EmployersID
			JobID
			LoadLogID
			TestMode
			AuditMode
			TrackChanges
		
Returns :   None

Authors	:	Hung Bui		08/22/2002

History:	Hung Bui		08/22/2002	Created
			Hung Bui		09/17/2002	Modified
										Changed date format to mm-dd-yyyy (110)
			Hung Bui		04/21/2003	Mofified
										AssignmentDate added to Record Layout in Column BM for 5.0 update
			Hung Bui		06/13/2003	Mofified
										Use ConsolidatedPersCoverage50 table now
			Thuy Bui		10/25/2004	Version 2004.05
										If Benefit Class changes TO 
											BAFF code 3 (PT Ineligible) or 
											6 (Transfer to Foreign Payroll)  or 
											5 (LOA-Unpaid) then IN
			Thuy Bui		11/17/2004	Correct record count in the header table
			Thuy Bui		11/30/2004	Revised by:  Eric Vaughn
										On:  11/29/04
										Details:  Updated record layout to send columns BJ-BK blank and send a value of 
										1000 or blank in column BL depending on which policy number is used on that record.
			Thuy Bui		12/06/2004	Revised by:  Eric Vaughn
										On:  12/06/04
										Details:  Updated record layout to send a value of TE in column AE anytime there’s 
										a term date in AD and none of the other conditions listed for AE are met.
			R.Collins		08/24/2005	Removed TRUNC. and replaced with Delete from
			
Notes:				

Sample:

DECLARE	@intEmployersID		int
DECLARE	@intJobsID			int
DECLARE	@intLogLoadID		int
DECLARE	@intTestMode		int
DECLARE	@intAuditMode		int
DECLARE	@intTrackChanges	int

SET 	@intEmployersID		= 18
SET		@intJobsID 			= 229
SET		@intLogLoadID 		= -1
SET		@intTestMode 		= 1
SET		@intAuditMode		= 0
SET		@intTrackChanges	= 0


EXEC 	[dbo].[sp_JobLogic_Sapient_C04_Monthly_LifeLTD_Unum_AUDIT]	@intEmployersID, 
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
	SET		@intJobsID 			= 229
	SET		@intLogLoadID 		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 0
*/


SET NOCOUNT ON

SET @varStoredProc = 'sp_JobLogic_Sapient_C04_Monthly_LifeLTD_Unum_AUDIT'


/*************************************************************************
CLIENT SPECIFIC TABLES
Move the information to the CLIENT SPECIFIC TABLES
*************************************************************************/
SET @varLogMsg = 'sp_DATAOUT_Sapient_C04_Monthly_Life_LTD_Unum'

exec sp_DATAOUT_Sapient_C04_Monthly_Life_LTD_Unum	@intEmployersID, 
													@intJobsID,
													@intLogLoadID
							


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


/*************************************************************************
		Additional Mapping (if any)
*************************************************************************/



/*************************************************************************
CONVERSION
*************************************************************************/
SET @varLogMsg = 'Conversions'

EXEC sp_Conversion 					@intEmployersID, @intJobsID, 'DataOutSapientC04LifeLTDUnum'
								
	

							
IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg

/*************************************************************************
		Additonal CONVERSION
		If Benefit Class changes TO 
			BAFF code 3 (PT Ineligible) or 
			6 (Transfer to Foreign Payroll)  or 
			5 (LOA-Unpaid) then IN
*************************************************************************/


UPDATE	DO
SET		[ReasonForTermination] = 'IN'
FROM	DataOutSapientC04LifeLTDUnum AS DO
		INNER JOIN Persons50 AS P	ON	P.[mapJobsID]		=	DO.[mapJobsID]
									AND	P.[MapperID]		=	DO.[MapperID]
		INNER JOIN camClasses AS C 	ON 	C.[EmployersID]		=	P.[EmployersID]
									AND	C.[eeClassID]		=	P.[eeClassID]
									AND	C.[EmployerKey]		IN	('3', '5', '6')	
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[TerminationDate] IS NOT NULL



/***********************************************************
		Details:  Updated record layout to send columns BJ-BK blank and send a value of 
		1000 or blank in column BL depending on which policy number is used on that record.
***********************************************************/
UPDATE	DO
SET		[FillerBL] = '1000'
FROM	DataOutSapientC04LifeLTDUnum AS DO
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[PolicyNumber] = '568568'


/***********************************************************
		Revised by:  Eric Vaughn
		On:  12/06/04
		Details:  Updated record layout to send a value of TE in column AE anytime there’s a term date 
		in AD and none of the other conditions listed for AE are met.
***********************************************************/
UPDATE	DO
SET		[ReasonForTermination] = 'TE'
FROM	DataOutSapientC04LifeLTDUnum AS DO
WHERE	DO.[mapJobsID] 				= 	@intJobsID
AND		DO.[TerminationDate] 		IS 	NOT NULL
AND		DO.[ReasonForTermination] 	IS 	NULL

/*************************************************************************
BUSINESS RULE
*************************************************************************/

SET @varLogMsg = 'Business Rules'

EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSapientC04LifeLTDUnum', 'DateOfHire', 						110
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSapientC04LifeLTDUnum', 'TerminationDate', 				110
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSapientC04LifeLTDUnum', 'EEDateOfBirth', 					110
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSapientC04LifeLTDUnum', 'SpouseBirthDate', 				110
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSapientC04LifeLTDUnum', 'SignatureDate', 					110
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSapientC04LifeLTDUnum', 'EffectiveDate', 					110
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSapientC04LifeLTDUnum', 'EEBenefitEffectiveDate', 			110
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSapientC04LifeLTDUnum', 'EEBenefitQualifyingDate', 		110
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSapientC04LifeLTDUnum', 'EEBenefitSignatureDate', 			110
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSapientC04LifeLTDUnum', 'EEBenefitTerminationDate', 		110
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSapientC04LifeLTDUnum', 'SpouseBenefitEffectiveDate', 		110
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSapientC04LifeLTDUnum', 'SpouseBenefitQualifyingDate', 	110
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSapientC04LifeLTDUnum', 'SpouseBenefitSignatureDate', 		110
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSapientC04LifeLTDUnum', 'SpouseBenefitTerminationDate', 	110
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSapientC04LifeLTDUnum', 'ChildBenefitEffectiveDate', 		110
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSapientC04LifeLTDUnum', 'ChildBenefitQualifyingDate', 		110
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSapientC04LifeLTDUnum', 'ChildBenefitSignatureDate', 		110
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSapientC04LifeLTDUnum', 'ChildBenefitTerminationDate', 	110


EXEC sp_br_Roundto2Decimal 		@intEmployersID, @intJobsID, 'DataOutSapientC04LifeLTDUnum', 'Salary'
EXEC sp_br_Roundto2Decimal 		@intEmployersID, @intJobsID, 'DataOutSapientC04LifeLTDUnum', 'EEBenefitSelectionAmount'
EXEC sp_br_Roundto2Decimal 		@intEmployersID, @intJobsID, 'DataOutSapientC04LifeLTDUnum', 'SpouseBenefitSelectionAmount'
EXEC sp_br_Roundto2Decimal 		@intEmployersID, @intJobsID, 'DataOutSapientC04LifeLTDUnum', 'ChildBenefitSelectionAmount'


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
											@vcAdditionalClause	= ' AND ISNULL(B.[PolicyNumber], '''') = ISNULL(A.[PolicyNumber], '''') ',
											@intAddBackTerm		= 1,
											@intAddBackChange	= 0


											
		IF @@ERROR != 0 
			BEGIN
				SET @intError = 10
				GOTO ERRORHANDLER
			END

		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1

		/**********************************************************************************************	
				Set Coverage End Date for termed records
		**********************************************************************************************/
		UPDATE	DO
		SET		[TerminationDate6] = DATEADD(day, -1, PC.[CoverageBeginDate])
		FROM	DataOutSapientC04LifeLTDUnum AS DO
				INNER JOIN ConsolidatedPendingPersCoverage50 AS PC 	ON PC.[PersonsID] = DO.[PersonsID]
				INNER JOIN camProducts AS PROD 						ON PROD.[ProductsID] = PC.[ProductsID]
				INNER JOIN camOptions AS OPT						ON OPT.[OptionsID] = PC.[OptionsID]
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ActionFlag] = 'T'
		AND		DO.[PolicyNumber] = '568567'
		AND		PROD.[EmployerKey] = '6'
		AND		ISNULL(DO.[OptionBAFFCode6], '') != ISNULL(OPT.[EmployerKey], '')
		AND		OPT.[EmployerKey] = '99'
		
									
		
		UPDATE	DO
		SET		[TerminationDate13] = DATEADD(day, -1, PC.[CoverageBeginDate])
		FROM	DataOutSapientC04LifeLTDUnum AS DO
				INNER JOIN ConsolidatedPendingPersCoverage50 AS PC 	ON PC.[PersonsID] = DO.[PersonsID]
				INNER JOIN camProducts AS PROD 						ON PROD.[ProductsID] = PC.[ProductsID]
				INNER JOIN camOptions AS OPT						ON OPT.[OptionsID] = PC.[OptionsID]
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ActionFlag] = 'T'
		AND		DO.[PolicyNumber] = '568567'
		AND		PROD.[EmployerKey] = '13'
		AND		ISNULL(DO.[OptionBAFFCode13], '') != ISNULL(OPT.[EmployerKey], '')
		AND		OPT.[EmployerKey] = '99'
									
		
		UPDATE	DO
		SET		[EEBenefitTerminationDate] = DATEADD(day, -1, PC.[CoverageBeginDate])
		FROM	DataOutSapientC04LifeLTDUnum AS DO
				INNER JOIN ConsolidatedPendingPersCoverage50 AS PC 	ON PC.[PersonsID] = DO.[PersonsID]
				INNER JOIN camProducts AS PROD 						ON PROD.[ProductsID] = PC.[ProductsID]
				INNER JOIN camOptions AS OPT						ON OPT.[OptionsID] = PC.[OptionsID]
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ActionFlag] = 'T'
		AND		DO.[PolicyNumber] = '568568'
		AND		PROD.[EmployerKey] = '14'
		AND		ISNULL(DO.[OptionBAFFCode14], '') != ISNULL(OPT.[EmployerKey], '')
		AND		OPT.[EmployerKey] = '99'
									
		
		UPDATE	DO
		SET		[SpouseBenefitTerminationDate] = DATEADD(day, -1, PC.[CoverageBeginDate])
		FROM	DataOutSapientC04LifeLTDUnum AS DO
				INNER JOIN ConsolidatedPendingPersCoverage50 AS PC 	ON PC.[PersonsID] = DO.[PersonsID]
				INNER JOIN camProducts AS PROD 						ON PROD.[ProductsID] = PC.[ProductsID]
				INNER JOIN camOptions AS OPT						ON OPT.[OptionsID] = PC.[OptionsID]
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ActionFlag] = 'T'
		AND		DO.[PolicyNumber] = '568568'
		AND		PROD.EmployerKey = '16'
		AND		ISNULL(DO.[OptionBAFFCode16], '') != ISNULL(OPT.[EmployerKey], '')
		AND		OPT.[EmployerKey] = '99'
									
		
		UPDATE	DO
		SET		[ChildBenefitTerminationDate] = DATEADD(day, -1, PC.[CoverageBeginDate])
		FROM	DataOutSapientC04LifeLTDUnum AS DO
				INNER JOIN ConsolidatedPendingPersCoverage50 AS PC 	ON PC.[PersonsID] = DO.[PersonsID]
				INNER JOIN camProducts AS PROD 						ON PROD.[ProductsID] = PC.[ProductsID]
				INNER JOIN camOptions AS OPT						ON OPT.[OptionsID] = PC.[OptionsID]
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ActionFlag] = 'T'
		AND		DO.[PolicyNumber] = '568568'
		AND		PROD.EmployerKey = '18'
		AND		ISNULL(DO.[OptionBAFFCode18], '') != ISNULL(OPT.[EmployerKey], '')
		AND		OPT.[EmployerKey] = '99'
									
		
		UPDATE	DO
		SET		[TerminationDate] = [dbo].[mapMaxDate]([TerminationDate6], [TerminationDate13])
		FROM	DataOutSapientC04LifeLTDUnum AS DO
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ActionFlag] = 'T'
		AND		DO.[PolicyNumber] = '568567'
									
		
		/**********************************************************************************************	
				Only send termination record once
		**********************************************************************************************/
		UPDATE	DO
		SET		ErrorFlag = 1
		FROM	DataOutSapientC04LifeLTDUnum AS DO
				INNER JOIN ArchiveDataOutSapientC04LifeLTDUnum AS ADO
					ON 	ADO.[MapperID] 						= 	DO.[MapperID]
					AND	ADO.[PolicyNumber] 					= 	DO.[PolicyNumber]
					AND	ADO.[TerminationDate] 				IS NOT NULL
					AND	ISNULL(ADO.[TerminationDate], '') 	= 	ISNULL(DO.[TerminationDate], '')
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ErrorFlag] IS NULL
		AND		DO.[TerminationDate] IS NOT NULL
		
		
		UPDATE	DO
		SET		ErrorFlag = 1
		FROM	DataOutSapientC04LifeLTDUnum AS DO
				INNER JOIN ArchiveDataOutSapientC04LifeLTDUnumHistory AS ADOH
					ON 	ADOH.[MapperID] 					= 	DO.[MapperID]
					AND	ADOH.[PolicyNumber] 				= 	DO.[PolicyNumber]
					AND	ADOH.[TerminationDate] 				IS NOT NULL
					AND	ISNULL(ADOH.[TerminationDate], '') 	= 	ISNULL(DO.[TerminationDate], '')
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ErrorFlag] IS NULL
		AND		DO.[TerminationDate] IS NOT NULL
		
		
		/**********************************************************************************************	
				Only send termination for detail record
		**********************************************************************************************/
		UPDATE	DO
		SET		ErrorFlag = 2
		FROM	DataOutSapientC04LifeLTDUnum AS DO
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ActionFlag] = 'T'
		AND		DO.[ProcessOrder] != '4'
		AND		DO.[ErrorFlag] IS NULL
		
		
		EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSapientC04LifeLTDUnum', 'TerminationDate', 				110
		EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSapientC04LifeLTDUnum', 'TerminationDate6', 				110
		EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSapientC04LifeLTDUnum', 'TerminationDate13', 				110
		EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSapientC04LifeLTDUnum', 'EEBenefitTerminationDate', 		110
		EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSapientC04LifeLTDUnum', 'SpouseBenefitTerminationDate', 	110
		EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSapientC04LifeLTDUnum', 'ChildBenefitTerminationDate', 	110
		

		
		IF @@ERROR != 0 
		BEGIN
			SET		@intError = 10
			GOTO 	ERRORHANDLER
		END
		
		SET @varLogMsg = 'Track Changes Logic'

		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1

	END
	

/***********************************************************
		Eric Vaughn <evaughn>, 3/14/2005: 
		File looks good except it has terminations on it. According to Sharon's note above this should be a full file 
		without terms. I believe she confirmed this with the carrier last week when she was working on this for me. 
		Also, the filename extension should be .xls instead of .sap for this file. I had that changed on the other job 
		but it didn't get copied when you created this new Audit job.

		Please change the query to pull a full audit w/o terms and run a new test file. Thanks.
***********************************************************/
UPDATE	DO
SET		[ErrorFlag] = 1
FROM	DataOutSapientC04LifeLTDUnum AS DO
WHERE	DO.[mapJobsID] 				= 	@intJobsID
AND		DO.[TerminationDate] 		IS 	NOT NULL	



/*************************************************************************
	 HEADER / TRAILER
*************************************************************************/

DELETE FROM DataOutSapientC04LifeLTDUnumHeader

INSERT	INTO DataOutSapientC04LifeLTDUnumHeader	(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		-- [RecordID],
		[PersonsID],
		[PersonsMapperID],
		[DependentsMapperID],
		[HeaderName],
		[RecordCount],
		[ErrorFlag],
		[ActionFlag] 
		)
		(
		SELECT
				@intEmployersID,					-- [mapEmployersID],
				@intJobsID,							-- [mapJobsID],
				@intLogLoadID,						-- [mapFileLoadLogID],
													-- [RecordID],
				Null,								-- [PersonsID],
				Null,								-- [PersonsMapperID],
				Null,								-- [DependentsMapperID],
				'eEnroll1',							-- [HeaderName],
				(
					SELECT 	CAST(COUNT(*) AS varchar)
					FROM 	DataOutSapientC04LifeLTDUnum 
					WHERE 	[mapJobsID] = @intJobsID
					AND 	(
								[ErrorFlag] IS NULL OR 
								[ErrorFlag] <= 0
							) 
					AND 	(ISNULL([ActionFlag], '') NOT LIKE 'T%') 
					AND		[ProcessOrder] = '4'
				),									-- [RecordCount],
				Null,								-- [ErrorFlag],
				Null								-- [ActionFlag] 
		)




SET @varLogMsg = 'HEADER / TRAILER'	



IF @@ERROR != 0 
			BEGIN
				SET		@intError = 10
				GOTO 	ERRORHANDLER
		END
	

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg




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
