Create Procedure [dbo].[sp_TCS_JobLogic_Pedernales_T01] (
	@intClientID as int,
	@intJobID as int,
	@intSystemID as int,
	@intJobRunLogID as int,
	@intTestMode as int,
	@intAuditMode as int,
	@intTrackChanges as int)

As Begin

	/******************************************************************
	Purpose : This Proc will run job-specific logic for the TCS feed for Pedernales

	Inputs : ClientID
	JobID:	5112
	TestMode
	AuditMode
	TrackChanges

	Returns : None

	Authors : Jay Buckley & Rachel Farris April 20, 2017 QC#207379

	History : 
			
	Notes :

	*******************************************************************/

	Declare @intError int
	Declare @varMessage varchar(255)
	Declare @varSPName varchar(50)

	Declare @varStoredProc varchar(200)
	Declare @varLogMsg varchar(500)
	Declare @vcRegValue varchar(255)
	Declare @dteRunDate datetime

	/*
	Declare @intClientID int
	Declare @intJobID int
	Declare @intJobRunLogID int
	Declare @intTestMode int
	Declare @intAuditMode int
	Declare @intTrackChanges int

	SET @intClientID = 22112
	SET @intJobID = 5112
	SET @intJobRunLogID = -1
	SET @intTestMode = 1
	SET @intAuditMode = 0
	SET @intTrackChanges = 0
	*/
	
	Set @varStoredProc = 'sp_TCS_JobLogic_Pedernales_T01'

	Begin Try
	
	/*****************************************************************************
	Update EE Work Email on DataIOTCSFMLA1
	******************************************************************************/

	Set @varLogMsg = 'Update FMLA1 to add EE Work Email from PEC File'

	Update FMLA1
		Set FMLA1.EmployeeWorkEmail = GEN.Field4
	From DataIOTCSFMLA1 FMLA1
		Inner Join DataIOGeneric GEN
			On GEN.mapJobID = @intJobID
				AND GEN.Field1 = FMLA1.EmployeeID
	Where FMLA1.mapJobID = @intjobID
		and FMLA1.mapDirectionFlag = 0
				
				
	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 

	/*****************************************************************************
	Update EE Info on DataIOTCSFMLA2
	******************************************************************************/

	Set @varLogMsg = 'Update FMLA2 to add Fields from PEC File'

	Update FMLA2
		Set FMLA2.ManagerFirstName = GEN.Field8,
		    FMLA2.ManagerLastName = GEN.Field9,
		    FMLA2.ManagerEmail = GEN.Field6,
		    FMLA2.HoursWorkedInPast12Months = 
		    	Case
				When GEN.Field3 not like '%.%' Then Right('000000' + GEN.Field3 + '00',6)
				When Substring(Right('000000' + GEN.Field3,7),6,1) = '.' Then Replace(Right('000000' + GEN.Field3 + '0',7),'.','')
				Else Replace(RIGHT('000000' + GEN.Field3,7),'.','')
			END
	From DataIOTCSFMLA2 FMLA2
		Inner Join DataIOGeneric GEN
			On GEN.mapJobID = @intJobID
				AND GEN.Field1 = FMLA2.EmployeeID
	Where FMLA2.mapJobID = @intjobID
		and FMLA2.mapDirectionFlag = 0
				
	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 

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

	--This will Raise the Error with the SP Name :: Error Message Set Above
	Set @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')

	/*************************************************************************
	Log Error and Conclude Job Logging to mapDataProcessorMonitor
	*************************************************************************/
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0, 0
	RaisError (@varMessage, 16, 1)

	End Catch
	
End

go
dba.stagetodbo
go
