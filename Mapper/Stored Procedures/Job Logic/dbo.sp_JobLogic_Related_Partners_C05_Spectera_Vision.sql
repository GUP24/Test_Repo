   
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_JobLogic_Related_Partners_C05_Spectera_Vision]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_JobLogic_Related_Partners_C05_Spectera_Vision]
GO



CREATE PROCEDURE [dbo].[sp_JobLogic_Related_Partners_C05_Spectera_Vision]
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
			feed from Related Partners to Spectera Vision

Inputs  :   EmployersID
			JobID
			LoadLogID
			TestMode
			AuditMode
			TrackChanges
		
Returns :   None

Authors	:	Hung Bui			02/14/2003

History:	Hung Bui			02/14/2003	Created

			Richard W Collins	07/31/2006	Modified
			TD #922
			Converted to DP.NET


Notes:		

Sample:

DECLARE	@intEmployersID		int
DECLARE	@intJobsID			int
DECLARE	@intLogLoadID		int
DECLARE	@intTestMode		int
DECLARE	@intAuditMode		int
DECLARE	@intTrackChanges	int

SET 	@intEmployersID		= 35
SET		@intJobsID 			= 355
SET		@intLogLoadID 		= -1
SET		@intTestMode 		= 1
SET		@intAuditMode		= 0
SET		@intTrackChanges	= 0


EXEC 	[dbo].[sp_JobLogic_Related_Partners_C05_Spectera_Vision]	@intEmployersID, 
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
DECLARE	@varTableNameD			varchar(100)
DECLARE @intRowCount			int

DECLARE	@varFileType			varchar(4)

/*
	DECLARE	@intEmployersID		int
	DECLARE	@intJobsID			int
	DECLARE	@intLogLoadID		int
	DECLARE	@intTestMode		int
	DECLARE	@intAuditMode		int
	DECLARE	@intTrackChanges	int

	SET 	@intEmployersID		= 35
	SET		@intJobsID 			= 355
	SET		@intLogLoadID 		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 0
*/


SET NOCOUNT ON

SET @varStoredProc = 'sp_JobLogic_Related_Partners_C05_Spectera_Vision'

SET	@varTableName = 'DataOutRelatedPartnersC05SpecteraSubscriber'
SET	@varTableNameD = 'DataOutRelatedPartnersC05SpecteraDependent'


/*************************************************************************
CLIENT SPECIFIC TABLES
Move the information to the CLIENT SPECIFIC TABLES
*************************************************************************/
SET @varLogMsg = 'sp_DATAOUT_RelatedPartners_C05_Spectera'

EXEC sp_DATAOUT_RelatedPartners_C05_Spectera	@intEmployersID, 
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

EXEC sp_Conversion 					@intEmployersID, @intJobsID, @varTableName
EXEC sp_Conversion 					@intEmployersID, @intJobsID, @varTableNameD
	

							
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

/***********************************************************
UPDATE THE TERMINATION RECORDS
***********************************************************/
exec sp_br_SSN_To_AllNumeric	@intEmployersID, @intJobsID, @varTableName, 'EmployeeSSN'

exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName, 'DateOfBirth',		112
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName, 'HireDate',			112
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName, 'EffectiveDate',	112
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName, 'TerminationDate',	112

exec sp_br_SSN_To_AllNumeric	@intEmployersID, @intJobsID, @varTableNameD, 'EmployeeSSN'
exec sp_br_SSN_To_AllNumeric	@intEmployersID, @intJobsID, @varTableNameD, 'DependentSSN'

exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableNameD, 'EffectiveDate',	112
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableNameD, 'DateOfBirth',		112
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableNameD, 'TerminationDate',	112

exec sp_br_ReplaceField			@intEmployersID, @intJobsID, @varTableName, 'HomePhone', '-', ''
exec sp_br_ReplaceField			@intEmployersID, @intJobsID, @varTableName, 'WorkPhone', '-', ''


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
		
		/*********************************************
				Flag the New Records with a N
		*********************************************/
		EXEC sp_Change_Mark_New_Records		@intEmployersID,
											@intJobsID,
											@vcAdditionalClause = '',
											@intAddBackTerm		= 1,
											@intAddBackChange	= 0
		
		
		/**********************************************************************************************	
		--		Set Coverage End Date for termed records, Subscriber
		**********************************************************************************************/
		UPDATE 	DO
		SET 	[TerminationDate] = DATEADD(day, -1, PC.[CoverageBeginDate])
		FROM	DataOutRelatedPartnersC05SpecteraSubscriber DO
				INNER JOIN PersonCoverage45 AS PC
					ON PC.[PersonsID] = DO.[PersonsID]
				INNER JOIN camProducts AS PROD
					ON PROD.[ProductsID] = PC.[ProductsID]
		WHERE 	DO.[mapJobsID] = @intJobsID
		AND		DO.[ActionFlag] = 'T'
		AND		CAST(PROD.[EmployerKey] AS int) = 3			-- Vision
		AND		PC.[CoverageBeginDate] IS NOT NULL
		
		IF @@ERROR != 0 
			BEGIN
				SET @intError = 10
				GOTO ERRORHANDLER
			END
		
		
		/**********************************************************************************************	
		--		Set Coverage End Date for termed records, Dependent
		**********************************************************************************************/
		UPDATE 	DO
		-- SET 	[TerminationDate] = DATEADD(day, -1, DC.[CoverageBeginDate])
		SET 	[TerminationDate] = DC.[CoverageEndDate]
		FROM	DataOutRelatedPartnersC05SpecteraDependent DO
				INNER JOIN PersonCoverage45 AS PC
					ON PC.[PersonsID] = DO.[PersonsID]
				INNER JOIN camProducts AS PROD
					ON PROD.[ProductsID] = PC.[ProductsID]
				INNER JOIN Dependents45	AS D			
					ON D.[PersonsID] = PC.[PersonsID]
				INNER JOIN DependentCoverage45 AS DC 	
					ON DC.[DependentsID] = D.[DependentsID]
					AND DC.[PersonsCoverageID] = PC.[PersonsCoverageID]
		WHERE 	DO.[mapJobsID] = @intJobsID
		AND		DO.[ActionFlag] = 'T'
		AND		CAST(PROD.[EmployerKey] AS int) = 3			-- Vision
		AND		DC.[CoverageBeginDate] IS NOT NULL
		
		IF @@ERROR != 0 
			BEGIN
				SET @intError = 10
				GOTO ERRORHANDLER
			END
		
		
		/**********************************************************************************************	
				If DC.[TerminationDate] > PC.[TerminationDate], use PC.[TerminationDate]
		**********************************************************************************************/
		UPDATE 	DOD
		SET 	[TerminationDate] = DOP.[TerminationDate]
		FROM	DataOutRelatedPartnersC05SpecteraSubscriber DOP
				INNER JOIN DataOutRelatedPartnersC05SpecteraDependent AS DOD
					ON DOD.[PersonsMapperID] = DOP.[PersonsMapperID]
		WHERE 	DOP.[mapJobsID] = @intJobsID
		AND		DOP.[TerminationDate] IS NOT NULL
		AND		DOD.[TerminationDate] IS NOT NULL
		AND		CAST(ISNULL(DOD.[TerminationDate], '') AS datetime) > CAST(ISNULL(DOP.[TerminationDate], '') AS datetime)
		
		IF @@ERROR != 0 
			BEGIN
				SET @intError = 10
				GOTO ERRORHANDLER
			END
		
		
		--Change the Date Format for the Records that were added
		exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutRelatedPartnersC05SpecteraSubscriber', 'TerminationDate',	112
		exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutRelatedPartnersC05SpecteraDependent', 	'TerminationDate',	112
		
		
		/*********************************************
				CoverageEndDate
				If CoverageEndDate >= sysdate then continue 
				to include this record until 
				CoverageEndDate = sysdate
				If CoverageEndDate < sysdate then include 
				this record only once.
		*********************************************/
		UPDATE	DO
		SET		[ErrorFlag] = 1
		FROM	DataOutRelatedPartnersC05SpecteraSubscriber AS DO
				INNER JOIN ArchiveDataOutRelatedPartnersC05SpecteraSubscriberHistory AS ADOH
					ON ADOH.[MapperID] = DO.[MapperID]
					AND ISNULL(ADOH.[TerminationDate], '') = ISNULL(DO.[TerminationDate], '')
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ErrorFlag] IS NULL
		AND		DO.[TerminationDate] IS NOT NULL
		AND		CONVERT(varchar, CAST(ISNULL(DO.[TerminationDate], '') AS datetime), 101) <= CONVERT(varchar, GETDATE(), 101) 
		
		IF @@ERROR != 0 
			BEGIN
				SET @intError = 10
				GOTO ERRORHANDLER
			END
		
		
		UPDATE	DO
		SET		[ErrorFlag] = 2
		FROM	DataOutRelatedPartnersC05SpecteraDependent AS DO
				INNER JOIN ArchiveDataOutRelatedPartnersC05SpecteraDependentHistory AS ADOH
					ON ADOH.[MapperID] = DO.[MapperID]
					AND ISNULL(ADOH.[TerminationDate], '') = ISNULL(DO.[TerminationDate], '')
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ErrorFlag] IS NULL
		AND		DO.[TerminationDate] IS NOT NULL
		AND		CONVERT(varchar, CAST(ISNULL(DO.[TerminationDate], '') AS datetime), 101) <= CONVERT(varchar, GETDATE(), 101) 
		
		
		IF @@ERROR != 0 
			BEGIN
				SET @intError = 10
				GOTO ERRORHANDLER
			END
		
		
		/*********************************************
				CoverageEndDate
				If CoverageEndDate >= sysdate then continue 
				to include this record until 
				CoverageEndDate = sysdate
				If CoverageEndDate < sysdate then include 
				this record only once.
		*********************************************/
		UPDATE	DO
		SET		[ActionFlag] = 'TE'
		FROM	DataOutRelatedPartnersC05SpecteraSubscriber AS DO
				INNER JOIN ArchiveDataOutRelatedPartnersC05SpecteraSubscriberHistory AS ADOH
					ON ADOH.[MapperID] = DO.[MapperID]
					AND ISNULL(ADOH.[TerminationDate], '') = ISNULL(DO.[TerminationDate], '')
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ErrorFlag] IS NULL
		AND		DO.[ActionFlag] = 'T'
		AND		DO.[TerminationDate] IS NOT NULL
		AND		CONVERT(varchar, CAST(ISNULL(DO.[TerminationDate], '') AS datetime), 101) >= CONVERT(varchar, GETDATE(), 101) 
		
		IF @@ERROR != 0 
			BEGIN
				SET @intError = 10
				GOTO ERRORHANDLER
			END
		
		
		UPDATE	DO
		SET		[ActionFlag] = 'TD'
		FROM	DataOutRelatedPartnersC05SpecteraDependent AS DO
				INNER JOIN ArchiveDataOutRelatedPartnersC05SpecteraDependentHistory AS ADOH
					ON ADOH.[MapperID] = DO.[MapperID]
					AND ISNULL(ADOH.[TerminationDate], '') = ISNULL(DO.[TerminationDate], '')
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ErrorFlag] IS NULL
		AND		DO.[ActionFlag] = 'T'
		AND		DO.[TerminationDate] IS NOT NULL
		AND		CONVERT(varchar, CAST(ISNULL(DO.[TerminationDate], '') AS datetime), 101) >= CONVERT(varchar, GETDATE(), 101) 
		
		
		IF @@ERROR != 0 
			BEGIN
				SET @intError = 10
				GOTO ERRORHANDLER
			END

											


		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1

		
		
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
	--Get the SP Name from the SysObjects Table
	SELECT	@varSPName = Name
	FROM	SysObjects
	WHERE	ID = @@PROCID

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

GO

