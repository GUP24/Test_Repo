Create Procedure stage.sp_TCS_JobLogic_Norton_IntermittentLeaves (
	@intClientID as int,
	@intJobID as int,
	@intSystemID as int,
	@intJobRunLogID as int,
	@intTestMode as int,
	@intAuditMode as int,
	@intTrackChanges as int)

As Begin

/******************************************************************
Purpose :	This Proc will run job-specific logic for the TCS file processor

Inputs  :   ClientID
			JobID
			SystemId
			JobRunLogID
			TestMode
			AuditMode
			TrackChanges
		
Returns :   None

Authors	:	Sean Macklin	QC#197790	7-Nov-2014

History:	

Notes:		

Sample:

Declare @intClientID as int
Declare @intJobID as int
Declare @intSystemID as int
Declare @intJobRunLogID as int
Declare @intTestMode as int
Declare @intAuditMode as int
Declare @intTrackChanges as int

Set @intClientID		= 22056
Set @intJobID 			= 3676
Set @intSystemID		= 3
Set @intLogLoadID 		= -1
Set @intJobRunLogID		= 1
Set @intAuditMode		= 0
Set @intTrackChanges	= 0


EXEC 	dbo.sp_TCS_JobLogic_Norton_IntermittentLeaves	@intClientID, 
														@intJobID,
														@intSystemId,
														@intJobRunLogID,
														@intTestMode,
														@intAuditMode,
														@intTrackChanges
*******************************************************************/

	Declare @intError		int
	Declare @varMessage		varchar(255)
	Declare @varSPName		varchar(50)
	Declare @varStoredProc	varchar(200)
	Declare @varLogMsg		varchar(200)

	/*
		DECLARE	@intEmployersID		int
		DECLARE	@intJobsID			int
		DECLARE	@intLogLoadID		int
		DECLARE	@intTestMode		int
		DECLARE	@intAuditMode		int
		DECLARE	@intTrackChanges	int

		SET 	@intEmployersID		= 20001
		SET		@intJobsID 			= 1382
		SET		@intLogLoadID 		= -1
		SET		@intTestMode 		= 1
		SET		@intAuditMode		= 0
		SET		@intTrackChanges	= 0
	*/

	Set NoCount On

	Set @varStoredProc = 'sp_TCS_JobLogic_Norton_IntermittentLeaves'
	Begin Try

		/*****************************************************************************
		Update Intermittent Hours
		******************************************************************************/	
		Set @varLogMsg = 'Update Intermittent Hours'

		Update F
			Set Field9 = Lv.HoursAbsentQuantity
		From DataIOGenericFMLA F
		Inner Join (Select
						EventID,
						Convert (VarChar, BeginDate, 112) As LeaveBeginDate, 
						SubString (Convert (VarChar, BeginDate , 109),13,8) + Right (Convert (VarChar, BeginDate , 109),2) As LeaveBeginTime, 
						SubString (Convert (VarChar, EndDate , 109),13,8) + Right (Convert (VarChar, EndDate , 109),2) As LeaveEndTime,
						Max (HoursAbsentQuantity) As HoursAbsentQuantity
					From DataIOFMLLeaveIntermittentAbsence
					Where mapJobID = @intJobID
					Group By
						EventID,
						Convert (VarChar, BeginDate, 112), 
						SubString (Convert (VarChar, BeginDate , 109),13,8) + Right (Convert (VarChar, BeginDate , 109),2),
						SubString (Convert (VarChar, EndDate , 109),13,8) + Right (Convert (VarChar, EndDate , 109),2)) Lv
			On	Lv.EventID = F.KeyField1
			And Lv.LeaveBeginDate = F.Field6
			And Lv.LeaveBeginTime = F.Field7
			And Lv.LeaveEndTime = F.Field8
		Where F.mapJobId = @intJobID
			
		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

	End Try

	Begin Catch

		--Get the SP Name
		SELECT @varSPName = OBJECT_NAME(@@PROCID)

		-- Store the Error Message in the var
		Select @varMessage = 'Error Number is:' + + Cast(ERROR_NUMBER() as varchar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE() as varchar)

		--This will Raise the Error with the SP Name :: Error Message Set Above
		Set @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')

		/*************************************************************************
		Log Error and Conclude Job Logging to mapDataProcessorMonitor
		*************************************************************************/
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0,0

		RaisError(@varMessage, 16, 1)

	End Catch

End	

go
dba.stagetodbo
go
