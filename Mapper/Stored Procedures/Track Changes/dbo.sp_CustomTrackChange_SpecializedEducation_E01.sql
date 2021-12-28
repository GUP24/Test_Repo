Create Procedure [stage].[sp_CustomTrackChange_SpecializedEducation_E01] (
		@intClientID    as int,
		@intJobID      as int,
		@intJobRunLogID  as int,
		@intTestMode    as int,
		@intAuditMode    as int,
		@intTrackChanges as int)

As Begin

/******************************************************************
Purpose :	Update the Prior Division for changed records.

Returns :	None

Authors :	Sean Macklin	30-July-2012

History:

Notes:

*******************************************************************/

Declare @varStoredProc   varchar(200)
Declare @varLogMsg    varchar(500)
Declare @varSPName  varchar(200)
Declare @varMessage  varchar(200)
Declare @iRowCount Int
Declare @vcRegValue varchar(255)

/*
	Declare @intClientID int
	Declare @intJobID int
	Declare @intJobRunLogID int
	Declare @intTestMode  int
	Declare @intAuditMode  int
	Declare @intTrackChanges int

	Set  @intClientID  = 7038
	Set  @intJobID    = 2390
	Set  @intJobRunLogID  = -1
	Set  @intTestMode   = 0
	Set  @intAuditMode  = 0
	Set  @intTrackChanges = 1
*/

Begin Try

Set @varStoredProc = 'sp_CustomTrackChange_SpecializedEducation_E01'

/******************************************************************
Update Newly Eligible Employees
*******************************************************************/
Set @varLogMsg = 'Update Newly Eligible Employees'

Update DataIOeEnroll
	Set EffectiveDate = Case When D.mapActionCode = 'N' Then D.EffectiveDate Else CONVERT(varchar, GetDate (), 101)End,
		ADDType = Case When D.mapActionCode = 'N' Then 'O' Else '' End
From DataIOeEnroll D
Where D.mapJobID = @intJobID

/******************************************************************
Update Prior Division
*******************************************************************/
Set @varLogMsg = 'Update Prior Division'

Update DataIOeEnroll
	Set PriDiv = A.Division
From DataIOeEnroll D
Inner Join ArchiveDataIOeEnroll A
	On A.mapJobID = D.mapJobID
		And A.SubscriberID = D.SubscriberID
		And A.MemberID = D.MemberID
Where D.mapJobID = @intJobID
	And D.mapActionCode = 'C'
	And D.Division <> A.Division

Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

End Try

Begin Catch
	-- Store the Error Message in the var
	SELECT @varMessage = 'Error Number is:' + + Cast(ERROR_NUMBER()  as varchar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE()  as varchar)

	--This will Raise the Error with the SP Name :: Error Message Set Above
	Set @varMessage = @varStoredProc + ' :: ' + ISNULL(@varMessage,'')

	--Log Error and Conclude Job Logging to mapDataProcessorMonitor
	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0 ,0

	RAISERROR(@varMessage, 16, 1)

End Catch

End
Go

Exec dba.StageToDbo
Go