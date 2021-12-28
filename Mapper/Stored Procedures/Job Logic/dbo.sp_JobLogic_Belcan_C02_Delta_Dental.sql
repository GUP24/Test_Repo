CREATE PROCEDURE stage.sp_JobLogic_Belcan_C02_Delta_Dental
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

Authors	:	Thuy Bui		06/26/2006

History:	

Notes:		

Sample:

DECLARE	@intEmployersID		int
DECLARE	@intJobsID			int
DECLARE	@intLogLoadID		int
DECLARE	@intTestMode		int
DECLARE	@intAuditMode		int
DECLARE	@intTrackChanges	int

SET 	@intEmployersID		= 26
SET		@intJobsID 			= 259
SET		@intLogLoadID 		= -1
SET		@intTestMode 		= 1
SET		@intAuditMode		= 0
SET		@intTrackChanges	= 0


EXEC 	[dbo].[sp_JobLogic_TEMPLATE_Proprietary]	@intEmployersID, 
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
DECLARE	@varTableName			varchar(100)
DECLARE	@intRecordID 		int

/*
	DECLARE	@intEmployersID		int
	DECLARE	@intJobsID			int
	DECLARE	@intLogLoadID		int
	DECLARE	@intTestMode		int
	DECLARE	@intAuditMode		int
	DECLARE	@intTrackChanges	int

	SET 	@intEmployersID		= 26
	SET		@intJobsID 			= 259
	SET		@intLogLoadID 		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 0
*/

SET NOCOUNT ON

SET @varStoredProc = 'sp_JobLogic_TEMPLATE_Proprietary'
SET	@varTableName = 'DataOutBelcanC02DeltaDental'

/*************************************************************************
CLIENT SPECIFIC TABLES
Move the information to the CLIENT SPECIFIC TABLES
*************************************************************************/
SET @varLogMsg = 'sp_DATAOUT_Belcan_C02_DeltaDental'

exec sp_DATAOUT_Belcan_C02_DeltaDental	@intEmployersID, 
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

EXEC sp_Conversion_ForJobTables	@intEmployersID, 
								@intJobsID
								
	

							
IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


UPDATE	DO
SET		[DependentStatus] = 
			CASE
				WHEN [RelationshipCode] IN ('H', 'W') THEN NULL
				ELSE
					CASE
						WHEN [DependentStatus] = '3' 			THEN 'S'
						WHEN [DependentStatus] IN ('2', '4') 	THEN 'D'
						ELSE NULL
					END
			END
FROM	DataOutBelcanC02DeltaDental AS DO
WHERE 	[mapJobsID] = @intJobsID


/*************************************************************************
BUSINESS RULE
*************************************************************************/
SET @varLogMsg = 'Business Rules'

exec sp_br_SSN_To_AllNumeric	@intEmployersID, @intJobsID, @varTableName, 'EmployeeSocialSecurityNumber'
exec sp_br_SSN_To_AllNumeric	@intEmployersID, @intJobsID, @varTableName, 'DependentSocialSecurity'

exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName, 'BirthDate',		112
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName, 'EffectiveDate',	112
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName, 'TerminationDate',	112

exec sp_br_JobReplaceField		@intEmployersID, @intJobsID, ',', ' '

exec sp_br_JobApplyFunctionToFields	@intEmployersID, @intJobsID, 'UPPER'

exec sp_br_ReplaceField			@intEmployersID, @intJobsID, @varTableName, 'PhoneNumber', '-', ''

--Update the SortFlag
UPDATE	DataOutBelcanC02DeltaDental
SET		SortFlag = 
			CASE RelationshipCode
				WHEN 'SU' 	THEN 1
				WHEN 'H'	THEN 2
				WHEN 'W'	THEN 3
				WHEN 'DP'	THEN 4
				WHEN 'S'	THEN 5
				WHEN 'D'	THEN 6
				ELSE NULL
			END
WHERE	mapJobsID = @intJobsID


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

		
		/**********************************************************************************************	
				Set Coverage End Date for termed records
		**********************************************************************************************/
		DECLARE	@varValue	varchar(255)
		SET		@varValue = CAST(GETDATE() as varchar)
		
		EXEC 	sp_TC_StampTermDate			@intEmployersID 		= @intEmployersID, 
											@intJobsID 				= @intJobsID,
											@varTableName			= 'DataOutBelcanC02DeltaDental',
											@varActionFlag			= 'T',
											@varDOFieldName			= 'TerminationDate',
											@intCoverageDate		= 1,
											@varCampusVersionTable	= '45',
											@varDateMinus1Day		= 'CoverageBeginDate',
											@varProductEmployerKey	= '2',
											@varDateForNulls		= @varValue,
											@intConvertDateFormat	= 112


		EXEC 	sp_TC_StampTermDate			@intEmployersID 		= @intEmployersID, 
											@intJobsID 				= @intJobsID,
											@varTableName			= 'DataOutBelcanC02DeltaDental',
											@varActionFlag			= 'T',
											@varDOFieldName			= 'TerminationDate',
											@intCoverageDate		= 2,
											@varCampusVersionTable	= '45',
											@varDateMinus1Day		= 'CoverageBeginDate',
											@varProductEmployerKey	= '2',
											@varDateForNulls		= @varValue,
											@intConvertDateFormat	= 112
											
											
		/**********************************************************************************************	
				Do not send term
				Flag people that were termd more than 2 months ago
		**********************************************************************************************/
		/*
		EXEC sp_br_DoNotSendTerm	@intJobsID,
									@vcTableName	= 'DataOUTxxx',
									@vcColumnName	= 'Fieldxxx',
									@intTimeOrDays	= 0
		*/
		UPDATE 	DO
		SET 	ErrorFlag = -1
		FROM	DataOutBelcanC02DeltaDental DO
				INNER JOIN ArchiveDataOutBelcanC02DeltaDentalHistory ADOH
					ON	ADOH.[mapEmployersID] 				= DO.[mapEmployersID]
					AND ADOH.[mapJobsID] 					= DO.[mapJobsID]
					AND	ADOH.[MapperID] 					= DO.[MapperID]
					AND ISNULL(ADOH.[TerminationDate], '') 	= ISNULL(DO.[TerminationDate], '')
		WHERE 	DO.[mapJobsID] = @intJobsID
		AND		DO.[mapEmployersID] = @intEmployersID
		AND		DO.[TerminationDate] IS NOT NULL
		AND		DATEDIFF(	m, 
							CAST(SUBSTRING(DO.[TerminationDate], 5, 2) + 
							'/' + 
							SUBSTRING(DO.[TerminationDate], 7, 2) + 
							'/' + 
							SUBSTRING(DO.[TerminationDate], 1, 4) as datetime), 
							GetDate()
						) >= 2


		UPDATE	DO
		SET		ErrorFlag = 2
		FROM	DataOutBelcanC02DeltaDental DO
		WHERE	DO.mapJobsID = @intJobsID
		AND		DO.TerminationDate IS NULL
		AND		DO.ActionFlag = 'T'


		--Insert the Errors into the Error Table
		DECLARE Csr CURSOR FOR
		SELECT 	RecordID
		FROM	DataOutBelcanC02DeltaDental
		WHERE   mapJobsID = @intJobsID
		AND		TerminationDate IS NULL
		AND		ActionFlag = 'T'

		SET NOCOUNT ON

		OPEN Csr

		FETCH NEXT FROM Csr INTO @intRecordID

		WHILE (@@fetch_status <> -1)
		BEGIN

			IF (@@FETCH_STATUS <> -2)

			BEGIN

				exec sp_map_InsertError		@intJobsID,
											'sp_ec_BlueOval_C03_NoCovRec',
											@intRecordID,
											'TerminationDate',
											'DataOutBelcanC02DeltaDental'
			END
			FETCH NEXT FROM Csr INTO @intRecordID

		END

		CLOSE Csr

		DEALLOCATE Csr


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
--EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutActivisionC09ADPFSAED', 'DependentCareEligDate',				999, 	0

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
