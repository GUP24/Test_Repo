Create Procedure stage.sp_TCS_JobLogic_Acushnet_T01 (
	@intClientID as int,
	@intJobID as int,
	@intSystemID as int,
	@intJobRunLogID as int,
	@intTestMode as int,
	@intAuditMode as int,
	@intTrackChanges as int)

As Begin

	/******************************************************************
	Purpose : This Proc will run job-specific logic for the TCS feed for Acushnet


	Inputs : ClientID
	JobID:	6906
	TestMode
	AuditMode
	TrackChanges

	Returns : None

	Authors : Gopala			11/16/2019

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

	SET @intClientID = 22109
	SET @intJobID = 6906
	SET @intJobRunLogID = -1
	SET @intTestMode = 1
	SET @intAuditMode = 0
	SET @intTrackChanges = 0
	*/
	
	Set @varStoredProc = 'sp_TCS_JobLogic_Acushnet_T01'

	Begin Try
	
	/*****************************************************************************
	Get Customer Number from Employer Table
	******************************************************************************/
	Set @varLogMsg = 'Get Customer Number from mapEmployers'

	Declare @CustomerNumber int
	
	Set @CustomerNumber = 
	(Select SourceExternalID From mapEmployers Where mapEmployersID = @intClientID)
	
	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg
	
	
	
	/*****************************************************************************
	Delete Header Row from Generic table
	******************************************************************************/
	Set @varLogMsg = 'Get Customer Number from mapEmployers'
	
	DELETE from DataIOGeneric 
	WHERE mapjobid = @intJobID and field1 = 'EE_ID'

	DELETE from DataIOGeneric_1 
	WHERE mapjobid = @intJobID and field1 = 'PARTNERCASE_ID'

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg
	
	/*****************************************************************************
	Error out Headers and create a new one
	******************************************************************************/
		Set @varLogMsg = 'Error out Headers and Create new'

		Update HDR	
			Set HDR.mapErrorCode = 99
		From DataIOTCSHeader HDR
		Where HDR.mapJobID = @intjobID
			and HDR.mapDirectionFlag = 0

		Insert Into DataIOTCSHeader (
			mapDataChangeDate,
			mapJobID,
			mapJobRunLogID,
			mapDirectionFlag,
			mapSystemID,
			mapClientID,
			RecordType,
			ProcessDateTime,
			CustomerNumber,
			CustomerName,
			EnrollmentType)
		Values (
			GetDate (),
			@intJobID,
			@intJobRunLogID,
			0,
			@intSystemID,
			@intClientID,
			'01',
			REPLACE((CONVERT(varchar(26), CURRENT_TIMESTAMP, 121) + '000'),' ', '-'),
			@CustomerNumber,
			'Acushnet Company',
			'1')

	/********************************************************************************************
	Dynamic Mapping: DataOutTCSFMLA2
	********************************************************************************************/
		Set @varLogMsg = 'Update FMLA2 record'

		UPDATE f2
		SeT HoursWorkedInPast12Months= RIGHT('000000' + replace(replace(G.Field3,',',''),'.',''),6) 
		from DataIOTCSFMLA2 f2
		    inner join DataIOGeneric G 
				  on f2.mapJobID = G.mapJobID
					  AND f2.EmployeeID = G.Field2
		where f2.mapjobid = @intJobID
		and f2.mapdirectionflag = 0



		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 

	/********************************************************************************************
	Dynamic Mapping: DataOutTCSDemo
	********************************************************************************************/
		Set @varLogMsg = 'Error out Duplicate Demo record'

         UPDATE Demo1  
            Set mapErrorCode = 99
                 FROM DataIOTCSDemo Demo1
			inner join DataIOTCSDemo Demo2
					 ON Demo2.mapJobID = Demo1.mapJobID  
		      			AND Demo2.mapDirectionFlag = Demo1.mapDirectionFlag
		      			AND Demo2.EmployeeID = Demo1.EmployeeID
					AND Demo2.mapRecordID < Demo1.mapRecordID
          WHERE Demo1.mapClientID = @intClientID
                   AND Demo1.mapJobID = @intJobID  
                   AND Demo1.mapDirectionFlag = 0


		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 

	/********************************************************************************************
	Dynamic Mapping: DataOutTCSFMLA1
	********************************************************************************************/
	Set @varLogMsg = 'Error out Duplicate FMLA1 record'

         UPDATE Demo1  
            Set mapErrorCode = 99
                 FROM DataIOTCSFMLA1 Demo1
			inner join DataIOTCSFMLA1 Demo2
					 ON Demo2.mapJobID = Demo1.mapJobID  
		      			AND Demo2.mapDirectionFlag = Demo1.mapDirectionFlag
		      			AND Demo2.EmployeeID = Demo1.EmployeeID
					AND Demo2.mapRecordID < Demo1.mapRecordID
          WHERE Demo1.mapClientID = @intClientID
                   AND Demo1.mapJobID = @intJobID  
                   AND Demo1.mapDirectionFlag = 0

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 

	/********************************************************************************************
	Dynamic Mapping: DataOutTCSFMLA2
	********************************************************************************************/
	Set @varLogMsg = 'Error out Duplicate FMLA2 record-1'

         UPDATE Demo1  
            Set mapErrorCode = 99
                 FROM DataIOTCSFMLA2 Demo1
			inner join DataIOTCSFMLA2 Demo2
					 ON Demo2.mapJobID = Demo1.mapJobID  
		      			AND Demo2.mapDirectionFlag = Demo1.mapDirectionFlag
		      			AND Demo2.EmployeeID = Demo1.EmployeeID
		      			AND Demo2.ReportingGroup in ('000023','000024','000025')
--					AND Demo2.mapRecordID < Demo1.mapRecordID
          WHERE Demo1.mapClientID = @intClientID
                   AND Demo1.mapJobID = @intJobID  
                   AND Demo1.mapDirectionFlag = 0
                   AND Demo1.ReportingGroup not in ('000023','000024','000025')

         UPDATE Demo1  
            Set mapErrorCode = 99
                 FROM DataIOTCSFMLA2 Demo1
			inner join DataIOTCSFMLA2 Demo2
					 ON Demo2.mapJobID = Demo1.mapJobID  
		      			AND Demo2.mapDirectionFlag = Demo1.mapDirectionFlag
		      			AND Demo2.EmployeeID = Demo1.EmployeeID
		      			AND Demo2.ReportingGroup not in ('000023','000024','000025')
					AND Demo2.mapRecordID > Demo1.mapRecordID
          WHERE Demo1.mapClientID = @intClientID
                   AND Demo1.mapJobID = @intJobID  
                   AND Demo1.mapDirectionFlag = 0
                   AND Demo1.ReportingGroup not in ('000023','000024','000025')

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
	 
	/*****************************************************************************
	Error out Trailers and create a new one
	******************************************************************************/
	Set @varLogMsg = 'Error out Trailers and Create new'
	
	Update TRL	
		Set TRL.mapErrorCode = 99
	From DataIOTCSTrailer TRL
	Where TRL.mapJobID = @intjobID
		and TRL.mapDirectionFlag = 0
		
	Insert Into DataIOTCSTrailer (
		mapDataChangeDate,
		mapJobID,
		mapJobRunLogID,
		mapDirectionFlag,
		mapSystemID,
		mapClientID,
		RecordType,
		CustomerNumber		)
	Values (
		GetDate (),
		@intJobID,
		@intJobRunLogID,
		0,
			@intSystemID,
		@intClientID,
		'99',
		@CustomerNumber)
			
	EXEC sp_TCS_DataIO_Update_TrailerCounts @intClientID, @intJobID, @intJobRunLogID                                                
	
		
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
