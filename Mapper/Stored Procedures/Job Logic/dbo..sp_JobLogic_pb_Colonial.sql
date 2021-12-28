Create Procedure stage.sp_JobLogic_pb_Colonial (
	@intEmployersID as int,
	@intJobsID as int,
	@intLogLoadID as int,
	@intTestMode as int,
	@intAuditMode as int,
	@intTrackChanges as int)

As Begin

/******************************************************************
Purpose : This Proc will run Job specific logic for the
Colonial Query data feed for the employer specified in the
EmployerOverride job registry key.

Inputs : EmployersID
JobID
LoadLogID
TestMode
AuditMode
TrackChanges

Returns : None

Authors : Sean Macklin

Notes:

Sample:

Declare @intEmployersID int
Declare @intJobsID int
Declare @intLogLoadID int
Declare @intTestMode int
Declare @intAuditMode int
Declare @intTrackChanges int

Set @intEmployersID = 10004
Set @intJobsID = 3470
Set @intLogLoadID = -1
Set @intTestMode = 1
Set @intAuditMode = 0
Set @intTrackChanges = 0


EXEC [dbo].[sp_JobLogic_pb_Colonial] @intEmployersID,
@intJobsID,
@intLogLoadID,
@intTestMode,
@intAuditMode,
@intTrackChanges
*******************************************************************/

	Declare @intError int
	Declare @varMessage varchar(255)
	Declare @varSPName varchar(50)
	Declare @varStoredProc varchar(200)
	Declare @varLogMsg varchar(200)


	/*
	Declare @intEmployersID int
	Declare @intJobsID int
	Declare @intLogLoadID int
	Declare @intTestMode int
	Declare @intAuditMode int
	Declare @intTrackChanges int

	Set @intEmployersID = xx
	Set @intJobsID = 1195
	Set @intLogLoadID = -1
	Set @intTestMode = 1
	Set @intAuditMode = 0
	Set @intTrackChanges = 0
	*/

	Set NoCount On

	Set @varStoredProc = 'sp_JobLogic_pb_Colonial'

	/*************************************************************************
	CLIENT SPECIFIC TABLES
	Move the information to the CLIENT SPECIFIC TABLES
	*************************************************************************/
	Set @varLogMsg = 'Dynamic Mapping'

	Exec sp_br_DataIO_DynamicMapping @intEmployersID,
									@intJobsID,
									3,
									@intLogLoadID,
									1

	If @@ERROR != 0
	Begin
		Set @intError = 10
		Goto ERRORHANDLER
	End

	Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg

	Return

	ERRORHANDLER:
	--Get the SP Name from the SysObjects Table
	Select @varSPName = Name
	From SysObjects
	Where ID = @@PROCID

	-- Store the Error Message in the var
	Select @varMessage = Case @intError
							When 10 Then 'Error at ' + @varLogMsg
							Else 'General Error at #' + Cast(@intError as varchar)
						End

	--This will Raise the Error with the SP Name :: Error Message Set Above
	Set @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')

	/*************************************************************************
	Log Error and Conclude Job Logging to mapDataProcessorMonitor
	*************************************************************************/
	Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, 'Error', @varMessage, 0 ,0


	RaisError (@varMessage, 16, 1)

	Return

End
Go

Exec dba.StageToDBO
Go