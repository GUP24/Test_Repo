Create Procedure stage.sp_TCS_Validation_252 (
	@intEmployersID as int,
	@intJobsID as int,
	@intSystemID as int,
	@intLogLoadID as int,
	@intTestMode as int,
	@intAuditMode as int,
	@intTrackChanges as int)

As Begin

/******************************************************************
Purpose : This Proc will perfrom the validation of all TCS formatted files

Inputs : EmployersID
		JobID
		LoadLogID
		TestMode

Returns : None

Authors : Jay Buckley May 20, 2020

History:  

Notes: The first verion of this will merely execute other Procs that will validate
		the different TCS record types, Merlin/Agreement and final validation of the
		results for the entire TCS file

Sample:

Declare @intEmployersID int
Declare @intJobsID int
Declare @intLogLoadID int
Declare @intTestMode int

Set @intEmployersID = 60000
Set @intJobsID = 7395
Set @intLogLoadID = -1
Set @intTestMode = 1

EXEC dbo.sp_TCS_Validation @intEmployersID,
									@intJobsID,
									@intLogLoadID,
									@intTestMode
*******************************************************************/

	Declare @intError int
	Declare @varMessage varchar(255)
	Declare @varSPName varchar(50)
	Declare @varStoredProc varchar(200)
	Declare @varLogMsg varchar(200)
	DECLARE @strDisplayName VARCHAR(255)
	Declare @varFileName VARCHAR(255)

	Set NoCount On

	Set @varStoredProc = Object_name(@@Procid)

	Begin Try

		/*****************************************************************************
		Get the environemt the job is running in
		******************************************************************************/
		Set @varLogMsg = 'Get Current Environment'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
		SELECT  @strDisplayName = msa.DisplayName
			FROM mapJobs mj
			INNER JOIN mapServerAddresses msa
				ON msa.mapServerAddressesID = mj.SourceServerAddressID
		Set @varLogMsg = @varLogMsg + ' - ' + @strDisplayName + ' - Completed'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

		/*****************************************************************************
		Get the Filename for this job run
		******************************************************************************/
		Set @varLogMsg = 'Get Filename for this run'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
		Set @varFileName = (Select AutomateFileName from mapJobsQueue 
								Where mapJobsId = @intJobsID and Status Like '5%')
		Set @varLogMsg = @varLogMsg + ' - ' + @varFileName + ' - Completed'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
		
		/*****************************************************************************
		Execute each Sub proc
		******************************************************************************/

		/* Header */	
		Set @varLogMsg = 'Execute Header validation'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
		EXEC sp_TCS_Validate_Header_252 @intEmployersID, @intJobsID, @intSystemID, @intLogLoadID, @intTestMode,
			@intAuditMode, @intTrackChanges	
		Set @varLogMsg = @varLogMsg + ' - Completed'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
				
		/* Demo */
		Set @varLogMsg = 'Execute Demo validation'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
		EXEC sp_TCS_Validate_Demo_252 @intEmployersID, @intJobsID, @intSystemID, @intLogLoadID, @intTestMode,
			@intAuditMode, @intTrackChanges	
		Set @varLogMsg = @varLogMsg + ' - Completed'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

		/* Coverage */
		CoverageRoutine:
		Set @varLogMsg = 'Execute Coverage validation'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
		EXEC sp_TCS_Validate_Coverage_252 @intEmployersID, @intJobsID, @intSystemID, @intLogLoadID, @intTestMode,
			@intAuditMode, @intTrackChanges	
		Set @varLogMsg = @varLogMsg + ' - Completed'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
		
		/* Deduction */
		Set @varLogMsg = 'Execute Deduction validation'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
		EXEC sp_TCS_Validate_Deductions_252 @intEmployersID, @intJobsID, @intSystemID, @intLogLoadID, @intTestMode,
			@intAuditMode, @intTrackChanges	
		Set @varLogMsg = @varLogMsg + ' - Completed'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

		/* FMLA1 */
		Set @varLogMsg = 'Execute FMLA1 validation'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
		EXEC sp_TCS_Validate_FMLA1_252 @intEmployersID, @intJobsID, @intSystemID, @intLogLoadID, @intTestMode,
			@intAuditMode, @intTrackChanges	
		Set @varLogMsg = @varLogMsg + ' - Completed'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

		/* FMLA2 */
		Set @varLogMsg = 'Execute FMLA2 validation'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
		EXEC sp_TCS_Validate_FMLA2_252 @intEmployersID, @intJobsID, @intSystemID, @intLogLoadID, @intTestMode,
			@intAuditMode, @intTrackChanges	
		Set @varLogMsg = @varLogMsg + ' - Completed'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
		
		/* Trailer */
		TrailerRoutine:
		Set @varLogMsg = 'Execute Trailer validation'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
		EXEC sp_TCS_Validate_Trailer_252 @intEmployersID, @intJobsID, @intSystemID, @intLogLoadID, @intTestMode,
			@intAuditMode, @intTrackChanges	
		Set @varLogMsg = @varLogMsg + ' - Completed'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
		
		/* Merlin/Agreement */
		If @strDisplayName LIKE '%PROD%'
				or
			((@strDisplayName LIKE '%DEV%' or
			@strDisplayName LIKE '%ACPT%') AND
				@varFileName NOT LIKE '%TestOnly%')
		Begin
			SET @varLogMsg = 'Execute Merlin/Agreemt validation'
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
			EXEC sp_TCS_Validate_MerlinAgreement_252 @intEmployersID, @intJobsID, @intSystemID, @intLogLoadID, @intTestMode,
				@intAuditMode, @intTrackChanges	
			Set @varLogMsg = @varLogMsg + ' - Completed'
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
		/* TCS DW Teradata */
			Set @varLogMsg = 'TCS DW Teradata'
			Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
			EXEC sp_TCS_Validate_DW_252 @intEmployersID, @intJobsID, @intSystemID, @intLogLoadID, @intTestMode,
				@intAuditMode, @intTrackChanges	
			Set @varLogMsg = @varLogMsg + ' - Completed'
			Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
		END

		/* Set mapErrorCode */
		Set @varLogMsg = 'Execute Set mapErrorCode'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
		EXEC sp_TCS_Validate_Set_mapErrorCode_252 @intEmployersID, @intJobsID, @intSystemID, @intLogLoadID, @intTestMode,
			@intAuditMode, @intTrackChanges	
		Set @varLogMsg = @varLogMsg + ' - Completed'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

	End Try
	
	Begin Catch
		--Get the SP Name
		SELECT @varSPName = OBJECT_NAME(@@PROCID)

		-- Store the Error Message in the var
		Select @varMessage =
		Case @intError
			When 10 Then 'Error at ' + @varLogMsg
			Else 'General Error at #' + Cast(@intError as varchar)
		End

		--This wilAl Raise the Error with the SP Name :: Error Message Set Above
		Set @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')

		/*************************************************************************
		Log Error and Conclude Job Logging to mapDataProcessorMonitor
		*************************************************************************/
		
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, 'Error', @varMessage, 0 ,0

		RaisError (@varMessage, 16, 1)

	End Catch
End


GO



dba.stagetodbo
go