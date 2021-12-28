Create Procedure [stage].[sp_CustomTrackChange_DawnFoodProducts] (
		@intClientID    as int,
		@intJobID      as int,
		@intJobRunLogID  as int,
		@intTestMode    as int,
		@intAuditMode    as int,
		@intTrackChanges as int)

As Begin

/******************************************************************
Purpose :	Update the Action Flag for Dawn Food Products.

Returns :	None

Authors :	Sean Macklin	01-August-2012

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

	Set  @intClientID  = 30003
	Set  @intJobID    = 2320
	Set  @intJobRunLogID  = -1
	Set  @intTestMode   = 0
	Set  @intAuditMode  = 0
	Set  @intTrackChanges = 1
*/

Begin Try

Set @varStoredProc = 'sp_CustomTrackChange_DawnFoodProducts'

/******************************************************************
Update Action Flag
*******************************************************************/
Set @varLogMsg = 'Update Action Flag'

Update DataIOGenericVBBilling
	Set Field9 = Case When D.mapActionCode = 'N' Then 'A' Else D.mapActionCode End
From DataIOGenericVBBilling D
Where mapJobID = @intJobID
	And D.Field9 = ''

Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

/******************************************************************
Update Coverage Amount
*******************************************************************/
Set @varLogMsg = 'Update Coverage Amount'

Update DataIOGenericVBBilling
	Set Field5 = '0.00'
From DataIOGenericVBBilling D
Where mapJobID = @intJobID
	And Field9 <> 'C'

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