create procedure stage.sp_TCS_JobLogic_WoltersKluwer_T01 (
	@intClientID as int,
	@intJobID as int,
	@intSystemID as int,
	@intJobRunLogID as int,
	@intTestMode as int,
	@intAuditMode as int,
	@intTrackChanges as int)
As Begin

	/******************************************************************
	Purpose : This Proc will run job-specific logic for the TCS feed for WoltersKluwer

	Inputs : ClientID
	JobID
	TestMode
	AuditMode
	TrackChanges

	Returns : None

	Authors : Rachel Farris December 6, 2017 TASK0204379

	History : 

	Notes :
	*******************************************************************/
	Declare @intError int
	Declare @varMessage varchar(255)
	Declare @varSPName varchar(50)
	Declare @varStoredProc varchar(200)
	Declare @varLogMsg varchar(500)
	Declare @vcRegValue varchar(255)
    Declare	@dteRunDate as datetime

	/*
	Declare @intClientID int
	Declare @intJobID int
	Declare @intJobRunLogID int
	Declare @intTestMode int
	Declare @intAuditMode int
	Declare @intTrackChanges int

	SET @intClientID = 22138
	SET @intJobID = 5479
	SET @intJobRunLogID = -1
	SET @intTestMode = 1
	SET @intAuditMode = 0
	SET @intTrackChanges = 0
	*/

	Set @varStoredProc = 'sp_TCS_JobLogic_WoltersKluwer_T01'

Begin Try

/******************************************************************
Set Run Date
*******************************************************************/
		SET @varLogMsg = 'Set Run Date'

		EXEC sp_mapGetDBRegValue @intClientID,
                   @intJobID,
                   'JobRunDate',
                   @vcRegValue OUTPUT

          IF (@vcRegValue IS NULL OR ISDATE(@vcRegValue) = 0)
          BEGIN
                   SET @dteRunDate = CONVERT (VARCHAR(10),getdate(),101)
          END
          ELSE
          BEGIN
                   SET @dteRunDate = CONVERT(datetime, @vcRegValue)
          END

	 

	/******************************************************************
	  Update Demo file for EmployIDType, MaritalStatus, SickPayHours and WeeklyScheduledWorkHours.
	******************************************************************/

	SET @varLogMsg = 'Update Demo - Multiple Fields'

			UPDATE Demo
				Set Demo.Occupation = Gen.Field8   --Employee Job Title
			FROM DataIOTCSDemo Demo

			Inner Join DataIOGeneric Gen
				on Demo.mapJobID = Gen.mapJobID
				and Gen.mapDirectionFlag = 1
				and Demo.employeeid = Gen.field2

	             WHERE Demo.mapJobID = @intJobID
				  AND Demo.mapDirectionFlag = 0

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
	
/******************************************************************
Update WeeklyScheduledWorkhours for all records, not just the ones that have matching records from generic data file
******************************************************************/
	SET @varLogMsg = 'Update Demo - WeeklyScheduledhours'

			UPDATE Demo
				Set Demo.WeeklyScheduledWorkHours = 
				Case
			          When WeeklyScheduledWorkHours is null Then '00000'
		                    Else WeeklyScheduledWorkHours	
		          	End
			
			FROM DataIOTCSDemo Demo
			    WHERE Demo.mapJobID = @intJobID
				  AND Demo.mapDirectionFlag = 0

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 

	/******************************************************************
	Update FMLA1 Records
	*******************************************************************/
		SET @varLogMsg = 'Update FMLA1 - HR BUSINESS PARTNER EMAIL' 

		UPDATE FMLA1
		     Set FMLA1.EmployeeWorkEmail = Gen.Field7

		From DataIOTCSFMLA1 FMLA1

		Inner Join DataIOGeneric Gen
			on FMLA1.mapJobID = Gen.mapJobID
		       and Gen.mapDirectionFlag = 1
		       and FMLA1.employeeid = Gen.field2

		Where FMLA1.mapJobID = @intJobID
		  and FMLA1.mapDirectionFlag = 0

	   Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
       Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg	
	/******************************************************************
	 Update FMLA2 Records
	*******************************************************************/
	SET @varLogMsg = 'Update FMLA2 - MULTIPLE FIELDS'

		UPDATE FMLA2
		     Set FMLA2.ManagerFirstName = Gen.Field3,
		         FMLA2.ManagerMiddleName = Gen.Field4,
		         FMLA2.ManagerLastName = Gen.Field5,
		         FMLA2.ManagerEmail = Gen.Field6,
		         FMLA2.EmployeeJobTitle = Gen.Field8

		From DataIOTCSFMLA2 FMLA2
		Inner Join DataIOGeneric Gen
			on FMLA2.mapJobID = Gen.mapJobID
		       and Gen.mapDirectionFlag = 1
		       and FMLA2.employeeid = Gen.field2
		Where FMLA2.mapJobID = @intJobID
		  and FMLA2.mapDirectionFlag = 0
	
   Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
         Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

  /******************************************************************
	 Update FMLA2 HoursWorked in past 12 months for all records
	*******************************************************************/
	SET @varLogMsg = 'Update FMLA2 - HoursWorkedinPast12Months'

		UPDATE FMLA2
		     Set
	         FMLA2.HoursWorkedInPast12Months = 
		  Case
		 	When FMLA2.hoursworkedinpast12months is null then '125000'
		 	Else FMLA2.HoursWorkedInPast12Months
		  End		
			
		From DataIOTCSFMLA2 FMLA2

		Where FMLA2.mapJobID = @intJobID
		  and FMLA2.mapDirectionFlag = 0

   Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
   Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

End Try

Begin Catch

	--Get the SP Name
	Select @varSPName = OBJECT_NAME(@@PROCID)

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
