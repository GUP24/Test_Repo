Create Procedure stage.sp_TCS_JobLogic_MISA_T01 (
	@intClientID as int,
	@intJobID as int,
	@intSystemID as int,
	@intJobRunLogID as int,
	@intTestMode as int,
	@intAuditMode as int,
	@intTrackChanges as int)

As Begin

/******************************************************************
Purpose : Perform custom job logic for the MISA T01

Inputs :

Returns : None

Authors : Sean Macklin 	20-Oct-2014 QC# 197295

History:  Gopala	8/18/2016 	QC# 206435
	  Gopala	3/13/2018	TASK0228364	- Removed NY logic
	  R.Farris  3/15/2018   TASK0232564 - Update Customer# & Header for separate files for "fake" numbers

Notes:
*******************************************************************/

/*
	Declare @intClientID int
	Declare @intJobID int
	Declare @intSystemID int
	Declare @intJobRunLogID int
	Declare @intTestMode int
	Declare @intAuditMode int
	Declare @intTrackChanges int

	SET @intClientID = 22066
	SET @intJobID = 3653
	SET @intSystemID = 1
	SET @intJobRunLogID = -1
	SET @intTestMode = 1
	SET @intAuditMode = 0
	SET @intTrackChanges = 0

	Exec sp_TCS_JobLogic_MISA_T01 @intClientID,
	@intJobID,
	@intSystemID,
	@intJobRunLogID,
	@intTestMode,
	@intAuditMode,
	@intTrackChanges
*/

	Declare @intError int
	Declare @varMessage varchar(2000)
	Declare @varSPName varchar(100)
	Declare @varLogMsg varchar(255)

	Declare @vcRegValue varchar(255)

	Set @varSPName = 'sp_TCS_JobLogic_MISA_T01'

/******************************************************************
First error Out All of the Header Records
Then restore earliest one
and finalize the data within it
*******************************************************************/
	Set @varLogMsg = 'Update Header Records'

	Update H
		Set mapErrorCode = '99'
	From DataIOTCSHeader H
	Where mapClientID = @intClientID
		And mapJobID = @intJobID
		And mapDirectionFlag = 0


	Update H
		Set mapErrorCode = NULL,
			ProcessDateTime = REPLACE((CONVERT(varchar(26), CURRENT_TIMESTAMP, 121) + '000'),' ', '-')
	From DataIOTCSHeader H
	Where H.mapClientID = @intClientID
		And H.mapJobID = @intJobID
		And H.mapDirectionFlag = 0
		And mapRecordID = (	Select Min (mapRecordID)
							From DataIOTCSHeader
							Where mapClientID = @intClientID
								And mapJobID = @intJobID
								And mapDirectionFlag = 0)
-- QC# 206435 (Update Header record from mapEmployers table so the name is consistent with mapTCSCustomerConfig)
	Update H
		Set CustomerName = ME.EmployerName
	From DataIOTCSHeader H
			INNER JOIN 	mapJobs MJ ON MJ.mapJobsID= H.mapJobID
			INNER JOIN mapEmployers ME ON ME.mapEmployersID = MJ.mapEmployersID
	Where H.mapClientID = @intClientID
		And H.mapJobID = @intJobID
		And H.mapDirectionFlag = 0

	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

	If @@ERROR != 0
		Begin
			Set @intError = 1
			Goto ERRORHANDLER
		End

/******************************************************************
For any employee in Division 001 (clark Dietrich) with a Work State = HI  create 03 coverage record for HI TDI
*******************************************************************/
	Set @varLogMsg = 'Create Clark Dietrich coverage record for HI TDI'

	Insert Into DataIOTCSCoverage (
		mapDataChangeDate,
		mapJobID,
		mapJobRunLogID,
		mapDirectionFlag,
		mapSystemID,
		mapClientID,
		RecordType,
		CustomerNumber,
		EmployeeID,
		Product,
		Policy,
		Division,
		PolicyEligibilityGroupClass,
		Choice,
		EffectiveDateofEmployeeCoverage,
		CoverageTerminationDate,
		Earnings,
		EarningsPeriod,
		EmployeePostTaxContribution)
	Select Distinct
		GETDATE (),
		Cov.mapJobID,
		Cov.mapJobRunLogID,
		Cov.mapDirectionFlag,
		Cov.mapSystemID,
		Cov.mapClientID,
		Cov.RecordType,
		Cov.CustomerNumber,
		Cov.EmployeeID,
		'0045',
		'00407222',
		'0001',
		'001',
		'01',
		Case When Convert (Varchar,Cast (Demo.HireDate As Datetime),112) < 20150101 Then '01/01/2015' Else Demo.HireDate End,
		Demo.EmploymentTerminationDate,
		'00000000',
		'WK',
		'000000'
	From DataIOTCSCoverage Cov
	Inner Join DataIOTCSDemo Demo
		On Demo.mapJobID = Cov.mapJobID
		And Demo.mapDirectionFlag = Cov.mapDirectionFlag
		And Demo.EmployeeID = Cov.EmployeeID
	Where	Cov.mapJobID = @intJobID
		And	Cov.mapDirectionFlag = 0
		And Cov.Division = '0001'
		And Demo.WorkStateProvince = 'HI'
		

	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

	If @@ERROR != 0
		Begin
			Set @intError = 1
			Goto ERRORHANDLER
		End

/******************************************************************
For any employee in Division 002 (MISA) with a work State =NY create 03 coverage record for NY DBL
*******************************************************************/
	Set @varLogMsg = 'Create MISA coverage record for NY DBL'
/* TASK0228364
	Insert Into DataIOTCSCoverage (
		mapDataChangeDate,
		mapJobID,
		mapJobRunLogID,
		mapDirectionFlag,
		mapSystemID,
		mapClientID,
		RecordType,
		CustomerNumber,
		EmployeeID,
		Product,
		Policy,
		Division,
		PolicyEligibilityGroupClass,
		Choice,
		EffectiveDateofEmployeeCoverage,
		CoverageTerminationDate,
		Earnings,
		EarningsPeriod,
		EmployeePostTaxContribution)
	Select Distinct
		GETDATE (),
		Cov.mapJobID,
		Cov.mapJobRunLogID,
		Cov.mapDirectionFlag,
		Cov.mapSystemID,
		Cov.mapClientID,
		Cov.RecordType,
		Cov.CustomerNumber,
		Cov.EmployeeID,
		'0008',
		'00418112',
		'0001',
		'001',
		'01',
		Case When Convert (Varchar,Cast (Demo.HireDate As Datetime),112) < 20150101 Then '01/01/2015' Else Demo.HireDate End,
		Demo.EmploymentTerminationDate,
		'00000000',
		'WK',
		'000000'
	From DataIOTCSCoverage Cov
	Inner Join DataIOTCSDemo Demo
		On Demo.mapJobID = Cov.mapJobID
		And Demo.mapDirectionFlag = Cov.mapDirectionFlag
		And Demo.EmployeeID = Cov.EmployeeID
	Where	Cov.mapJobID = @intJobID
		And	Cov.mapDirectionFlag = 0
		And Cov.Division = '0002'
		And Demo.WorkStateProvince = 'NY'

	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

	If @@ERROR != 0
		Begin
			Set @intError = 1
			Goto ERRORHANDLER
		End
*/
/******************************************************************
For any employee in Division 005 (MMP) default Weekly Scheduled work hours on the 02 record to 40 hours
*******************************************************************/
	Set @varLogMsg = 'Set MMP Weekly Scheduled Work Hours'

	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

	Update Demo
		Set WeeklyScheduledWorkHours = '04000'
	From DataIOTCSCoverage Cov
	Inner Join DataIOTCSDemo Demo
		On Demo.mapJobID = Cov.mapJobID
		And Demo.mapDirectionFlag = Cov.mapDirectionFlag
		And Demo.EmployeeID = Cov.EmployeeID
	Where	Cov.mapJobID = @intJobID
		And	Cov.mapDirectionFlag = 0
		And Cov.Division = '0005'
		
	If @@ERROR != 0
		Begin
			Set @intError = 1
			Goto ERRORHANDLER
		End

/******************************************************************
Format Earnings on all Coverage records
*******************************************************************/

	Set @varLogMsg = 'Format Earnings on all Coverage records'

	Update C
		Set C.Earnings = Right ('00000000' + C.Earnings,8)
	From DataIOTCSCoverage C
	Where	mapClientID = @intClientID
		And mapJobID = @intJobID
		And mapDirectionFlag = 0

	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

	If @@ERROR != 0
		Begin
			Set @intError = 1
			Goto ERRORHANDLER
		End
	
/******************************************************************
Error Out All Trailer Records then restore earliest one
*******************************************************************/
	Set @varLogMsg = 'Error Out One of the Trailer Records'

	Update T
		Set mapErrorCode = '99'
	From DataIOTCSTrailer T
	Where	mapClientID = @intClientID
		And mapJobID = @intJobID
		And mapDirectionFlag = 0

	Update T
		Set mapErrorCode = NULL
	From DataIOTCSTrailer T
	Where	T.mapClientID = @intClientID
		And T.mapJobID = @intJobID
		And T.mapDirectionFlag = 0
		And mapRecordID =(	Select Min (mapRecordID)
							From DataIOTCSTrailer
							Where	mapClientID = @intClientID
							And mapJobID = @intJobID
							And mapDirectionFlag = 0)

	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

	If @@ERROR != 0
		Begin
			Set @intError = 1
			Goto ERRORHANDLER
		End

/******************************************************************
Update Trailer Counts
*******************************************************************/
	Set @varLogMsg = 'Update Trailer Counts'

	Exec sp_TCS_DataIO_Update_TrailerCounts @intClientID, @intJobID, @intJobRunLogID

	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

	If @@ERROR != 0
		Begin
			Set @intError = 1
			Goto ERRORHANDLER
		End

--Begin R.Farris  3/15/2018   TASK0232564
/******************************************************************
Update Customer Name on DataIOTCSHeader for separate "fake" files
*******************************************************************/
	Set @varLogMsg = 'Update Customer Name on Header'

	If @intJobID <> '3653'
	   Begin
		   Update H
		   Set H.CustomerName = MJR.Value
		   from DataIOTCSHeader H
		   Inner Join mapJobsRegistry MJR 
			 on MJR.mapJobsID = @intjobID
			 and MJR.KeyValue = 'FileName'
		   where H.mapClientID = @intClientID
			  and H.MapJobID = @IntJobID
			  and H.mapDirectionFlag = 0
        End 
		
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

	
	If @@ERROR != 0
		Begin
			Set @intError = 1
			Goto ERRORHANDLER
		End
	
/******************************************************************
Update Customer Number on DataIOTCSHeader for separate "fake" files
*******************************************************************/
	Set @varLogMsg = 'Update Customer Number on Header'

	If @intJobID <> '3653'
	   Begin
		   Update H
		   Set H.CustomerNumber = MJR.Value
		   from DataIOTCSHeader H
		   Inner Join mapJobsRegistry MJR 
			 on MJR.mapJobsID = @intjobID
			 and MJR.KeyValue = 'CustomerNumber'
		   where H.mapClientID = @intClientID
			  and H.MapJobID = @IntJobID
			  and H.mapDirectionFlag = 0
        End 
		
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

	
	If @@ERROR != 0
		Begin
			Set @intError = 1
			Goto ERRORHANDLER
		End
	

/******************************************************************
Update Customer Number on Header for separate "fake" files
*******************************************************************/	
	Set @varLogMsg = 'Update Customer Number on Demo'
		
	If @intJobID <> '3653'
	   Begin
			Update D
			Set D.CustomerNumber = MJR.Value
			from DataIOTCSDemo D
			Inner Join mapJobsRegistry MJR 
				 on MJR.mapJobsID = @intjobID
				and MJR.KeyValue = 'CustomerNumber'
			where D.mapClientID = @intClientID
			  and D.MapJobID = @IntJobID
			  and D.mapDirectionFlag = 0
		End	
	
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg
	
	If @@ERROR != 0
		Begin
			Set @intError = 1
			Goto ERRORHANDLER
		End
	
/******************************************************************
Update Customer Number on Coverage for separate "fake" files
*******************************************************************/
   	Set @varLogMsg = 'Update Customer Number on Coverage'

	If @intJobID <> '3653'
	   Begin

			Update Cov
			Set Cov.CustomerNumber = MJR.Value
			from DataIOTCSCoverage Cov
			 Inner Join mapJobsRegistry MJR 
				on MJR.mapJobsID = @intjobID
				and MJR.KeyValue = 'CustomerNumber'
			where Cov.mapClientID = @intClientID
			 and Cov.MapJobID = @IntJobID
			 and Cov.mapDirectionFlag = 0
		End

	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg
	
	If @@ERROR != 0
		Begin
			Set @intError = 1
			Goto ERRORHANDLER
		End

/******************************************************************
Update Customer Number on DataIOTCSDeduction for separate "fake" files
*******************************************************************/
   	Set @varLogMsg = 'Update Customer Number on Deduction'
	
	If @intJobID <> '3653'
	   Begin
		 Update DED
			Set DED.CustomerNumber = MJR.Value
			from DataIOTCSDeduction DED
			   Inner Join mapJobsRegistry MJR 
					 on MJR.mapJobsID = @intjobID
					and MJR.KeyValue = 'CustomerNumber'
			where DED.mapClientID = @intClientID
			  and DED.MapJobID = @IntJobID
			  and DED.mapDirectionFlag = 0
		End

	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg
	
	If @@ERROR != 0
		Begin
			Set @intError = 1
			Goto ERRORHANDLER
		End
	
/******************************************************************
Update Customer Number on DataIOTCSFMLA1 for separate "fake" files
*******************************************************************/
	Set @varLogMsg = 'Update Customer Number on FMLA1'

	If @intJobID <> '3653'
	   Begin
            Update FML1	
			Set FML1.CustomerNumber = MJR.Value
			from DataIOTCSFMLA1 FML1
			   Inner Join mapJobsRegistry MJR 
					 on MJR.mapJobsID = @intjobID
					and MJR.KeyValue = 'CustomerNumber'
			where FML1.mapClientID = @intClientID
			  and FML1.MapJobID = @IntJobID
			  and FML1.mapDirectionFlag = 0
		End

  	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg
	
	If @@ERROR != 0
		Begin
			Set @intError = 1
			Goto ERRORHANDLER
		End

/******************************************************************
Update Customer Number on DataIOTCSFMLA2 for separate "fake" files
*******************************************************************/
	Set @varLogMsg = 'Update Customer Number on FMLA2'
	
	If @intJobID <> '3653'
	   Begin
			 Update FML2
			 Set FML2.CustomerNumber = MJR.Value
			 from DataIOTCSFMLA2 FML2
			   Inner Join mapJobsRegistry MJR 
					 on MJR.mapJobsID = @intjobID
					and MJR.KeyValue = 'CustomerNumber'
			 where FML2.mapClientID = @intClientID
			  and FML2.MapJobID = @IntJobID
			  and FML2.mapDirectionFlag = 0
		End

  	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

	If @@ERROR != 0
		Begin
			Set @intError = 1
			Goto ERRORHANDLER
		End
	
/******************************************************************
Update Customer Number on DataIOTCSTrailer for separate "fake" files
*******************************************************************/
	Set @varLogMsg = 'Update Customer Number on Trailer'

	If @intJobID <> '3653'
	   Begin
	   		Update TRL
			Set TRL.CustomerNumber = MJR.Value
			from DataIOTCSTrailer TRL
			   Inner Join mapJobsRegistry MJR 
					 on MJR.mapJobsID = @intjobID
					and MJR.KeyValue = 'CustomerNumber'
			where TRL.mapClientID = @intClientID
			  and TRL.MapJobID = @IntJobID
			  and TRL.mapDirectionFlag = 0
		End

	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg
  	
	If @@ERROR != 0
		Begin
			Set @intError = 1
			Goto ERRORHANDLER
		End
--End R.Farris  3/15/2018   TASK0232564			

	Return
/******************************************************************
Error Handler
*******************************************************************/
	ERRORHANDLER:

	--Get the SP Name
	Select
		@varSPName = object_name(@@procid)

	-- Store the Error Message in the var
	Select @varMessage =
	Case @intError
		When 1 Then 'Error: There was a problem with ' + @varLogMsg + '.'
		Else 'General Error at ' + Cast(@intError as varchar)
	End

	--This will Raise the Error with the SP Name :: Error Message Set Above
	Set @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')

	/*************************************************************************
	Log Error and Conclude Job Logging to mapDataProcessorMonitor
	*************************************************************************/
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0, 0

	RAISERROR(@varMessage, 16, 1)

	Return

End


go
dba.stagetodbo
go
