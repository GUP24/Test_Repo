CREATE PROCEDURE stage.sp_JobLogic_Wheels_C04_Unum_Life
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
			feed from Wheels to Unum

Inputs  :   EmployersID
			JobID
			LoadLogID
			TestMode
			AuditMode
			TrackChanges
		
Returns :   None

Authors	:	Hung Bui			12/03/2002

History:	Hung Bui			12/03/2002	Created

			Hung Bui			04/21/2003	Mofified
											AssignmentDate added to Record Layout in Column BM for 5.0 update
										
			Richard W Collins	08/22/2006	Modified
											Converted to DP.NET

Notes:		

Sample:

DECLARE	@intEmployersID		int
DECLARE	@intJobsID			int
DECLARE	@intLogLoadID		int
DECLARE	@intTestMode		int
DECLARE	@intAuditMode		int
DECLARE	@intTrackChanges	int

SET 	@intEmployersID		= 22
SET		@intJobsID 			= 315
SET		@intLogLoadID 		= -1
SET		@intTestMode 		= 1
SET		@intAuditMode		= 0
SET		@intTrackChanges	= 0


EXEC 	[dbo].[sp_JobLogic_Wheels_C04_Unum_Life]	@intEmployersID, 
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

	SET 	@intEmployersID		= 22
	SET		@intJobsID 			= 315
	SET		@intLogLoadID 		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 0
*/


SET NOCOUNT ON

SET @varStoredProc = 'sp_JobLogic_Wheels_C04_Unum_Life'


/*************************************************************************
CLIENT SPECIFIC TABLES
Move the information to the CLIENT SPECIFIC TABLES
*************************************************************************/
SET @varLogMsg = 'sp_DATAOUT_Wheels_C04_Unum_Life'


exec sp_DATAOUT_Wheels_C04_Unum_Life	@intEmployersID, 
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


/*************************************************************************
BUSINESS RULE
*************************************************************************/

SET @varLogMsg = 'Business Rules'

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg

EXEC sp_br_ChangeDateFormat 		@intEmployersID, @intJobsID, 'DataOutICWC05UnumLifeSubscriber', 'DateOfHire', 						110
EXEC sp_br_ChangeDateFormat 		@intEmployersID, @intJobsID, 'DataOutICWC05UnumLifeSubscriber', 'TerminationDate', 				110
EXEC sp_br_ChangeDateFormat 		@intEmployersID, @intJobsID, 'DataOutICWC05UnumLifeSubscriber', 'EEDateOfBirth', 					110
EXEC sp_br_ChangeDateFormat 		@intEmployersID, @intJobsID, 'DataOutICWC05UnumLifeSubscriber', 'SpouseBirthDate', 				110
EXEC sp_br_ChangeDateFormat 		@intEmployersID, @intJobsID, 'DataOutICWC05UnumLifeSubscriber', 'SignatureDate', 					110
EXEC sp_br_ChangeDateFormat 		@intEmployersID, @intJobsID, 'DataOutICWC05UnumLifeSubscriber', 'EffectiveDate', 					110
EXEC sp_br_ChangeDateFormat 		@intEmployersID, @intJobsID, 'DataOutICWC05UnumLifeSubscriber', 'EEBenefitEffectiveDate', 			110
EXEC sp_br_ChangeDateFormat 		@intEmployersID, @intJobsID, 'DataOutICWC05UnumLifeSubscriber', 'EEBenefitQualifyingDate', 		110
EXEC sp_br_ChangeDateFormat 		@intEmployersID, @intJobsID, 'DataOutICWC05UnumLifeSubscriber', 'EEBenefitSignatureDate', 			110
EXEC sp_br_ChangeDateFormat 		@intEmployersID, @intJobsID, 'DataOutICWC05UnumLifeSubscriber', 'EEBenefitTerminationDate', 		110
EXEC sp_br_ChangeDateFormat 		@intEmployersID, @intJobsID, 'DataOutICWC05UnumLifeSubscriber', 'SpouseBenefitEffectiveDate', 		110
EXEC sp_br_ChangeDateFormat 		@intEmployersID, @intJobsID, 'DataOutICWC05UnumLifeSubscriber', 'SpouseBenefitQualifyingDate', 	110
EXEC sp_br_ChangeDateFormat 		@intEmployersID, @intJobsID, 'DataOutICWC05UnumLifeSubscriber', 'SpouseBenefitSignatureDate', 		110
EXEC sp_br_ChangeDateFormat 		@intEmployersID, @intJobsID, 'DataOutICWC05UnumLifeSubscriber', 'SpouseBenefitTerminationDate', 	110
EXEC sp_br_ChangeDateFormat 		@intEmployersID, @intJobsID, 'DataOutICWC05UnumLifeSubscriber', 'ChildBenefitEffectiveDate', 		110
EXEC sp_br_ChangeDateFormat 		@intEmployersID, @intJobsID, 'DataOutICWC05UnumLifeSubscriber', 'ChildBenefitQualifyingDate', 		110
EXEC sp_br_ChangeDateFormat 		@intEmployersID, @intJobsID, 'DataOutICWC05UnumLifeSubscriber', 'ChildBenefitSignatureDate', 		110
EXEC sp_br_ChangeDateFormat 		@intEmployersID, @intJobsID, 'DataOutICWC05UnumLifeSubscriber', 'ChildBenefitTerminationDate', 	110


UPDATE	DO
SET		[PolicyNumber] = NULL,
		[Division] = NULL,
		[SalaryMode] = NULL,
		[Class] = NULL
FROM	DataOutICWC05UnumLifeSubscriber AS DO
WHERE	mapJobsID = @intJobsID
AND		[ProcessOrder] = '3'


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
		/*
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
*/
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
	/*	
		IF @@ERROR != 0 
		BEGIN
			SET		@intError = 10
			GOTO 	ERRORHANDLER
		END
		
		SET @varLogMsg = 'Track Changes Logic'

		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1
*/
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

SET @varLogMsg = 'HEADER / TRAILER'	


DELETE
FROM	DataOutICWC05UnumLifeHeader
WHERE	mapJobsID = @intJobsID

INSERT	INTO DataOutICWC05UnumLifeHeader	(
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
				SELECT	CAST(COUNT(*) AS varchar)
				FROM	DataOutICWC05UnumLifeSubscriber
				WHERE	ProcessOrder = '4'
				AND		ErrorFlag IS NULL
				AND		mapJobsID = @intJobsID
				),									-- [RecordCount],
				Null,								-- [ErrorFlag],
				Null								-- [ActionFlag] 
		)



IF @@ERROR != 0 
			BEGIN
				SET		@intError = 10
				GOTO 	ERRORHANDLER
		END
	

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg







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
