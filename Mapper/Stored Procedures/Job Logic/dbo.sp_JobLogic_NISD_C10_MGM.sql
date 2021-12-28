CREATE PROCEDURE stage.sp_JobLogic_NISD_C10_MGM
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

Authors	:	Thuy Bui		06/28/2006

History:	

Notes:		

Sample:

DECLARE	@intEmployersID		int
DECLARE	@intJobsID			int
DECLARE	@intLogLoadID		int
DECLARE	@intTestMode		int
DECLARE	@intAuditMode		int
DECLARE	@intTrackChanges	int

SET 	@intEmployersID		= 24
SET		@intJobsID 			= 752
SET		@intLogLoadID 		= -1
SET		@intTestMode 		= 1
SET		@intAuditMode		= 0
SET		@intTrackChanges	= 0

EXEC 	[dbo].[sp_JobLogic_NISD_C10_MGM]	@intEmployersID, 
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

	SET 	@intEmployersID		= 24
	SET		@intJobsID 			= 752
	SET		@intLogLoadID 		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 0
*/

SET NOCOUNT ON

SET @varStoredProc = 'sp_JobLogic_NISD_C10_MGM'


/*************************************************************************
CLIENT SPECIFIC TABLES
Move the information to the CLIENT SPECIFIC TABLES
*************************************************************************/
SET @varLogMsg = 'sp_DATAOUT_Northside_C10_MGM'

exec sp_DATAOUT_Northside_C10_MGM	@intEmployersID, 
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


/*************************************************************************
BUSINESS RULE
*************************************************************************/
SET @varLogMsg = 'Business Rules'

exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutNorthsideC10MGM', 'DateOfBirth', 		101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutNorthsideC10MGM', 'HireDate', 			101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutNorthsideC10MGM', 'CoverageBeginDate', 101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutNorthsideC10MGM', 'CoverageEndDate', 	101

EXEC sp_br_Roundto2Decimal 		@intEmployersID, @intJobsID, 'DataOutNorthsideC10MGM', 'MonthlyPremium', 10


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
		DECLARE @varAdditionalClause	varchar(500)
		
		SET @varLogMsg = 'sp_Change_Mark_New_Records'
		
		SET @varAdditionalClause = ' 
										AND (ISNULL(A.[BeneficiaryFirstName], '''') + 
											ISNULL(A.[BeneficiaryLastName], '''') + 
											ISNULL(A.[BeneficiaryRelationship], '''')) = 
										(ISNULL(B.[BeneficiaryFirstName], '''') + 
											ISNULL(B.[BeneficiaryLastName], '''') + 
											ISNULL(B.[BeneficiaryRelationship], '''')) 
									'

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
				Remove change record that is not really changed
				because of the Option Name & Level Name combination
		*********************************************/
		SET @varLogMsg = 'Remove change record that is not really changed because of the Option Name & Level Name combination'
		
		UPDATE	DO
		SET		[ActionFlag] =
					CASE
						WHEN PATINDEX('%' + RTRIM(ADO.[OptionName]) + '%', RTRIM(DO.[OptionName])) > 0 THEN NULL
						ELSE DO.[ActionFlag]
					END
		FROM	DataOutNorthsideC10MGM AS DO
				INNER JOIN ArchiveDataOutNorthsideC10MGM AS ADO
					ON 	ADO.[MapperID] = DO.[MapperID]
					AND	ADO.[OptionName] != DO.[OptionName]
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ErrorFlag] IS NULL
		AND		DO.[ActionFlag] = 'C'
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		


		/*********************************************
				Remove T record that has another record
				with similar Option Name
		*********************************************/
		SET @varLogMsg = 'Remove T record that has another record with similar Option Name'
		
		UPDATE	DOT
		SET		[ErrorFlag] = 
					CASE
						WHEN PATINDEX('%' + RTRIM(DOT.[OptionName]) + '%', RTRIM(DO.[OptionName])) > 0 THEN '1'
						ELSE DO.[ErrorFlag]
					END
		FROM	DataOutNorthsideC10MGM AS DO
				INNER JOIN DataOutNorthsideC10MGM AS DOT
					ON 	DOT.[MapperID] 		= 	DO.[MapperID]
					AND	DOT.[OptionName] 	!= 	DO.[OptionName]
					AND	DOT.[ActionFlag] 	= 	'T'
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ErrorFlag] IS NULL
		AND		(
					DO.[ActionFlag] IS NULL OR
					DO.[ActionFlag] != 'T'
				)
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		


		/*********************************************
				Remove T record that has another record
				new record with the same Option Name
		*********************************************/
		SET @varLogMsg = 'Remove T record that has another record with same Option Name'
		
		UPDATE	DOT
		SET		[ErrorFlag] = 
					CASE
						WHEN PATINDEX('%' + RTRIM(DOT.[OptionName]) + '%', RTRIM(DO.[OptionName])) > 0 THEN '2'
						ELSE DO.[ErrorFlag]
					END
		FROM	DataOutNorthsideC10MGM AS DO
				INNER JOIN DataOutNorthsideC10MGM AS DOT
					ON 	DOT.[MapperID] 		= 	DO.[MapperID]
					AND	DOT.[OptionName] 	= 	DO.[OptionName]
					AND	DOT.[ActionFlag] 	= 	'T'
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ErrorFlag] IS NULL
		AND		(
					DO.[ActionFlag] IS NULL OR
					DO.[ActionFlag] = 'N'
				)
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		

		/**********************************************************************************************	
				Set Coverage End Date for termed records
		**********************************************************************************************/
		DECLARE	@varValue	varchar(255)
		SET		@varValue = CAST(GETDATE() as varchar)
		
		SET @varLogMsg = 'Set Coverage End Date for termed records'
		
		exec 	sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
									@intJobsID 				= @intJobsID,
									@varTableName			= 'DataOutNorthsideC10MGM',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'CoverageEndDate',
									@intCoverageDate		= 1,
									@varCampusVersionTable	= '50',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= '55',
									@varDateForNulls		= @varValue,
									@intConvertDateFormat	= 101
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		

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
		
		/**********************************************************************************************	
		--		Err the records that we have already sent as Termd
		**********************************************************************************************/
		/*
		SET @varLogMsg = 'Err the records that we have already sent as Termd (history)'
					
		UPDATE	DO
		SET		ErrorFlag = 3
		FROM	DataOutNorthsideC10MGM DO
				INNER JOIN ArchiveDataOutNorthsideC10MGMHistory ADOH
					ON DO.MapperID = ADOH.MapperID
		WHERE	DO.mapJobsID = @intJobsID
		AND		DO.[ActionFlag] LIKE 'T%'
		AND		DO.ErrorFlag IS NULL
		AND		(
				DATEDIFF(d, CAST(DO.CoverageEndDate as datetime), CAST(ADOH.CoverageEndDate as datetime)) = 0
				AND	DO.CoverageEndDate IS NOT NULL
				AND	ADOH.CoverageEndDate IS NOT NULL
				)
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		


		SET @varLogMsg = 'Err the records that we have already sent as Termd'
		*/
		
		UPDATE	DO
		SET		ErrorFlag = 3
		FROM	DataOutNorthsideC10MGM DO
				INNER JOIN ArchiveDataOutNorthsideC10MGM ADO
					ON ADO.[MapperID] = DO.[MapperID]
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ActionFlag] LIKE 'T%'
		AND		DO.ErrorFlag IS NULL
		AND		(
				DATEDIFF(d, CAST(DO.CoverageEndDate as datetime), CAST(ADO.CoverageEndDate as datetime)) = 0
				AND	DO.CoverageEndDate IS NOT NULL
				AND	ADO.CoverageEndDate IS NOT NULL
				)
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		
			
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
